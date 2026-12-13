// Server side of MutCMenu's overhead map additions. Each player has a CMMapInfo, and this fills them in:
//  - four times a second, the snapshot: every living player for a spectator (with how often each was hurt, those who
//    have just died, the vehicles nobody is in and who the camera goes to next), or for a player on a team the teammates
//    the game's map leaves out (it has 32 places per team), including for a few seconds after they die,
//  - twenty times a second, for spectators, the tracers: the path every bullet, shell, rocket and grenade flies; the same
//    look notes players a bullet passes close to, so a spectator's marker for them strobes a warning,
//  - map drawings: every drawing lives here; each player is sent the ones they may see, a few at a time, and is told
//    when one goes away. When a player's team, squad or role changes they are sent the whole set again for their new
//    view. Drawings are cleared at the start of each round unless the server keeps them.
//  - ten times a second while any boundary is drawn, keeps players inside them while the match is live (KeepInBoundaries).
//    With objective boundaries on (mutate objboundaries), every objective's area, the map's own and the Builder's, holds
//    players the same way.
class CMMapManager extends Info;

struct MapDrawItem
{
    var int ID;
    var byte Kind, Colour, Team, Squad, Icon;
    var int OwnerID;
    var string OwnerName, Text, Points; // Points packed as in CMMapInfo.EncodePoint
    var int OwnerToken;                 // the number the owner gave it, sent back to them only
};

// A boundary (the Restrict tool's Draws: boundaries), unpacked for the ten-a-second check
struct BoundaryZone
{
    var byte Team, Kind;
    var array<vector2D> Pts;
};

// A player the boundaries watch: where they last were inside one, and where they were at the last look
struct BoundaryWatch
{
    var Controller C;
    var Pawn P;
    var vector LastIn, LastSeen;
    var bool bHasIn;
    var float NextWarn;
};

// A teammate the game's map leaves out, remembered so they can still be shown for a moment after they die
struct LeftOutPlayer
{
    var ROPlayerReplicationInfo PRI;
    var vector Loc;
    var byte Data;
    var float SeenTime;  // when last seen alive
    var float DeathTime; // 0 while alive
};

const MAX_ITEMS = 600;         // drawings kept in all; the oldest goes first
const DEFAULT_PER_PLAYER = 60; // drawings one player may have at once, when the server doesn't say
const SEND_CHARS = 1500;       // roughly how much is sent to one player per tick (10 ticks a second)
const REMOVE_IDS = 100;        // removals per call
const TRACK_STEP = 0.05;       // seconds between looks at the projectiles
const MAX_TRACKED = 256;       // projectiles followed at once; more are left out
const MAX_PER_STEP = 24;       // segments one spectator is sent per look (shells and grenades go before bullets)
const MAX_HITSCAN_RANGE = 20000.0; // 400 meters: the furthest a shot rebuilt from its aim is followed
const MAX_HITSCAN_TRACES = 64;      // shots rebuilt per look; in a bigger firefight the rest wait for the next shot
const MIN_SEGMENT = 25.0;      // a stretch shorter than this (half a meter) isn't worth a line
const DEAD_ICON_TIME = 5.0;
const GUNSHIP_LINES = 2;       // AC-47 tracer lines per look while it fires
const GUNSHIP_DIP = 100;       // how much further down (rotation units, about half a degree) the AC-47's lines point than at the aim point
const BOUNDARY_STEP = 0.1;     // seconds between boundary checks
const BOUNDARY_JUMP = 1000.0;  // 20 meters: moved further than this between two checks is a teleport (an admin's, a respawn), which frees them
const BOUNDARY_WARN = 2.0;     // seconds between the "can't leave" messages to one player
const BOUNDARY_COLOUR = 0;     // red: boundaries made from the Builder's marked corners
const CORNERS_BOUNDARY = 0;    // what Make Boundary makes from marked corners (--draws)
const CORNERS_RESTRICTION = 1;
const CORNERS_BUILD_ZONE = 2;
const OBJ_HOLDS_HOLDERS = 5;   // ObjHolds: each objective holds the team holding it (beside CMMapInfo's TEAM_NORTH, TEAM_SOUTH, TEAM_EVERYONE)
const OBJ_HOLDS_OFF = 255;     // ObjHolds: objectives hold nobody
const STRIKE_SEARCH = 10000.0; // 200 meters: how far from a barrage or an aircraft a shell with no team can start and be counted as its
    // seconds a left-out teammate (or, for spectators, anyone) stays on the map after dying, as the game does

// A living player as last seen, so a spectator can be shown when they are hurt and where they die
struct WatchedPlayer
{
    var ROPlayerReplicationInfo PRI;
    var Pawn LastPawn;   // health is only compared on the same pawn (getting into a vehicle changes it)
    var int LastHealth;
    var byte HurtCount;
    var float NearUntil; // bullets passed close by until this time (spectators' warning strobe)
    var vector Loc;
    var byte Data;
    var float SeenTime;
};

// A projectile being followed, so each look can send the stretch it has flown since the last
struct TrackedShot
{
    var Projectile Proj;
    var vector LastLoc;
    var vector LastVel;
    var byte Data;       // as CMMapInfo.TraceSegment.Data
    var bool bSeen;
};

// A player whose shots are watched through their pawn: the flash count goes up by one for a shot that flies on as a
// bullet, and the flash location is set to where a shot hit something close (TrackHitscan)
struct FlashWatch
{
    var Pawn Shooter;
    var byte LastCount;
    var vector LastFlashLoc;
    var bool bSeen;
};

// Someone who has just died, shown to spectators for DEAD_ICON_TIME
struct DeadPlayer
{
    var ROPlayerReplicationInfo PRI;
    var vector Loc;
    var byte Data;
    var float DeathTime;
};

var MutCMenu Mut;
var array<MapDrawItem> Items; // in ID order, oldest first
var array<CMMapInfo> Infos;
var int NextID;
var bool bDrawingLocked;      // a scrim admin has stopped players drawing (until they allow it again or the map changes)
var array<LeftOutPlayer> LeftOut;
var array<WatchedPlayer> Watched;
var int LastWatched;          // the Watched entry WatchPlayer last used (the players come round in the same order each look)
var array<DeadPlayer> RecentDead;
var array<TrackedShot> Tracked;
var float LastTrackTime;      // when TrackProjectiles last looked: anything fired after it can't be in Tracked yet
var array<FlashWatch> Flashes;
var array<Pawn> FreshShooters; // who fired a bullet first seen in this look
var array<BoundaryZone> Boundaries;
var bool bBoundariesDirty;     // a drawing came, went or moved: Boundaries is made again at the next check
var array<BoundaryWatch> BoundWatch;
var byte ObjHolds;             // objective boundaries: who objective areas hold while the match is live (OBJ_HOLDS_OFF: off until the map changes)

function PostBeginPlay()
{
    super.PostBeginPlay();
    SetTimer(0.1, true, 'SendUpdates');
    SetTimer(0.25, true, 'RefreshSnapshots');
    SetTimer(0.5, true, 'CheckDemoCamera');
    SetTimer(TRACK_STEP, true, 'TrackProjectiles');
    SetTimer(BOUNDARY_STEP, true, 'KeepInBoundaries');
    bBoundariesDirty = true;
}

function bool DrawingEnabled()
{
    return Mut == None || !Mut.bDisableMapDrawing;
}

function bool SpectatorOverlay()
{
    return Mut == None || !Mut.bDisableEnhancedSpectator;
}

function bool TracersEnabled()
{
    return SpectatorOverlay() && (Mut == None || !Mut.bDisableSpectatorTracers);
}

function bool IsAdmin(PlayerController PC)
{
    return PC != None && PC.PlayerReplicationInfo != None && Mut != None && Mut.IsAuthorized(PC);
}

function int PerPlayerLimit()
{
    // A missing ini entry loads as 0
    if (Mut == None || Mut.MaxMapDrawingsPerPlayer <= 0)
        return DEFAULT_PER_PLAYER;
    return Mut.MaxMapDrawingsPerPlayer;
}

function CMMapInfo AddPlayer(PlayerController PC)
{
    local CMMapInfo Info;

    Info = Spawn(class'CMMapInfo', PC);
    if (Info == None)
        return None;

    Info.Manager = self;
    Info.bDrawingEnabled = DrawingEnabled();
    Info.bSpectatorOverlay = SpectatorOverlay();
    Infos.AddItem(Info);
    return Info;
}

// The player's info goes, and so do the drawings only they could see
function RemovePlayer(Controller Exiting)
{
    local int i;

    if (Exiting != None && Exiting.PlayerReplicationInfo != None)
    {
        for (i = Items.Length - 1; i >= 0; i--)
        {
            if (Items[i].Team == class'CMMapInfo'.const.TEAM_PERSONAL && Items[i].OwnerID == Exiting.PlayerReplicationInfo.PlayerID)
                Items.Remove(i, 1);
        }
    }

    for (i = Infos.Length - 1; i >= 0; i--)
    {
        if (Infos[i] == None || Infos[i].bDeleteMe || Infos[i].Owner == Exiting)
        {
            if (Infos[i] != None && !Infos[i].bDeleteMe)
                Infos[i].Destroy();
            Infos.Remove(i, 1);
        }
    }
}

// While a server demo records, its camera gets a map info like a spectator's (owned by it, so only the demo gets it):
// the demo then carries the spectator view (every player on the map, the tracers and the rest), and a viewer watching
// the demo gets it (CMMapInfo.bForDemo). A recording's camera goes when it stops, and so does its info.
function CheckDemoCamera()
{
    local PlayerController PC;
    local CMMapInfo Info;
    local int i;

    for (i = Infos.Length - 1; i >= 0; i--)
    {
        if (Infos[i] != None && Infos[i].bForDemo && (Infos[i].Owner == None || Infos[i].Owner.bDeleteMe))
        {
            Infos[i].Destroy();
            Infos.Remove(i, 1);
        }
    }
    if (!WorldInfo.IsRecordingDemo())
        return;

    foreach WorldInfo.AllControllers(class'PlayerController', PC)
    {
        if ((DemoRecSpectator(PC) != None || PC.bDemoOwner) && FindInfo(PC) == None)
        {
            Info = AddPlayer(PC);
            if (Info != None)
            {
                Info.bForDemo = true;
                Info.SetTracers(TracersEnabled());
            }
        }
    }
}

function CMMapInfo FindInfo(PlayerController PC)
{
    local CMMapInfo Info;

    foreach Infos(Info)
    {
        if (Info != None && Info.Owner == PC)
            return Info;
    }
    return None;
}

function int FindItem(int ID)
{
    local int Low, High, Middle;

    // Items are kept in ID order
    Low = 0;
    High = Items.Length - 1;
    while (Low <= High)
    {
        Middle = (Low + High) / 2;
        if (Items[Middle].ID == ID)
            return Middle;
        if (Items[Middle].ID < ID)
            Low = Middle + 1;
        else
            High = Middle - 1;
    }
    return INDEX_NONE;
}

function PrivateMessage(PlayerController PC, string Msg)
{
    if (PC != None)
        PC.TeamMessage(PC.PlayerReplicationInfo, "[Map] "$Msg, 'Event');
}

// ====================================================
// Snapshots
// ====================================================

// The game's map has a place for this player (TeamPRIArrayIndex is 0, not 255, when never given one, so it can't be
// trusted alone: only when that place points back at the player)
static function bool HasMapPlace(ROPlayerReplicationInfo ROPRI, ROTeamInfo ROTI)
{
    return ROTI != None && ROPRI.TeamPRIArrayIndex < ArrayCount(ROTI.TeamPRIArray) && ROTI.TeamPRIArray[ROPRI.TeamPRIArrayIndex] == ROPRI;
}

// When a round ends the game puts every controller, spectators too, into its panning map camera (which ignores mouse and
// movement), and only a player who spawns takes them out of it. A spectator never does, so the next round started with them
// stuck on the map camera. Spectators are let go of it straight away: they keep their own camera through the end of a round.
function FreeSpectatorCamera(PlayerController PC)
{
    local ROPlayerController ROPC;

    ROPC = ROPlayerController(PC);
    if (ROPC != None && ROPC.CurrentViewpointSpectateMode != ROVSM_None)
        ROPC.SetViewpointSpectateMode(ROVSM_None);
}

function int FindLeftOut(ROPlayerReplicationInfo PRI)
{
    local int i;

    for (i = 0; i < LeftOut.Length; i++)
    {
        if (LeftOut[i].PRI == PRI)
            return i;
    }
    return INDEX_NONE;
}

function RefreshSnapshots()
{
    local PlayerController PC;
    local array<CMMapInfo.SnapEntry> Everyone, TeamLeftOut0, TeamLeftOut1, Nobody, EmptyVehicles;
    local int i;
    local byte Team;
    local bool bOverlay, bSpectators;

    // The every-player list, hits and deaths are only worked out while someone (or a demo's camera) spectates
    bOverlay = SpectatorOverlay();
    for (i = 0; i < Infos.Length && bOverlay && !bSpectators; i++)
        bSpectators = IsSpectatorInfo(Infos[i]);
    if (!bSpectators)
    {
        Watched.Length = 0;
        RecentDead.Length = 0;
    }
    BuildSnapshots(Everyone, TeamLeftOut0, TeamLeftOut1, !bSpectators);
    if (bSpectators)
        BuildEmptyVehicles(EmptyVehicles);

    for (i = Infos.Length - 1; i >= 0; i--)
    {
        if (Infos[i] == None || Infos[i].bDeleteMe)
            continue;

        PC = PlayerController(Infos[i].Owner);
        if (PC == None || PC.PlayerReplicationInfo == None)
            continue;

        Infos[i].bScrimAdmin = IsAdmin(PC);
        Infos[i].bDrawingLocked = bDrawingLocked;

        Team = class'CMMapInfo'.static.PlayingTeam(PC.PlayerReplicationInfo);
        if (PC.PlayerReplicationInfo.bOnlySpectator)
            FreeSpectatorCamera(PC); // whether or not the spectator overlay is on
        if (PC.PlayerReplicationInfo.bOnlySpectator && bOverlay)
        {
            Infos[i].SetSnapshot(true, Everyone);
            Infos[i].SetVehicles(EmptyVehicles);
            SetCameraCycle(Infos[i], PC);
            continue;
        }

        // No longer a spectator: their tracers stop, whatever their game last asked for
        if (Infos[i].bTracersOn)
            Infos[i].SetTracers(false);

        if (Team == 0)
            Infos[i].SetSnapshot(false, TeamLeftOut0);
        else if (Team == 1)
            Infos[i].SetSnapshot(false, TeamLeftOut1);
        else
            Infos[i].SetSnapshot(false, Nobody);
        Infos[i].SetVehicles(Nobody);
        Infos[i].SpecNext[0] = None;
        Infos[i].SpecNext[1] = None;
        Infos[i].SpecPrev[0] = None;
        Infos[i].SpecPrev[1] = None;
    }
}

// ====================================================
// Tracers
// ====================================================

// A spectator who is sent tracers: they spectate and haven't turned them off
function bool WantsTracers(CMMapInfo Info)
{
    local PlayerController PC;

    if (Info == None || Info.bDeleteMe || !Info.bTracersOn)
        return false;

    PC = PlayerController(Info.Owner);
    return PC != None && PC.PlayerReplicationInfo != None && PC.PlayerReplicationInfo.bOnlySpectator;
}

// A spectator, whether or not they want tracers
function bool IsSpectatorInfo(CMMapInfo Info)
{
    local PlayerController PC;

    if (Info == None || Info.bDeleteMe)
        return false;

    PC = PlayerController(Info.Owner);
    return PC != None && PC.PlayerReplicationInfo != None && PC.PlayerReplicationInfo.bOnlySpectator;
}

// How far Pt is from the stretch A to B, squared
static function float DistToSegmentSq(vector Pt, vector A, vector B)
{
    local vector AB;
    local float LenSq, T;

    AB = B - A;
    LenSq = VSizeSq(AB);
    if (LenSq < 1.0)
        return VSizeSq(Pt - A);

    T = FClamp(((Pt - A) Dot AB) / LenSq, 0.0, 1.0);
    return VSizeSq(Pt - (A + AB * T));
}

// A bullet flew from A to B: every watched player within NEAR_RADIUS of that stretch, other than whoever fired it, is
// marked as having bullets close by for NEAR_HOLD seconds
function NoteNearMiss(vector A, vector B, Pawn Shooter)
{
    local int i;
    local float RadiusSq, R;
    local vector Lo, Hi, L;

    R = class'CMMapInfo'.const.NEAR_RADIUS;
    RadiusSq = R * R;
    // The box round the stretch, a near miss wide: anyone outside it can't be close, without working out the distance
    Lo.X = FMin(A.X, B.X) - R; Lo.Y = FMin(A.Y, B.Y) - R; Lo.Z = FMin(A.Z, B.Z) - R;
    Hi.X = FMax(A.X, B.X) + R; Hi.Y = FMax(A.Y, B.Y) + R; Hi.Z = FMax(A.Z, B.Z) + R;
    for (i = 0; i < Watched.Length; i++)
    {
        if (Watched[i].LastPawn == None || Watched[i].LastPawn.bDeleteMe || Watched[i].LastPawn == Shooter)
            continue;

        L = Watched[i].LastPawn.Location;
        if (L.X < Lo.X || L.X > Hi.X || L.Y < Lo.Y || L.Y > Hi.Y || L.Z < Lo.Z || L.Z > Hi.Z)
            continue;
        if (DistToSegmentSq(L, A, B) <= RadiusSq)
            Watched[i].NearUntil = WorldInfo.TimeSeconds + class'CMMapInfo'.const.NEAR_HOLD;
    }
}

// Whether any watched player (other than the shooter) is close enough to the line from A to B for a near miss
function bool AnyoneNear(vector A, vector B, Pawn Shooter)
{
    local int i;
    local float RadiusSq;

    RadiusSq = class'CMMapInfo'.const.NEAR_RADIUS * class'CMMapInfo'.const.NEAR_RADIUS;
    for (i = 0; i < Watched.Length; i++)
    {
        if (Watched[i].LastPawn != None && !Watched[i].LastPawn.bDeleteMe && Watched[i].LastPawn != Shooter
            && DistToSegmentSq(Watched[i].LastPawn.Location, A, B) <= RadiusSq)
            return true;
    }
    return false;
}

// 1 while bullets have recently passed close to the watched player, otherwise 0
function byte NearFlagFor(ROPlayerReplicationInfo PRI)
{
    local int Index;

    Index = FindWatched(PRI, LastWatched);
    return (Index != INDEX_NONE && WorldInfo.TimeSeconds < Watched[Index].NearUntil) ? 1 : 0;
}

// The projectiles come round in the same order each look, so the entry is nearly always the one after the last found:
// that one is tried first, and the whole list only searched when it isn't
function int FindTracked(Projectile P, optional int Guess = -1)
{
    local int i;

    if (Guess >= 0 && Guess < Tracked.Length && Tracked[Guess].Proj == P)
        return Guess;
    for (i = 0; i < Tracked.Length; i++)
    {
        if (Tracked[i].Proj == P)
            return i;
    }
    return INDEX_NONE;
}

// The kind of path and the team it is for (the team of whoever fired or threw it), packed as TraceSegment.Data
function byte TraceDataFor(Projectile P)
{
    local byte Kind, Team;

    if (ROBullet(P) != None)
        Kind = class'CMMapInfo'.const.TRACE_BULLET;
    else if (ROThrowableExplosiveProjectile(P) != None || ROLaunchedGrenadeProjectile(P) != None)
        Kind = class'CMMapInfo'.const.TRACE_GRENADE;
    else
        Kind = class'CMMapInfo'.const.TRACE_SHELL;

    Team = ProjectileTeam(P, Kind != class'CMMapInfo'.const.TRACE_BULLET);
    if (Team > 1)
        Team = class'CMMapInfo'.const.TRACE_NO_TEAM;
    return Kind + Team * class'CMMapInfo'.const.TRACE_TEAM_STEP;
}

// The team of whoever fired or threw a projectile. Fire support (the commander's artillery and aircraft, and CMenu's) has
// no pawn behind its shells and bombs: their team is the controller that called it, or, when nobody on a team did (a
// spectator or an admin calling for the other team), the barrage or aircraft it came from. With bStrikes those are looked
// for; 255 when no team is found.
function byte ProjectileTeam(Projectile P, bool bStrikes)
{
    local Controller C;
    local ROArtillerySpawner Spawner;
    local ROSupportAircraft Aircraft;
    local float D, BestD;
    local byte Team;

    Team = (P.Instigator != None) ? P.Instigator.GetTeamNum() : 255;
    if (Team <= 1)
        return Team;

    C = (P.InstigatorController != None) ? P.InstigatorController : Controller(P.Owner);
    if (C != None && C.GetTeamNum() <= 1)
        return C.GetTeamNum();
    if (ROSupportAircraft(P.Owner) != None)
        return ROSupportAircraft(P.Owner).OwningTeam;
    if (ROArtillerySpawner(P.Owner) != None)
        return ROArtillerySpawner(P.Owner).OwningTeam;
    if (!bStrikes)
        return 255;

    // The barrage that fired it, or the nearest one (shells start above the target, spread around the barrage); bombs and
    // napalm start at the aircraft
    BestD = STRIKE_SEARCH;
    foreach DynamicActors(class'ROArtillerySpawner', Spawner)
    {
        if (Spawner.LastSpawnedShell == P)
            return Spawner.OwningTeam;
        D = VSize2D(Spawner.Location - P.Location);
        if (D < BestD)
        {
            BestD = D;
            Team = Spawner.OwningTeam;
        }
    }
    foreach DynamicActors(class'ROSupportAircraft', Aircraft)
    {
        D = VSize(Aircraft.Location - P.Location);
        if (D < BestD)
        {
            BestD = D;
            Team = Aircraft.OwningTeam;
        }
    }
    return Team;
}

// The AC-47 fires traces into its target area from the server (no bullet anyone can follow); the game only shows them as
// an effect. While it fires, each look adds lines from the plane into the target area (one at a player it is shooting at,
// when there is one), cut where they hit something, in the team colour of whoever called it. The lines point a little
// below the aim point (GUNSHIP_DIP), as the plane's own tracers do.
function TrackGunships(out array<CMMapInfo.TraceSegment> Segs, bool bNear, bool bTracers)
{
    local ROGunshipAircraft Ship;
    local ROGunshipTarget Zone;
    local Actor Victim;
    local vector Aim, Start, End, Dir, HitLoc, HitNormal;
    local float R, Height;
    local byte Data, Team;
    local int i;

    foreach DynamicActors(class'ROGunshipAircraft', Ship)
    {
        Zone = Ship.TargetZone;
        if (Zone == None || !Zone.bFiring || Ship.bShotDown || Ship.bAbortStrike || Ship.bDeleteMe)
            continue;

        Team = Ship.OwningTeam;
        if (Team > 1)
            Team = class'CMMapInfo'.const.TRACE_NO_TEAM;
        Data = class'CMMapInfo'.const.TRACE_BULLET + Team * class'CMMapInfo'.const.TRACE_TEAM_STEP;
        Zone.GetBoundingCylinder(R, Height);

        for (i = 0; i < GUNSHIP_LINES; i++)
        {
            Victim = (i == 0 && Zone.TargetList.Length > 0) ? Zone.TargetList[Rand(Zone.TargetList.Length)] : None;
            if (Victim != None)
                Aim = Victim.Location;
            else
            {
                Aim = Zone.Location;
                Aim.X += (FRand() * 2.0 - 1.0) * R;
                Aim.Y += (FRand() * 2.0 - 1.0) * R;
            }

            // From just outside the plane, on as far again as the aim point and a little more, to the ground
            Dir = GunshipDir(Ship.Location, Aim);
            Start = Ship.Location + Dir * 300.0;
            End = Start + Dir * (VSize(Aim - Start) + 2500.0);
            if (Trace(HitLoc, HitNormal, End, Start, true) == None)
                HitLoc = End;
            if (bTracers)
                AddSegment(Segs, Start, HitLoc, Data);
            if (bNear)
                NoteNearMiss(Start, HitLoc, None);
        }
    }
}

// The way an AC-47 line points: towards the aim point, tipped GUNSHIP_DIP further down
static function vector GunshipDir(vector From, vector Aim)
{
    local rotator Rot;

    Rot = rotator(Aim - From);
    Rot.Pitch = Max(NormalizeRotAxis(Rot.Pitch) - GUNSHIP_DIP, -16384);
    return vector(Rot);
}

// The pawns come round in the same order each look, so the entry is nearly always the one after the last found: that one
// is tried first, and the whole list only searched when it isn't
function int FindFlash(Pawn Shooter, int Guess)
{
    local int i;

    if (Guess >= 0 && Guess < Flashes.Length && Flashes[Guess].Shooter == Shooter)
        return Guess;
    for (i = 0; i < Flashes.Length; i++)
    {
        if (Flashes[i].Shooter == Shooter)
            return i;
    }
    return INDEX_NONE;
}

// Shots that are never a projectile the server can follow. The game's guns fire "hybrid" shots: a short trace first (25
// to 50 meters, by gun), and a real bullet only when that hits nothing.
//  - A shot that hits something close is never a bullet, for anyone: the server only learns where it hit, as the
//    shooter's flash location (their flash count doesn't change). Its path is a line from the muzzle to there.
//  - A shot that flies on is a bullet only on the computer of the player who fired it (client side hit detection): the
//    server only hears that they fired, as their flash count going up. Its path is a trace from the muzzle along the
//    shooter's aim to the first thing it meets; penetration and bullet drop are not followed. Bots and a listen
//    server's host fire real bullets the server follows, so theirs are rebuilt only when no new bullet of theirs was seen
//    in this look.
function TrackHitscan(out array<CMMapInfo.TraceSegment> Segs, bool bNear, bool bTracers)
{
    local ROPawn ROP;
    local ROWeapon ROW;
    local ROMapInfo ROMI;
    local FlashWatch Watch;
    local vector Origin, Dir, End, HitLoc, HitNormal;
    local Actor Hit;
    local float Range;
    local int i, Index, Guess, Traces;
    local byte Data, Team;
    local bool bShot, bCloseHit;

    ROMI = ROMapInfo(WorldInfo.GetMapInfo());
    Range = (ROMI != None && ROMI.MaxShootingRange > 0.0) ? ROMI.MaxShootingRange : MAX_HITSCAN_RANGE;
    Range = FMin(Range, MAX_HITSCAN_RANGE);

    for (i = 0; i < Flashes.Length; i++)
        Flashes[i].bSeen = false;
    Guess = 0;

    foreach WorldInfo.AllPawns(class'ROPawn', ROP)
    {
        if (ROP.bDeleteMe || ROP.Health <= 0)
            continue;

        Index = FindFlash(ROP, Guess);
        if (Index == INDEX_NONE)
        {
            Watch.Shooter = ROP;
            Watch.LastCount = ROP.FlashCount;
            Watch.LastFlashLoc = ROP.FlashLocation;
            Watch.bSeen = true;
            Flashes.AddItem(Watch);
            Guess = Flashes.Length;
            continue;
        }
        Guess = Index + 1;

        // A new count is a shot that flies on; a new flash location is a shot that hit something close. The game sets
        // both back to 0 when the shooter stops firing, which is neither.
        Flashes[Index].bSeen = true;
        bShot = ROP.FlashCount != Flashes[Index].LastCount && ROP.FlashCount != 0;
        bCloseHit = ROP.FlashLocation != Flashes[Index].LastFlashLoc && !IsZero(ROP.FlashLocation);
        Flashes[Index].LastCount = ROP.FlashCount;
        Flashes[Index].LastFlashLoc = ROP.FlashLocation;
        if (!bShot && !bCloseHit)
            continue;

        ROW = ROWeapon(ROP.Weapon);
        if (ROW == None || !FiresBullets(ROW, bCloseHit ? ROP.FiringMode : ROW.CurrentFireMode))
            continue;
        Origin = ROW.GetPhysicalFireStartLoc();

        if (bCloseHit)
        {
            // Where it hit is known: no trace needed
            HitLoc = ROP.FlashLocation;
        }
        else
        {
            // A bullet the server followed has its own line
            if (FreshShooters.Find(ROP) != INDEX_NONE)
                continue;

            // Where the gun points, without a fresh random spread (the real shot's spread isn't known here)
            Dir = ROW.GetAdjustedAimVector(Origin, true);
            End = Origin + Dir * Range;

            // The long trace is the cost: it is only made for spectators who want tracers, or when someone could have
            // had a near miss along the line, and only so many a look
            if (!bTracers && !(bNear && AnyoneNear(Origin, End, ROP)))
                continue;
            if (Traces >= MAX_HITSCAN_TRACES)
                continue;
            Traces++;

            Hit = Trace(HitLoc, HitNormal, End, Origin, true);
            if (Hit == ROP)
            {
                // Started inside the shooter: go on from there
                Origin = HitLoc + Dir * 5.0;
                Hit = Trace(HitLoc, HitNormal, End, Origin, true);
            }
            if (Hit == None)
                HitLoc = End;
        }

        Team = ROP.GetTeamNum();
        if (Team > 1)
            Team = class'CMMapInfo'.const.TRACE_NO_TEAM;
        Data = class'CMMapInfo'.const.TRACE_BULLET + Team * class'CMMapInfo'.const.TRACE_TEAM_STEP;
        if (bTracers)
            AddSegment(Segs, Origin, HitLoc, Data);
        if (bNear)
            NoteNearMiss(Origin, HitLoc, ROP);
    }

    for (i = Flashes.Length - 1; i >= 0; i--)
    {
        if (!Flashes[i].bSeen)
            Flashes.Remove(i, 1);
    }
}

// A gun's fire mode that shoots bullets: plain bullets, or the hybrid shot (EWFT_Custom) most of the game's guns use. Not
// the bayonet or the butt (which also set a flash location when they hit), grenade launchers or rockets.
function bool FiresBullets(ROWeapon ROW, byte Mode)
{
    if (Mode == class'ROWeapon'.const.MELEE_ATTACK_FIREMODE || Mode >= ROW.WeaponFireTypes.Length)
        return false;
    if (ROW.WeaponFireTypes[Mode] != EWFT_Projectile && ROW.WeaponFireTypes[Mode] != EWFT_Custom)
        return false;
    return ClassIsChildOf(ROW.GetProjectileClass(), class'ROBullet');
}

// Adds a segment, shells and grenades ahead of bullets, so a firefight's bullets can't crowd them out
function AddSegment(out array<CMMapInfo.TraceSegment> Segs, vector From, vector To, byte Data)
{
    local CMMapInfo.TraceSegment Seg;

    if (VSizeSq(To - From) < MIN_SEGMENT * MIN_SEGMENT)
        return;

    Seg.From = From;
    Seg.To = To;
    Seg.Data = Data;
    if (class'CMMapInfo'.static.TraceKindOf(Data) == class'CMMapInfo'.const.TRACE_BULLET)
        Segs.AddItem(Seg);
    else
        Segs.InsertItem(0, Seg);
}

// Every TRACK_STEP: the stretch each projectile has flown since the last look, to every spectator who wants it. A
// projectile that has gone (it hit something) gets a last stretch on to what it hit, found by tracing along its last
// heading, since it was destroyed somewhere between two looks.
function TrackProjectiles()
{
    local array<CMMapInfo.TraceSegment> Segs;
    local Projectile P;
    local TrackedShot Shot;
    local vector HitLoc, HitNormal, Gone;
    local float Age;
    local bool bWanted, bTracers, bNear;
    local int i, Index, Guess;

    // Tracers go to spectators who want them; near misses are noted whenever the spectator overlay is on and someone spectates
    if (TracersEnabled())
    {
        for (i = 0; i < Infos.Length && !bTracers; i++)
            bTracers = WantsTracers(Infos[i]);
    }
    if (SpectatorOverlay())
    {
        for (i = 0; i < Infos.Length && !bNear; i++)
            bNear = IsSpectatorInfo(Infos[i]);
    }
    bWanted = bTracers || bNear;

    if (!bWanted)
    {
        Tracked.Length = 0;
        Flashes.Length = 0;
        FreshShooters.Length = 0;
        for (i = 0; i < Infos.Length; i++)
        {
            if (Infos[i] != None && !Infos[i].bDeleteMe && Infos[i].NetUpdateFrequency != class'CMMapInfo'.const.SLOW_RATE)
                Infos[i].NetUpdateFrequency = class'CMMapInfo'.const.SLOW_RATE;
        }
        return;
    }

    for (i = 0; i < Tracked.Length; i++)
        Tracked[i].bSeen = false;
    FreshShooters.Length = 0;
    Guess = 0;

    foreach DynamicActors(class'Projectile', P)
    {
        if (P.bDeleteMe || ROFlameProjectile(P) != None)
            continue;

        // One fired since the last look isn't tracked yet, so it needn't be searched for
        Index = P.CreationTime > LastTrackTime ? INDEX_NONE : FindTracked(P, Guess);
        if (Index == INDEX_NONE)
        {
            if (Tracked.Length >= MAX_TRACKED)
                continue;

            // Seen for the first time: its path starts where it was fired, which is back along its heading by its age
            Age = FClamp(WorldInfo.TimeSeconds - P.CreationTime, 0.0, TRACK_STEP * 2.0);
            Shot.Proj = P;
            Shot.Data = TraceDataFor(P);
            Shot.LastLoc = P.Location - P.Velocity * Age;
            Index = Tracked.Length;
            Tracked.AddItem(Shot);
            if (ROBullet(P) != None && P.Instigator != None)
                FreshShooters.AddItem(P.Instigator);
        }

        Tracked[Index].bSeen = true;
        Guess = Index + 1;
        if (bNear && ROBullet(P) != None)
            NoteNearMiss(Tracked[Index].LastLoc, P.Location, P.Instigator);
        AddSegment(Segs, Tracked[Index].LastLoc, P.Location, Tracked[Index].Data);
        Tracked[Index].LastLoc = P.Location;
        Tracked[Index].LastVel = P.Velocity;
    }

    LastTrackTime = WorldInfo.TimeSeconds;
    TrackHitscan(Segs, bNear, bTracers);
    TrackGunships(Segs, bNear, bTracers);

    for (i = Tracked.Length - 1; i >= 0; i--)
    {
        if (Tracked[i].bSeen)
            continue;

        Gone = Tracked[i].LastLoc + Tracked[i].LastVel * TRACK_STEP;
        if (Trace(HitLoc, HitNormal, Gone, Tracked[i].LastLoc, true) != None)
            AddSegment(Segs, Tracked[i].LastLoc, HitLoc, Tracked[i].Data);
        Tracked.Remove(i, 1);
    }

    for (i = 0; i < Infos.Length; i++)
    {
        if (Infos[i] == None || Infos[i].bDeleteMe)
            continue;

        if (bTracers && WantsTracers(Infos[i]))
        {
            Infos[i].NetUpdateFrequency = class'CMMapInfo'.const.TRACE_RATE;
            Infos[i].AddTracers(Segs, MAX_PER_STEP);
        }
        else if (Infos[i].NetUpdateFrequency != class'CMMapInfo'.const.SLOW_RATE)
            Infos[i].NetUpdateFrequency = class'CMMapInfo'.const.SLOW_RATE;
    }
}

// Vehicles nobody sits in, which the game's map shows nobody. Their team is the vehicle's own (255: neither).
function BuildEmptyVehicles(out array<CMMapInfo.SnapEntry> Vehicles)
{
    local ROVehicle ROV;
    local CMMapInfo.SnapEntry Entry;
    local int i;
    local bool bManned;

    Vehicles.Length = 0;
    foreach WorldInfo.AllPawns(class'ROVehicle', ROV)
    {
        if (ROV.bDeleteMe || ROV.bDeadVehicle || ROV.Health <= 0)
            continue;

        bManned = ROV.Driver != None || ROV.PlayerReplicationInfo != None;
        for (i = 0; i < ROV.Seats.Length && !bManned; i++)
            bManned = ROV.GetSeatPRI(i) != None;
        if (bManned)
            continue;

        Entry.PRI = None;
        Entry.Loc = ROV.Location;
        Entry.Data = class'CMMapInfo'.const.VEH_PRESENT + class'CMMapInfo'.static.GetKind(ROV, None) * class'CMMapInfo'.const.KIND_STEP
            + (ROV.Team < 2 ? int(ROV.Team) : class'CMMapInfo'.const.VEH_NO_TEAM);
        Vehicles.AddItem(Entry);
    }
}

// The players the game would put the spectator's camera on with "next" and "previous", in the order it goes through
// them (ROPlayerController.GetCamPRIs): the players list without the spectator, the chat and WebAdmin stand-ins and
// anyone with no team; then only those with a pawn the spectator may watch, going round from the one they watch now.
// Only for the camera modes that follow a player; free roaming and the map cameras get none.
function SetCameraCycle(CMMapInfo Info, PlayerController PC)
{
    local ROPlayerController ROPC;
    local array<PlayerReplicationInfo> List;
    local PlayerReplicationInfo PRI;
    local int i, Current, Index, Found;
    local byte MyTeam;

    Info.SpecNext[0] = None;
    Info.SpecNext[1] = None;
    Info.SpecPrev[0] = None;
    Info.SpecPrev[1] = None;

    ROPC = ROPlayerController(PC);
    if (ROPC == None || WorldInfo.GRI == None || ROPC.CurrentSpectateMode == SMODE_Roaming || ROPC.CurrentSpectateMode == SMODE_Viewpoint)
        return;

    MyTeam = `NEUTRAL_TEAM_INDEX;
    if (PC.PlayerReplicationInfo.Team != None)
        MyTeam = PC.PlayerReplicationInfo.Team.TeamIndex;
    for (i = 0; i < WorldInfo.GRI.PRIArray.Length; i++)
    {
        PRI = WorldInfo.GRI.PRIArray[i];
        if (PRI == None || PRI == PC.PlayerReplicationInfo || PRI.PlayerName == "<<TeamChatProxy>>" || PRI.PlayerName == "<<WebAdmin>>"
            || PRI.Team == None || PRI.Team.TeamIndex == `NEUTRAL_TEAM_INDEX || (MyTeam != `NEUTRAL_TEAM_INDEX && PRI.Team.TeamIndex != MyTeam))
            continue;
        List.AddItem(PRI);
    }
    if (List.Length == 0)
        return;

    Current = Max(0, List.Find(PC.RealViewTarget));

    // Next twice, then previous twice, each step from the one found before; never the one being watched again
    Index = Current;
    for (Found = 0; Found < 2; Found++)
    {
        Index = NextWatchable(PC, List, Index, 1);
        if (Index == INDEX_NONE || Index == Current)
            break;
        Info.SpecNext[Found] = ROPlayerReplicationInfo(List[Index]);
    }
    Index = Current;
    for (Found = 0; Found < 2; Found++)
    {
        Index = NextWatchable(PC, List, Index, -1);
        if (Index == INDEX_NONE || Index == Current)
            break;
        Info.SpecPrev[Found] = ROPlayerReplicationInfo(List[Index]);
    }
}

// The next player in List after From (Dir 1, or -1 for before) that the camera can go to, or INDEX_NONE
function int NextWatchable(PlayerController PC, array<PlayerReplicationInfo> List, int From, int Dir)
{
    local int i, Index;
    local Controller C;

    Index = From;
    for (i = 0; i < List.Length; i++)
    {
        Index = (Index + Dir + List.Length) % List.Length;
        C = Controller(List[Index].Owner);
        if (C != None && C.Pawn != None && WorldInfo.Game.CanSpectate(PC, List[Index]))
            return Index;
    }
    return INDEX_NONE;
}

// Guess is tried first (see FindTracked)
function int FindWatched(ROPlayerReplicationInfo PRI, optional int Guess = -1)
{
    local int i;

    if (Guess >= 0 && Guess < Watched.Length && Watched[Guess].PRI == PRI)
        return Guess;
    for (i = 0; i < Watched.Length; i++)
    {
        if (Watched[i].PRI == PRI)
            return i;
    }
    return INDEX_NONE;
}

// Counts the player's hits: a drop in health on the same pawn since the last look. Returns the count, 0 to 3.
function byte WatchPlayer(ROPlayerReplicationInfo PRI, Pawn P, vector Loc, byte Data)
{
    local int Index;

    Index = FindWatched(PRI, LastWatched + 1);
    if (Index == INDEX_NONE)
    {
        Index = Watched.Length;
        Watched.Length = Index + 1;
        Watched[Index].PRI = PRI;
    }
    LastWatched = Index;

    if (Watched[Index].LastPawn == P && P.Health < Watched[Index].LastHealth)
        Watched[Index].HurtCount = (Watched[Index].HurtCount + 1) % 4;
    Watched[Index].LastPawn = P;
    Watched[Index].LastHealth = P.Health;
    Watched[Index].Loc = Loc;
    Watched[Index].Data = Data;
    Watched[Index].SeenTime = WorldInfo.TimeSeconds;
    return Watched[Index].HurtCount;
}

// Players watched before who weren't alive this time have died (or left, or stopped playing): spectators see them dead
// where their body is for a few seconds. Those still within that time go into Everyone.
function UpdateRecentDead(out array<CMMapInfo.SnapEntry> Everyone)
{
    local CMMapInfo.SnapEntry Entry;
    local DeadPlayer Dead;
    local int i;

    for (i = Watched.Length - 1; i >= 0; i--)
    {
        if (Watched[i].SeenTime == WorldInfo.TimeSeconds)
            continue;

        if (Watched[i].PRI != None && !Watched[i].PRI.bDeleteMe && class'CMMapInfo'.static.PlayingTeam(Watched[i].PRI) != 255)
        {
            Dead.PRI = Watched[i].PRI;
            Dead.Loc = (Watched[i].LastPawn != None && !Watched[i].LastPawn.bDeleteMe) ? Watched[i].LastPawn.Location : Watched[i].Loc;
            Dead.Data = (Watched[i].Data & class'CMMapInfo'.const.FLAG_SOUTH) + class'CMMapInfo'.const.FLAG_DEAD;
            Dead.DeathTime = WorldInfo.TimeSeconds;
            RecentDead.AddItem(Dead);
        }
        Watched.Remove(i, 1);
    }

    for (i = RecentDead.Length - 1; i >= 0; i--)
    {
        // Gone, alive again, or dead long enough
        if (RecentDead[i].PRI == None || RecentDead[i].PRI.bDeleteMe || FindWatched(RecentDead[i].PRI) != INDEX_NONE
            || WorldInfo.TimeSeconds - RecentDead[i].DeathTime > DEAD_ICON_TIME)
        {
            RecentDead.Remove(i, 1);
            continue;
        }

        Entry.PRI = RecentDead[i].PRI;
        Entry.Loc = RecentDead[i].Loc;
        Entry.Data = RecentDead[i].Data;
        Everyone.AddItem(Entry);
    }
}

// Every living player (for spectators, empty when the overlay is off or bNoSpectators), and for each team the teammates
// the game's map leaves out, with those who have just died
function BuildSnapshots(out array<CMMapInfo.SnapEntry> Everyone, out array<CMMapInfo.SnapEntry> TeamLeftOut0,
    out array<CMMapInfo.SnapEntry> TeamLeftOut1, optional bool bNoSpectators)
{
    local Controller C;
    local ROPlayerReplicationInfo ROPRI;
    local ROTeamInfo ROTI;
    local CMMapInfo.SnapEntry Entry;
    local ROGameReplicationInfo ROGRI;
    local int i, Index;
    local byte Team;
    local bool bOverlay;

    bOverlay = SpectatorOverlay() && !bNoSpectators;
    ROGRI = ROGameReplicationInfo(WorldInfo.GRI);
    Everyone.Length = 0;
    TeamLeftOut0.Length = 0;
    TeamLeftOut1.Length = 0;

    // Nobody to build the every-player list for, and every player has a place on the game's own map: nothing to do
    if (!bOverlay && LeftOut.Length == 0 && !TeamOverflows(ROGRI))
        return;

    foreach WorldInfo.AllControllers(class'Controller', C)
    {
        ROPRI = ROPlayerReplicationInfo(C.PlayerReplicationInfo);
        if (ROPRI == None || ROPRI.bOnlySpectator || ROPRI.Team == None || ROPRI.Team.TeamIndex > 1
            || C.Pawn == None || C.Pawn.bDeleteMe || C.Pawn.Health <= 0)
            continue;

        ROTI = ROTeamInfo(ROPRI.Team);
        Entry.PRI = ROPRI;
        Entry.Loc = C.Pawn.Location;
        Entry.Data = ROPRI.Team.TeamIndex + class'CMMapInfo'.static.GetKind(C.Pawn, ROTI) * class'CMMapInfo'.const.KIND_STEP;
        if (ROPRI.bIsSquadLeader || class'CMMapInfo'.static.IsCommander(ROPRI))
            Entry.Data += class'CMMapInfo'.const.FLAG_LEADER;

        if (bOverlay)
        {
            Entry.Data += WatchPlayer(ROPRI, C.Pawn, Entry.Loc, Entry.Data) * class'CMMapInfo'.const.HURT_STEP;
            Entry.Near = NearFlagFor(ROPRI);
            Everyone.AddItem(Entry);
            Entry.Near = 0;
            Entry.Data = Entry.Data % class'CMMapInfo'.const.HURT_STEP; // the teammates' maps don't use it
        }

        if (HasMapPlace(ROPRI, ROTI))
            continue;

        if (ROPRI.Team.TeamIndex == 0)
            TeamLeftOut0.AddItem(Entry);
        else
            TeamLeftOut1.AddItem(Entry);

        Index = FindLeftOut(ROPRI);
        if (Index == INDEX_NONE)
        {
            Index = LeftOut.Length;
            LeftOut.Length = Index + 1;
            LeftOut[Index].PRI = ROPRI;
        }
        LeftOut[Index].Loc = Entry.Loc;
        LeftOut[Index].Data = Entry.Data;
        LeftOut[Index].SeenTime = WorldInfo.TimeSeconds;
        LeftOut[Index].DeathTime = 0;
    }

    if (bOverlay)
        UpdateRecentDead(Everyone);

    // Left-out teammates who weren't alive this time: just died (shown dead for a moment), left, or got a place
    for (i = LeftOut.Length - 1; i >= 0; i--)
    {
        if (LeftOut[i].SeenTime == WorldInfo.TimeSeconds)
            continue;

        ROPRI = LeftOut[i].PRI;
        Team = class'CMMapInfo'.static.PlayingTeam(ROPRI);
        if (ROPRI == None || ROPRI.bDeleteMe || Team == 255 || HasMapPlace(ROPRI, ROTeamInfo(ROPRI.Team)))
        {
            LeftOut.Remove(i, 1);
            continue;
        }

        if (LeftOut[i].DeathTime == 0)
            LeftOut[i].DeathTime = WorldInfo.TimeSeconds;
        if (WorldInfo.TimeSeconds - LeftOut[i].DeathTime > DEAD_ICON_TIME)
        {
            LeftOut.Remove(i, 1);
            continue;
        }
        if (ROGRI != None && ROGRI.bDisableTeamDeathIcons)
            continue;

        Entry.PRI = ROPRI;
        Entry.Loc = LeftOut[i].Loc;
        Entry.Data = Team + class'CMMapInfo'.const.FLAG_DEAD;
        if (Team == 0)
            TeamLeftOut0.AddItem(Entry);
        else
            TeamLeftOut1.AddItem(Entry);
    }
}

// Whether a team has more players than the game's map has places for (only then are teammates left out of it)
function bool TeamOverflows(ROGameReplicationInfo ROGRI)
{
    local ROTeamInfo ROTI;
    local int t;

    if (ROGRI == None)
        return true;
    for (t = 0; t < 2; t++)
    {
        ROTI = ROTeamInfo(ROGRI.Teams[t]);
        if (ROTI != None && ROTI.Size > ArrayCount(ROTI.TeamPRIArray))
            return true;
    }
    return false;
}

// ====================================================
// Adding and removing drawings
// ====================================================

// A drawing has arrived from a player: check it, then pass it on to everyone who may see it
function bool CommitItem(CMMapInfo From, CMMapInfo.PendingMapItem P)
{
    local PlayerController PC;
    local MapDrawItem Item;
    local byte Team, Squad;
    local int i, Count, Oldest;
    local bool bAdmin;

    PC = PlayerController(From.Owner);
    if (PC == None || PC.PlayerReplicationInfo == None)
        return false;

    if (!DrawingEnabled())
    {
        PrivateMessage(PC, "Map drawing is turned off on this server.");
        return false;
    }

    if (P.Kind >= class'CMMapInfo'.const.NUM_KINDS || P.Colour >= class'CMMapInfo'.const.NUM_COLOURS
        || P.Icon >= class'CMMapInfo'.const.NUM_ICONS || (Len(P.Points) % class'CMMapInfo'.const.POINT_CHARS) != 0
        || !class'CMMapInfo'.static.PointCountOk(P.Kind, Len(P.Points) / class'CMMapInfo'.const.POINT_CHARS)
        || (P.Kind == class'CMMapInfo'.const.KIND_TEXT && P.Text == ""))
        return false;

    bAdmin = IsAdmin(PC);
    if (class'CMMapInfo'.static.IsZone(P.Kind) && !bAdmin)
    {
        PrivateMessage(PC, "Only logged in admins can mark movement restrictions.");
        return false;
    }
    if (!class'CMMapInfo'.static.ResolveChannel(PC.PlayerReplicationInfo, P.Channel, bAdmin, bDrawingLocked, Team, Squad))
    {
        if (bDrawingLocked && !bAdmin)
            PrivateMessage(PC, "An admin has turned map drawing off for players.");
        else
            PrivateMessage(PC, "You can't draw for "$class'CMMapInfo'.static.ChannelName(P.Channel)$".");
        return false;
    }

    if (!From.UseAllowance())
    {
        PrivateMessage(PC, "You are drawing too fast. Wait a moment.");
        return false;
    }

    // Over their limit, their oldest drawing makes room. Markers stay until someone erases them, so a player with only
    // markers left has to erase one first.
    Oldest = INDEX_NONE;
    for (i = 0; i < Items.Length; i++)
    {
        if (Items[i].OwnerID == PC.PlayerReplicationInfo.PlayerID)
        {
            if (Oldest == INDEX_NONE && !class'CMMapInfo'.static.StaysUntilErased(Items[i].Kind))
                Oldest = i;
            Count++;
        }
    }
    if (Count >= PerPlayerLimit())
    {
        if (Oldest == INDEX_NONE)
        {
            PrivateMessage(PC, "You have "$Count$" markers and movement restrictions on the map, the most you can have. Erase one to draw more.");
            return false;
        }
        RemoveItemAt(Oldest);
    }
    if (Items.Length >= MAX_ITEMS)
    {
        Oldest = OldestNonMarker();
        if (Oldest == INDEX_NONE)
        {
            PrivateMessage(PC, "The map is full of markers and movement restrictions. Erase some to draw more.");
            return false;
        }
        RemoveItemAt(Oldest);
    }

    Item.ID = ++NextID;
    Item.Kind = P.Kind;
    Item.Colour = P.Colour;
    Item.Team = Team;
    Item.Squad = Squad;
    Item.Icon = P.Icon;
    Item.OwnerID = PC.PlayerReplicationInfo.PlayerID;
    Item.OwnerName = PC.PlayerReplicationInfo.PlayerName;
    Item.Text = P.Text;
    Item.Points = P.Points;
    Item.OwnerToken = P.Token;
    Items.AddItem(Item);
    bBoundariesDirty = true;

    for (i = 0; i < Infos.Length; i++)
    {
        if (Infos[i] != None && Infos[i].LastViewerKey != -1 && CanInfoSee(Infos[i], Item.Team, Item.Squad, Item.OwnerID))
            Infos[i].AddQueue.AddItem(Item.ID);
    }
    return true;
}

// The Builder's build zones: whether a spot is inside one drawn for Team (or for everyone). Zones is how many there are.
function bool InBuildZone(byte Team, vector Loc, out int Zones)
{
    local array<vector2D> Pts;
    local int i;

    Zones = 0;
    for (i = 0; i < Items.Length; i++)
    {
        if (class'CMMapInfo'.static.IsBuildZone(Items[i].Kind, Items[i].Text) && class'CMMapInfo'.static.BuildZoneFor(Items[i].Team, Team))
        {
            Zones++;
            class'CMMapInfo'.static.DecodePoints(Items[i].Points, Pts);
            if (class'CMMapInfo'.static.PointInZone(Items[i].Kind, Pts, Loc))
                return true;
        }
    }
    return false;
}

// ====================================================
// Boundaries
// ====================================================

function RebuildBoundaries()
{
    local BoundaryZone Z;
    local int i;

    bBoundariesDirty = false;
    Boundaries.Length = 0;
    for (i = 0; i < Items.Length; i++)
    {
        if (!class'CMMapInfo'.static.IsBoundary(Items[i].Kind, Items[i].Text))
            continue;
        // A boundary set to hold one team holds it whoever the drawing is for; otherwise it holds the team it is drawn
        // for (or everyone). One drawn only for spectators or one player holds nobody.
        Z.Team = class'CMMapInfo'.static.BoundaryTeam(Items[i].Text, Items[i].Team);
        if (Z.Team > class'CMMapInfo'.const.TEAM_EVERYONE)
            continue;
        Z.Kind = Items[i].Kind;
        class'CMMapInfo'.static.DecodePoints(Items[i].Points, Z.Pts);
        Boundaries.AddItem(Z);
    }
}

// Whether a spot is inside a boundary drawn for Team (or for everyone), or with objective boundaries on, inside an
// objective that holds Team. Open lines aren't an area, so never count.
function bool InBoundary(byte Team, vector Loc)
{
    local int i;

    if (bBoundariesDirty)
        RebuildBoundaries();
    for (i = 0; i < Boundaries.Length; i++)
    {
        if (class'CMMapInfo'.static.BuildZoneFor(Boundaries[i].Team, Team)
            && class'CMMapInfo'.static.PointInZone(Boundaries[i].Kind, Boundaries[i].Pts, Loc))
            return true;
    }
    return ObjHolds != OBJ_HOLDS_OFF && InObjectiveBoundary(Team, Loc);
}

// Objective boundaries: whether a spot is inside an objective in play (the map's own or one built with the Builder) that
// holds Team
function bool InObjectiveBoundary(byte Team, vector Loc)
{
    local ROGameReplicationInfo GRI;
    local ROObjective O;
    local int i;

    GRI = ROGameReplicationInfo(WorldInfo.GRI);
    if (GRI == None)
        return false;
    for (i = 0; i < GRI.Objectives.Length; i++)
    {
        O = GRI.Objectives[i];
        if (O == None || O.bDeleteMe || !GRI.GetObjectiveEnabled(i) || !ObjectiveHolds(O, Team))
            continue;
        if (ObjectiveContains(O, Loc))
            return true;
    }
    return false;
}

// Whether an objective holds a player of Team, as ObjHolds says
function bool ObjectiveHolds(ROObjective O, byte Team)
{
    if (ObjHolds == OBJ_HOLDS_HOLDERS)
        return (Team == `AXIS_TEAM_INDEX && O.ObjState == OBJ_Axis) || (Team == `ALLIES_TEAM_INDEX && O.ObjState == OBJ_Allies);
    return class'CMMapInfo'.static.BuildZoneFor(ObjHolds, Team);
}

// Whether a spot is in an objective's area: a Builder objective's shape (height doesn't matter), or a map objective's
// volume, the area the game captures it in
static function bool ObjectiveContains(ROObjective O, vector Loc)
{
    if (CMAObjective(O) != None)
        return CMAObjective(O).bObjectiveReady && CMAObjective(O).ContainsLocation(Loc);
    return O.ObjVolume != None && O.ObjVolume.EncompassesPoint(Loc);
}

// Who objective boundaries hold, in words
static function string ObjHoldsWord(byte Holds)
{
    switch (Holds)
    {
        case OBJ_HOLDS_OFF:                        return "off";
        case OBJ_HOLDS_HOLDERS:                    return "the team holding each objective";
        case class'CMMapInfo'.const.TEAM_NORTH:    return "North";
        case class'CMMapInfo'.const.TEAM_SOUTH:    return "South";
    }
    return "everyone";
}

// mutate objboundaries: off, on / everyone, north, south or holders as ObjHolds; 254 when the word is none of these
static function byte ParseObjHolds(string Word)
{
    switch (Caps(Word))
    {
        case "OFF":
        case "0":
        case "FALSE":
            return OBJ_HOLDS_OFF;
        case "ON":
        case "1":
        case "TRUE":
        case "EVERYONE":
        case "ALL":
        case "BOTH":
            return class'CMMapInfo'.const.TEAM_EVERYONE;
        case "NORTH":
        case "N":
        case "AXIS":
            return class'CMMapInfo'.const.TEAM_NORTH;
        case "SOUTH":
        case "S":
        case "ALLIES":
            return class'CMMapInfo'.const.TEAM_SOUTH;
        case "HOLDERS":
        case "HOLDER":
        case "OWNERS":
        case "OWNER":
        case "DEFENDERS":
            return OBJ_HOLDS_HOLDERS;
    }
    return 254;
}

// Turns objective boundaries off or sets who they hold; everyone is told
function SetObjectiveBoundaries(PlayerController PC, byte Holds)
{
    ObjHolds = Holds;
    if (ObjHolds == OBJ_HOLDS_OFF)
        WorldInfo.Game.Broadcast(self, "[CMenu] "$PC.PlayerReplicationInfo.PlayerName$" turned objective boundaries off.");
    else
        WorldInfo.Game.Broadcast(self, "[CMenu] "$PC.PlayerReplicationInfo.PlayerName$" turned objective boundaries on: while the match is live, "
            $ObjHoldsWord(ObjHolds)$(ObjHolds == class'CMMapInfo'.const.TEAM_EVERYONE ? "" : " only")$" can't leave an objective they are in.");
}

// A boundary from corners an admin marked with the Builder (Mark Corner): straight lines round them, closed, drawn for
// everyone (so everyone sees it on the map and the ground), holding Holds (TEAM_EVERYONE, TEAM_NORTH or TEAM_SOUTH).
// With Draws CORNERS_RESTRICTION or CORNERS_BUILD_ZONE it is a movement restriction or a build zone instead, drawn for Holds
// (only that team sees a restriction; a build zone counts for that team). Corners clicked in an order that crosses itself
// are gone round instead, as for an objective. Returns its ID, 0 when it couldn't be made (Why says why).
function int AddCornerBoundary(PlayerController PC, array<Vector2D> Corners, byte Holds, out string Why,
    optional byte Draws = CORNERS_BOUNDARY)
{
    local MapDrawItem Item;
    local array<Vector2D> Shape;
    local int i, Oldest;

    Shape = class'CMAObjective'.static.CleanCorners(Corners);
    if (Shape.Length < class'CMAObjective'.const.MIN_CORNER_COUNT)
    {
        Why = "It needs at least "$class'CMAObjective'.const.MIN_CORNER_COUNT$" marked corners; you have marked "$Corners.Length$". Use Mark Corner at each corner first.";
        return 0;
    }
    if (!class'CMAObjective'.static.IsSimple(Shape))
        class'CMAObjective'.static.SortAroundMiddle(Shape);

    if (Items.Length >= MAX_ITEMS)
    {
        Oldest = OldestNonMarker();
        if (Oldest == INDEX_NONE)
        {
            Why = "The map is full of markers and movement restrictions. Erase some first.";
            return 0;
        }
        RemoveItemAt(Oldest);
    }

    Item.ID = ++NextID;
    Item.Kind = class'CMMapInfo'.const.KIND_ZONE_LINES;
    Item.Colour = BOUNDARY_COLOUR;
    Item.Team = class'CMMapInfo'.const.TEAM_EVERYONE;
    Item.Squad = class'CMMapInfo'.const.SQUAD_ALL;
    Item.OwnerID = PC.PlayerReplicationInfo.PlayerID;
    Item.OwnerName = PC.PlayerReplicationInfo.PlayerName;
    if (Draws == CORNERS_RESTRICTION || Draws == CORNERS_BUILD_ZONE)
    {
        Item.Team = Holds;
        Item.Text = Draws == CORNERS_BUILD_ZONE ? class'CMMapInfo'.const.BUILD_ZONE_TEXT : "";
    }
    else
    {
        Item.Text = class'CMMapInfo'.const.BOUNDARY_TEXT;
        if (Holds == class'CMMapInfo'.const.TEAM_NORTH)
            Item.Text $= class'CMMapInfo'.const.BOUNDARY_NORTH;
        else if (Holds == class'CMMapInfo'.const.TEAM_SOUTH)
            Item.Text $= class'CMMapInfo'.const.BOUNDARY_SOUTH;
    }
    for (i = 0; i < Shape.Length; i++)
        Item.Points $= class'CMMapInfo'.static.EncodePoint(Shape[i]);
    Item.Points $= class'CMMapInfo'.static.EncodePoint(Shape[0]); // the last point on the first closes it
    Items.AddItem(Item);
    bBoundariesDirty = true;

    for (i = 0; i < Infos.Length; i++)
    {
        if (Infos[i] != None && Infos[i].LastViewerKey != -1 && CanInfoSee(Infos[i], Item.Team, Item.Squad, Item.OwnerID))
            Infos[i].AddQueue.AddItem(Item.ID);
    }
    return Item.ID;
}

// mutate makeboundary [--holds everyone|north|south] (-h) [--draws boundary|restriction|buildzone] (-d): a boundary from
// the sender's marked corners (admins), or a movement restriction or build zone for that team
function MakeBoundaryCommand(PlayerController PC, array<string> Args)
{
    local DummyActor DA;
    local string Word, Why, What;
    local byte Holds, Draws;
    local int Count;

    if (!IsAdmin(PC))
    {
        PrivateMessage(PC, "Only logged in admins can make boundaries.");
        return;
    }
    DA = Mut.FindDummyActor(PC);
    if (DA == None)
        return;

    Word = class'CmdOptions'.static.GetOrPositional(Args, "holds", "h");
    if (Word == "")
        Holds = class'CMMapInfo'.const.TEAM_EVERYONE;
    else
        Holds = ParseObjHolds(Word);
    if (Holds != class'CMMapInfo'.const.TEAM_EVERYONE && Holds != class'CMMapInfo'.const.TEAM_NORTH
        && Holds != class'CMMapInfo'.const.TEAM_SOUTH)
    {
        PrivateMessage(PC, "--holds must be everyone, north or south.");
        return;
    }

    Word = class'CmdOptions'.static.Get(Args, "draws", "d");
    if (Word == "" || Word ~= "boundary" || Word ~= "boundaries")
        Draws = CORNERS_BOUNDARY;
    else if (Word ~= "restriction" || Word ~= "restrictions")
        Draws = CORNERS_RESTRICTION;
    else if (Word ~= "buildzone" || Word ~= "buildzones" || Word ~= "build")
        Draws = CORNERS_BUILD_ZONE;
    else
    {
        PrivateMessage(PC, "--draws must be boundary, restriction or buildzone.");
        return;
    }

    Count = DA.Corners.Length;
    if (AddCornerBoundary(PC, DA.Corners, Holds, Why, Draws) == 0)
    {
        PrivateMessage(PC, Why);
        return;
    }
    DA.ClearCornerMarkers(, true); // the floor and roof are for objectives: kept for the next one
    if (Draws == CORNERS_BOUNDARY)
    {
        PrivateMessage(PC, "Made a boundary from "$Count$" corners, holding "$ObjHoldsWord(Holds)
            $" while the match is live. Erase it on the map like any drawing.");
        return;
    }
    What = Draws == CORNERS_BUILD_ZONE ? "build zone" : "movement restriction";
    PrivateMessage(PC, "Made a "$What$" from "$Count$" corners, for "$ObjHoldsWord(Holds)$". Erase it on the map like any drawing.");
}

// What moves when this pawn moves: the vehicle for anyone in one (a gunner's seat moves with its vehicle), else the pawn
static function Actor BoundaryMover(Pawn P)
{
    if (ROWeaponPawn(P) != None && ROWeaponPawn(P).MyVehicle != None)
        return ROWeaponPawn(P).MyVehicle;
    if (P.DrivenVehicle != None)
        return BoundaryMover(P.DrivenVehicle);
    return P;
}

// While the match is live, a player who was inside a boundary for their team can't leave it: on foot or in a vehicle they
// are put back where they last were inside. Outside every boundary when the match goes live, or moved out by a
// teleport or a new life, they are free until they walk into one. Before the match is live nobody is held.
function KeepInBoundaries()
{
    local Controller C;
    local Actor Mover;
    local vector Loc;
    local int i, Team;
    local bool bLive;

    if (bBoundariesDirty)
        RebuildBoundaries();
    if (Boundaries.Length == 0 && ObjHolds == OBJ_HOLDS_OFF)
    {
        BoundWatch.Length = 0;
        return;
    }
    bLive = Mut != None && Mut.BoundariesLive();

    // Players who left or have no pawn are forgotten
    for (i = BoundWatch.Length - 1; i >= 0; i--)
    {
        if (BoundWatch[i].C == None || BoundWatch[i].C.bDeleteMe || BoundWatch[i].C.Pawn == None)
            BoundWatch.Remove(i, 1);
    }

    foreach WorldInfo.AllControllers(class'Controller', C)
    {
        if (C.Pawn == None || C.PlayerReplicationInfo == None || C.PlayerReplicationInfo.bOnlySpectator || C.Pawn.Health <= 0)
            continue;
        Team = C.GetTeamNum();
        if (Team > 1)
            continue;
        Mover = BoundaryMover(C.Pawn);
        Loc = Mover.Location;

        i = FindBoundWatch(C);
        if (BoundWatch[i].P != C.Pawn || VSize(Loc - BoundWatch[i].LastSeen) > BOUNDARY_JUMP)
        {
            // A new life, a seat change or a teleport: free until they are inside one again
            BoundWatch[i].P = C.Pawn;
            BoundWatch[i].bHasIn = false;
        }
        BoundWatch[i].LastSeen = Loc;

        if (InBoundary(Team, Loc))
        {
            BoundWatch[i].LastIn = Loc;
            BoundWatch[i].bHasIn = true;
        }
        else if (!bLive || !BoundWatch[i].bHasIn)
            BoundWatch[i].bHasIn = false;
        else
        {
            PutBack(Mover, BoundWatch[i].LastIn);
            BoundWatch[i].LastSeen = BoundWatch[i].LastIn;
            if (PlayerController(C) != None && WorldInfo.TimeSeconds >= BoundWatch[i].NextWarn)
            {
                BoundWatch[i].NextWarn = WorldInfo.TimeSeconds + BOUNDARY_WARN;
                PrivateMessage(PlayerController(C), "You can't leave this area while the match is live.");
            }
        }
    }
}

function int FindBoundWatch(Controller C)
{
    local BoundaryWatch W;
    local int i;

    for (i = 0; i < BoundWatch.Length; i++)
    {
        if (BoundWatch[i].C == C)
            return i;
    }
    W.C = C;
    W.P = C.Pawn;
    W.LastSeen = BoundaryMover(C.Pawn).Location;
    BoundWatch.AddItem(W);
    return BoundWatch.Length - 1;
}

// Back to a spot inside, stopped. A vehicle is a physics body, so the body is moved and stopped too.
function PutBack(Actor Mover, vector Spot)
{
    local Vehicle V;
    local vector Vel;

    V = Vehicle(Mover);
    if (V != None)
    {
        V.SetLocation(Spot);
        V.Velocity = vect(0, 0, 0);
        if (V.Mesh != None)
        {
            V.Mesh.SetRBPosition(Spot);
            V.Mesh.SetRBLinearVelocity(vect(0, 0, 0));
            V.Mesh.SetRBAngularVelocity(vect(0, 0, 0));
        }
        return;
    }
    if (!Mover.SetLocation(Spot))
        Mover.SetLocation(Spot + vect(0, 0, 10));
    // Stopped going out; a fall keeps falling
    Vel = Mover.Velocity;
    Vel.X = 0;
    Vel.Y = 0;
    Mover.Velocity = Vel;
}

// The oldest drawing that isn't a marker or movement restriction, INDEX_NONE when there are only those
function int OldestNonMarker()
{
    local int i;

    for (i = 0; i < Items.Length; i++)
    {
        if (!class'CMMapInfo'.static.StaysUntilErased(Items[i].Kind))
            return i;
    }
    return INDEX_NONE;
}

function bool CanInfoSee(CMMapInfo Info, byte Team, byte Squad, int OwnerID)
{
    local PlayerController PC;

    PC = PlayerController(Info.Owner);
    return PC != None && class'CMMapInfo'.static.CanSee(PC.PlayerReplicationInfo, Team, Squad, OwnerID);
}

function RemoveItemAt(int Index)
{
    local int i, Queued;

    for (i = 0; i < Infos.Length; i++)
    {
        if (Infos[i] == None)
            continue;

        // Not sent yet: just don't send it. Otherwise the player is told it's gone.
        Queued = Infos[i].AddQueue.Find(Items[Index].ID);
        if (Queued != INDEX_NONE)
            Infos[i].AddQueue.Remove(Queued, 1);
        else if (Infos[i].LastViewerKey != -1 && CanInfoSee(Infos[i], Items[Index].Team, Items[Index].Squad, Items[Index].OwnerID))
            Infos[i].RemoveQueue.AddItem(Items[Index].ID);
    }
    Items.Remove(Index, 1);
    bBoundariesDirty = true;
}

function EraseItem(PlayerController PC, int ID)
{
    local int Index;

    Index = FindItem(ID);
    if (PC == None || Index == INDEX_NONE)
        return;

    if (class'CMMapInfo'.static.CanEraseItem(PC.PlayerReplicationInfo, IsAdmin(PC), Items[Index].Kind, Items[Index].Team, Items[Index].Squad, Items[Index].OwnerID))
        RemoveItemAt(Index);
    else
        PrivateMessage(PC, "You can only erase your own drawings (squad leaders: your squad's, the commander: the team's).");
}

// The move tool: shifts a drawing the player may erase by DX, DY unreal units, and sends it again to everyone who sees
// it. A refused move puts it back on the mover's map.
function MoveItem(PlayerController PC, int ID, int DX, int DY)
{
    local array<vector2D> Points;
    local CMMapInfo Info;
    local string S;
    local int Index, i;
    local bool bAdmin;

    Index = FindItem(ID);
    if (PC == None || Index == INDEX_NONE)
        return;

    bAdmin = IsAdmin(PC);
    if (!class'CMMapInfo'.static.CanEraseItem(PC.PlayerReplicationInfo, bAdmin, Items[Index].Kind, Items[Index].Team, Items[Index].Squad, Items[Index].OwnerID)
        || (bDrawingLocked && !bAdmin))
    {
        if (bDrawingLocked && !bAdmin)
            PrivateMessage(PC, "An admin has turned map drawing off for players.");
        else
            PrivateMessage(PC, "You can only move your own drawings (squad leaders: your squad's, the commander: the team's).");
        Info = FindInfo(PC);
        if (Info != None)
            ResendItem(Info, ID);
        return;
    }

    class'CMMapInfo'.static.DecodePoints(Items[Index].Points, Points);
    for (i = 0; i < Points.Length; i++)
    {
        Points[i].X += DX;
        Points[i].Y += DY;
        S $= class'CMMapInfo'.static.EncodePoint(Points[i]);
    }
    Items[Index].Points = S;
    bBoundariesDirty = true;

    for (i = 0; i < Infos.Length; i++)
    {
        if (Infos[i] != None && Infos[i].LastViewerKey != -1 && CanInfoSee(Infos[i], Items[Index].Team, Items[Index].Squad, Items[Index].OwnerID))
            ResendItem(Infos[i], ID);
    }
}

// The middle-click menu on a drawing: a new colour, and for a marker a new icon (255 for either keeps it). Whoever may
// erase or move it may change it.
function RestyleItem(PlayerController PC, int ID, byte NewColour, byte NewIcon)
{
    local CMMapInfo Info;
    local int Index, i;
    local bool bAdmin;

    Index = FindItem(ID);
    if (PC == None || Index == INDEX_NONE)
        return;
    if ((NewColour != 255 && NewColour >= class'CMMapInfo'.const.NUM_COLOURS) || (NewIcon != 255 && NewIcon >= class'CMMapInfo'.const.NUM_ICONS))
        return;

    bAdmin = IsAdmin(PC);
    if (!class'CMMapInfo'.static.CanEraseItem(PC.PlayerReplicationInfo, bAdmin, Items[Index].Kind, Items[Index].Team, Items[Index].Squad, Items[Index].OwnerID)
        || (bDrawingLocked && !bAdmin))
    {
        if (bDrawingLocked && !bAdmin)
            PrivateMessage(PC, "An admin has turned map drawing off for players.");
        else
            PrivateMessage(PC, "You can only change your own drawings (squad leaders: your squad's, the commander: the team's).");
        Info = FindInfo(PC);
        if (Info != None)
            ResendItem(Info, ID);
        return;
    }

    if (NewColour != 255)
        Items[Index].Colour = NewColour;
    if (NewIcon != 255 && Items[Index].Kind == class'CMMapInfo'.const.KIND_MARKER)
        Items[Index].Icon = NewIcon;

    for (i = 0; i < Infos.Length; i++)
    {
        if (Infos[i] != None && Infos[i].LastViewerKey != -1 && CanInfoSee(Infos[i], Items[Index].Team, Items[Index].Squad, Items[Index].OwnerID))
            ResendItem(Infos[i], ID);
    }
}

// The player is sent a drawing again as it is now: taken off their map, then added back (removals go first)
function ResendItem(CMMapInfo Info, int ID)
{
    // Not sent to them yet: it will go as it is now
    if (Info.AddQueue.Find(ID) != INDEX_NONE)
        return;
    Info.RemoveQueue.AddItem(ID);
    Info.AddQueue.AddItem(ID);
}

// Takes away the player's newest drawing
function Undo(PlayerController PC)
{
    local int i;

    if (PC == None || PC.PlayerReplicationInfo == None)
        return;

    for (i = Items.Length - 1; i >= 0; i--)
    {
        if (Items[i].OwnerID == PC.PlayerReplicationInfo.PlayerID)
        {
            RemoveItemAt(i);
            return;
        }
    }
}

// Mode 0: the player's own drawings. 1: everything on Channel that they may erase. 2: everything (scrim admins).
// Returns how many went.
function int Clear(PlayerController PC, byte Mode, byte Channel)
{
    local PlayerReplicationInfo PRI;
    local byte Team, Squad;
    local int i, Count;
    local bool bAdmin;

    if (PC == None || PC.PlayerReplicationInfo == None)
        return 0;
    PRI = PC.PlayerReplicationInfo;
    bAdmin = IsAdmin(PC);

    if (Mode == 2)
    {
        if (!bAdmin)
        {
            PrivateMessage(PC, "Only scrim admins can clear every drawing.");
            return 0;
        }
        Count = Items.Length;
        ClearAll();
        return Count;
    }

    if (Mode == 1)
    {
        // Only squad leaders clear their squad, the commander their team and scrim admins anything. Clearing isn't
        // drawing, so the lock doesn't stop it.
        if (!class'CMMapInfo'.static.CanClearChannel(PRI, Channel, bAdmin)
            || !class'CMMapInfo'.static.ResolveChannel(PRI, Channel, bAdmin, false, Team, Squad))
        {
            if (Channel == class'CMMapInfo'.const.CH_SQUAD)
                PrivateMessage(PC, "Only the squad leader can clear the squad's drawings.");
            else if (Channel == class'CMMapInfo'.const.CH_TEAM)
                PrivateMessage(PC, "Only the commander can clear the team's drawings.");
            else
                PrivateMessage(PC, "You can't clear "$class'CMMapInfo'.static.ChannelName(Channel)$".");
            return 0;
        }
    }

    for (i = Items.Length - 1; i >= 0; i--)
    {
        if (Mode == 0)
        {
            if (Items[i].OwnerID != PRI.PlayerID)
                continue;
        }
        else if (Items[i].Team != Team || Items[i].Squad != Squad
            || !class'CMMapInfo'.static.CanEraseItem(PRI, bAdmin, Items[i].Kind, Items[i].Team, Items[i].Squad, Items[i].OwnerID))
            continue;

        RemoveItemAt(i);
        Count++;
    }
    return Count;
}

function ClearAll()
{
    local int i;

    Items.Length = 0;
    bBoundariesDirty = true;
    for (i = 0; i < Infos.Length; i++)
    {
        if (Infos[i] == None)
            continue;
        Infos[i].AddQueue.Length = 0;
        Infos[i].RemoveQueue.Length = 0;
        if (Infos[i].LastViewerKey != -1)
            Infos[i].ClientClearAll();
    }
}

// A scrim admin stops (or lets) players draw. Drawings already made stay.
function SetLocked(PlayerController PC, bool bLock)
{
    local int i;

    if (!IsAdmin(PC))
    {
        PrivateMessage(PC, "Only scrim admins can turn map drawing on or off.");
        return;
    }

    bDrawingLocked = bLock;
    for (i = 0; i < Infos.Length; i++)
    {
        if (Infos[i] != None)
            Infos[i].bDrawingLocked = bLock;
    }

    if (bLock)
        WorldInfo.Game.Broadcast(self, "[Map] "$PC.PlayerReplicationInfo.PlayerName$" turned map drawing off for players.");
    else
        WorldInfo.Game.Broadcast(self, "[Map] "$PC.PlayerReplicationInfo.PlayerName$" turned map drawing back on.");
}

// A new round: the drawings go (unless the server keeps them), but markers and movement restrictions stay until someone erases them
function Reset()
{
    local int i;

    super.Reset();

    if (Mut != None && Mut.bKeepMapDrawingsBetweenRounds)
        return;
    for (i = Items.Length - 1; i >= 0; i--)
    {
        if (!class'CMMapInfo'.static.StaysUntilErased(Items[i].Kind))
            RemoveItemAt(i);
    }
}

// ====================================================
// Commands
// ====================================================

// mapundo, mapclear, mapdrawing, tracers, objboundaries and makeboundary; true when Args was one of them
function bool HandleCommand(PlayerController PC, array<string> Args)
{
    local string What;
    local int Count;
    local CMMapInfo Info;

    if (Args.Length == 0)
        return false;

    switch (Caps(Args[0]))
    {
        case "MAPUNDO":
            Undo(PC);
            return true;

        case "TRACERS":
            What = Args.Length > 1 ? Caps(Args[1]) : "";
            Info = FindInfo(PC);
            if (Info == None)
                return true;
            if (What == "ON")
                Info.SetTracers(true);
            else if (What == "OFF")
                Info.SetTracers(false);
            else
                What = "";
            if (!TracersEnabled())
                PrivateMessage(PC, "Spectator tracers are turned off on this server.");
            else if (What == "")
                PrivateMessage(PC, "Your tracers are "$(Info.bTracersOn ? "on" : "off")$". Use: mutate tracers on | off");
            else
                PrivateMessage(PC, "Tracers "$(Info.bTracersOn ? "on" : "off")$".");
            return true;

        // Objective areas as boundaries while the match is live (admins): off, on / everyone, north, south, holders
        case "OBJBOUNDARIES":
            What = class'CmdOptions'.static.GetOrPositional(Args, "holds", "h");
            if (What == "")
            {
                PrivateMessage(PC, "Objective boundaries are "$(ObjHolds == OBJ_HOLDS_OFF ? "off" : "on, holding "$ObjHoldsWord(ObjHolds))
                    $". Admins: mutate objboundaries off | everyone | north | south | holders");
                return true;
            }
            if (!IsAdmin(PC))
            {
                PrivateMessage(PC, "Only logged in admins can change objective boundaries.");
                return true;
            }
            Count = ParseObjHolds(What);
            if (Count == 254)
            {
                PrivateMessage(PC, "Use: mutate objboundaries off | everyone | north | south | holders");
                return true;
            }
            SetObjectiveBoundaries(PC, byte(Count));
            return true;

        case "MAKEBOUNDARY":
            MakeBoundaryCommand(PC, Args);
            return true;

        case "MAPDRAWING":
            What = Args.Length > 1 ? Caps(Args[1]) : "";
            if (What == "ON")
                SetLocked(PC, false);
            else if (What == "OFF")
                SetLocked(PC, true);
            else
                PrivateMessage(PC, "Map drawing for players is "$(bDrawingLocked ? "off" : "on")$". Scrim admins: mutate mapdrawing on | off");
            return true;

        case "MAPCLEAR":
            What = Args.Length > 1 ? Caps(Args[1]) : "ALL";
            switch (What)
            {
                case "MINE":       Count = Clear(PC, 0, 0); break;
                case "SQUAD":      Count = Clear(PC, 1, class'CMMapInfo'.const.CH_SQUAD); break;
                case "TEAM":       Count = Clear(PC, 1, class'CMMapInfo'.const.CH_TEAM); break;
                case "NORTH":      Count = Clear(PC, 1, class'CMMapInfo'.const.CH_NORTH); break;
                case "SOUTH":      Count = Clear(PC, 1, class'CMMapInfo'.const.CH_SOUTH); break;
                case "SPECTATORS": Count = Clear(PC, 1, class'CMMapInfo'.const.CH_SPECTATORS); break;
                case "EVERYONE":   Count = Clear(PC, 1, class'CMMapInfo'.const.CH_EVERYONE); break;
                case "ALL":        Count = Clear(PC, 2, 0); break;
                default:
                    PrivateMessage(PC, "Use: mutate mapclear mine | squad | team | north | south | spectators | everyone | all");
                    return true;
            }
            PrivateMessage(PC, "Cleared "$Count$" drawing(s).");
            return true;
    }
    return false;
}

// ====================================================
// Sending drawings
// ====================================================

// Everything about a player that changes which drawings they see
function int ViewerKey(PlayerController PC)
{
    local ROPlayerReplicationInfo ROPRI;

    ROPRI = ROPlayerReplicationInfo(PC.PlayerReplicationInfo);
    if (ROPRI == None)
        return -2;
    if (ROPRI.bOnlySpectator)
        return 1;
    return 2 + class'CMMapInfo'.static.PlayingTeam(ROPRI) * 4 + ROPRI.SquadIndex * 2048
        + (class'CMMapInfo'.static.IsCommander(ROPRI) ? 2 : 0);
}

function SendUpdates()
{
    local int i;

    for (i = Infos.Length - 1; i >= 0; i--)
    {
        if (Infos[i] == None || Infos[i].bDeleteMe)
            Infos.Remove(i, 1);
        else
            SendTo(Infos[i]);
    }
}

function SendTo(CMMapInfo Info)
{
    local PlayerController PC;
    local int Key, i, Index, Sent, Chunk;
    local string IDs, Points;

    PC = PlayerController(Info.Owner);
    if (PC == None || PC.PlayerReplicationInfo == None)
        return;

    // A new view: start again from nothing
    Key = ViewerKey(PC);
    if (Key != Info.LastViewerKey)
    {
        Info.LastViewerKey = Key;
        Info.AddQueue.Length = 0;
        Info.RemoveQueue.Length = 0;
        Info.ClientClearAll();
        for (i = 0; i < Items.Length; i++)
        {
            if (CanInfoSee(Info, Items[i].Team, Items[i].Squad, Items[i].OwnerID))
                Info.AddQueue.AddItem(Items[i].ID);
        }
    }

    while (Info.RemoveQueue.Length > 0)
    {
        IDs = "";
        for (i = 0; i < Info.RemoveQueue.Length && i < REMOVE_IDS; i++)
            IDs $= Info.RemoveQueue[i]$" ";
        Info.RemoveQueue.Remove(0, i);
        Info.ClientRemoveItems(IDs);
    }

    Chunk = class'CMMapInfo'.const.CHUNK_POINTS * class'CMMapInfo'.const.POINT_CHARS;
    while (Info.AddQueue.Length > 0 && Sent < SEND_CHARS)
    {
        Index = FindItem(Info.AddQueue[0]);
        Info.AddQueue.Remove(0, 1);
        if (Index == INDEX_NONE)
            continue;

        Points = Items[Index].Points;
        Info.ClientAddItem(Items[Index].ID, Items[Index].Kind, Items[Index].Colour, Items[Index].Team, Items[Index].Squad,
            Items[Index].Icon, Items[Index].OwnerID, Items[Index].OwnerName, Items[Index].Text, Left(Points, Chunk),
            (Items[Index].OwnerID == PC.PlayerReplicationInfo.PlayerID) ? Items[Index].OwnerToken : 0);
        Sent += 60 + Len(Items[Index].Text) + Min(Len(Points), Chunk);

        for (i = Chunk; i < Len(Points); i += Chunk)
        {
            Info.ClientAddPoints(Items[Index].ID, Mid(Points, i, Chunk));
            Sent += 10 + Min(Len(Points) - i, Chunk);
        }
    }
}

defaultproperties
{
    RemoteRole=ROLE_None
    ObjHolds=255 // OBJ_HOLDS_OFF
}
