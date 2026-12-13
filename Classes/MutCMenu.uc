// Command Menu Mutator
// Created by T/4 Scovel for the 29th Infantry Division Realism Unit
// =================================================================
// Version 2.1
// =================================================================
// Code tech: T/4 Scovel
// =================================================================
class MutCMenu extends ROMutator
    dependson(ROMapInfo, CMBuilderCatalogue)
    config(MutCMenu_Server);

// Help longer than this goes to the player in pieces (ShowHelpToPlayer); one network call can only carry so much
const HELP_PART_CHARS = 400;
const BIRD_DOG_CLASS = "MutExtras.ACVehicle_O1BirdDog"; // the flyable plane (mutate spawnplane)

var array<DummyActor>           DummyActors;

var array<int>                  LoggedInAdminIDs; // the player IDs of everyone logged in as a scrim admin (by ID, not name, so a rename or a newcomer with the same name can't take it)
var int                         NumObjs;

var config bool                 bLoadExtras, bLoadGOM3, bLoadGOM4, bLoadWW, bLoadWW2, bNewTankPhys;
var config bool                 bDebugStandalone;   // In a standalone (single player) game, load every mod's content, for testing
var bool                        bForceModLoads;     // bDebugStandalone is on and this is a standalone game: every bLoad option counts as on (not saved to the ini)
var config array<string>        MutatorAdmins; // A list of all mutator admins and their passwords
var config array<string>        ExtrasToLoad, GOM3ToLoad, GOM4ToLoad, WWToLoad, WW2ToLoad; // Lists of all the objects to load
var CMTankExitFix                TankExitFix;        // puts players' bodies back after a WW2 tank, on other maps

struct WeaponMapping
{
    var string FriendlyName;
    var string ClassPath;
};

var config array<WeaponMapping> WeaponMappings;

// Fire support settings (see the Fire Support section)
struct FSProfile
{
    var string StrikeType;  // MORTAR, ARTILLERY, AIRBURST, ROCKET, WP or MIXED
    var int Salvos;         // Number of salvos
    var int Shells;         // Shells per salvo
    var int Spread;         // Radius in unreal units (50 = 1 meter) that shells scatter within; commands and messages use meters
    var int Interval;       // Seconds between salvos
    var int Delay;          // Seconds between the call and the first salvo
};

struct FSActiveStrike
{
    var Controller Caller;
    var int Team;
    var float ExpireTime;
    var bool bNoOwner;      // The strike was started without the caller as its owner (a spectator's, or for the other team), so its damage has no instigator
};

var config array<FSProfile>     FSProfiles;
var config bool                 bFSPlayersCanCall;  // Non-admin players may use the fire support menu
var config bool                 bTankPromptForAll;  // Anyone gets the tank entry prompt, not only tank crew roles
var config bool                 bFSNoFriendlyFire;  // On: strikes never hurt the caller's own team. Off (the default): the server's friendly fire setting decides, as for any weapon
var config bool                 bFSSilent;          // Set true to not broadcast strike calls to everyone
var config bool                 bCTFSilent;         // Set true to not announce Capture the Flag flags being placed, picked up, dropped, reset or removed
var config int                  FSPlayerCooldown;   // Per-team seconds between player-called strikes, 0 = none (admins ignore it)
var config int                  FSBomberCount;      // Aircraft per Canberra bombing run (1-2), 0 uses 2
var config int                  FSGunshipDuration;  // Seconds the gunship orbits, 0 uses the map's value

// The overhead map (CMMapManager): spectator overlay, teammates past 32 per team, objective borders and map drawing.
// The off switches are negative so the features are on by default: a missing ini entry loads as false.
var config bool                 bDisableEnhancedSpectator;     // Turn off the spectator overlay (every player on the map, coloured names, head triangles)
var config bool                 bDisableSpectatorTracers;      // Turn off the bullet and shell paths spectators see
var config bool                 bDisableMapDrawing;            // Turn off drawing on the overhead map
var config bool                 bKeepMapDrawingsBetweenRounds; // Keep drawings when a new round starts (they are cleared by default)
var config int                  MaxMapDrawingsPerPlayer;       // Drawings one player can have at once before their oldest goes; 0 or missing means 60
var config int                  CTFMaxFlagsPerPlayer;          // Flags one player (not an admin) can have placed at once; 0 or missing means 4
var config int                  CTFPlaceCooldown;              // Seconds a player (not an admin) waits between placing flags; 0 or missing means 5
var float                       LiveSince;                     // When the match went live (LiveFor), -1 while it isn't
var CMMapManager                MapManager;
var config array<BuilderPiece>  BuilderCatalogue;   // The Builder's pieces (Static Meshes menu); empty or missing: the built-in list (CMBuilderCatalogue)
var array<StaticMesh>           BuilderMeshes;      // the catalogue's meshes, loaded when the map starts so placing one doesn't stall the server

// The Builder's match rules (the Builder tab of the settings page). Missing from the ini, each is as the Builder always
// was: everyone builds, anything, anywhere, without limits.
var config int                  BuilderMode;        // who builds: BUILDER_EVERYONE (0), BUILDER_BUILD_PHASE, BUILDER_ADMINS or BUILDER_OFF
var config bool                 bBuilderPiecesOnly; // players place only the catalogue's pieces, with the catalogue's health (no vehicles, pickups, turrets or other meshes)
var config bool                 bBuilderBudgets;    // each team's standing pieces may cost up to BuilderTeamPoints
var config int                  BuilderTeamPoints;  // 0 or missing: DEFAULT_TEAM_POINTS
var config bool                 bBuilderZones;      // players build only inside a build zone drawn for their team (the Restrict tool)
const BUILDER_EVERYONE = 0;
const BUILDER_BUILD_PHASE = 1;  // players only during the Realism Match briefing, until LIVE (admins any time)
const BUILDER_ADMINS = 2;
const BUILDER_OFF = 3;          // nobody, admins included
const DEFAULT_TEAM_POINTS = 100;
const UNLISTED_PIECE_COST = 5;  // with team budgets on, a mesh that isn't in the catalogue costs this

// Builder layouts (savelayout, loadlayout): the pieces on a map, saved by name (CMBuilderLayout)
var config bool                 bRebuildLayoutEachRound; // the layout loaded last on this map is built again at every round start (off: pieces stay as they are)
var string                      ActiveLayout;       // the layout loaded on this map, "" for none

// An aircraft strike waiting out its first strike delay
struct FSPendingStrike
{
    var PlayerController Caller;
    var string StrikeType;
    var vector Target;
    var vector2D StrikeDir;
    var bool bForceBearing;
    var float Bearing;
    var bool bIgnoreNoArty;
    var float FireTime;
    var int Team;           // The team the strike is for (a spectator has none of their own)
};

// A barrage or aircraft this mod started, so it can be cancelled later
struct FSTrackedStrike
{
    var Actor Strike;
    var int Team;
};

var array<FSTrackedStrike>      FSTrackedStrikes;

// A strike shown on the overhead map the way the game shows the commander's: the target, the salvos left and the aircraft
struct FSMapStrike
{
    var Actor Strike;
    var int Team;
    var bool bBothTeams;    // A spectator called it, so both teams see it
    var vector Target;
    var vector2D Dir;
};

var array<FSMapStrike>          FSMapStrikes;
var vector                      FSMapShown[2];  // The location this mod last put on each team's map
var array<FSActiveStrike>       FSActiveStrikes;
var array<FSPendingStrike>      FSPendingStrikes;
var string                      CurrentMutateString; // The command being processed, so argument errors can put it back in the console for editing
// Where a player is looking, as their own game saw it (see AskClientForLook); set only while their command runs again
var PlayerController            LookCaller;
var vector                      LookFromClient, LookNormalFromClient;
var bool                        bLookFromClientHit;
var float                       FSNextCallTime[2];
var bool                        bObjectivesHidden;   // custom objectives are switched off for the game's spawn search (see HideObjectivesFromSpawnSearch)
var array<string>                AuditReported;       // what the package audit has already reported (once each)
var bool                        bToldAmbushOff;      // the North team was told ambush respawn is off while a custom objective is open

// =================================================================
// Initialization
// =================================================================
function PreBeginPlay()
{
    local Mutator mut;
    super.PreBeginPlay();

    ApplyMapModLoads();
    InitFireSupportConfig();

    // Not written into bLoadExtras and the rest, so the saved settings stay as they were
    bForceModLoads = ShouldForceModLoads();
    if (bForceModLoads)
        `log("[MutCMenu] bDebugStandalone: standalone game, every mod's content is loaded");

    // Clean up duplicate MutCMenu instances
    for (mut = ROGameInfo(WorldInfo.Game).BaseMutator; mut != none; mut = mut.NextMutator)
    {
        if (mut == ROGameInfo(WorldInfo.Game).BaseMutator && InStr(string(mut.name), "MutCMenu",,true) != -1 && mut != self)
        {
            ROGameInfo(WorldInfo.Game).BaseMutator = mut.NextMutator;
            mut.Destroy();
        }
        else if (InStr(string(mut.NextMutator.name), "MutCMenu",,true) != -1 && mut.NextMutator != self) 
        {
            mut.NextMutator = mut.NextMutator.NextMutator;
            mut.NextMutator.Destroy();
        }
    }

    if (ROGameInfo(WorldInfo.Game).GameReplicationInfoClass == class'ROGameReplicationInfo')
    {
        ROGameInfo(WorldInfo.Game).GameReplicationInfoClass = class'CMGameReplicationInfo';
    }

    MapManager = Spawn(class'CMMapManager', self);
    MapManager.Mut = self;
    TankExitFix = Spawn(class'CMTankExitFix', self);
}

// bDebugStandalone only counts in a standalone (single player) game, never on a server
function bool ShouldForceModLoads()
{
    return bDebugStandalone && WorldInfo.NetMode == NM_Standalone;
}

// A WW2 or Winter War map has that mod's content loaded anyway, so its vehicles and weapons can be used. Read from the
// map name's prefix (WW2: RRTE, RRSU, RRSK, DRTE, DRSU; Winter War: WWTE, WWSU), the way the game picks the game mode.
function ApplyMapModLoads()
{
    local string Prefix;

    Prefix = Caps(Left(WorldInfo.GetMapName(true), 4));

    if (Prefix == "WWTE" || Prefix == "WWSU")
        bLoadWW = true;

    if (Prefix == "RRTE" || Prefix == "RRSU" || Prefix == "RRSK" || Prefix == "DRTE" || Prefix == "DRSU")
        bLoadWW2 = true;
}

auto state StartUp
{
    Begin:
    SetTimer(1, false, 'LoadObjects');
}

// =================================================================
// Login/Logout Handling
// =================================================================
simulated function NotifyLogin(Controller NewPlayer)
{
    local DummyActor DA;
    
    //Spawn a dummyactor to do client side functions without replacing the playercontroller
    DA = spawn(class'DummyActor', NewPlayer); 
    DummyActors.AddItem(DA);

    DA.MyMut = self;
    DA.bNewTankPhys = bNewTankPhys;
    DA.bLoadExtras = bLoadExtras || bForceModLoads;
    DA.bLoadGOM3 = bLoadGOM3 || bForceModLoads;
    DA.bLoadGOM4 = bLoadGOM4 || bForceModLoads;
    DA.bLoadWW = bLoadWW || bForceModLoads;
    DA.bLoadWW2 = bLoadWW2 || bForceModLoads;
    DA.bFSPlayersCanCall = bFSPlayersCanCall;
    DA.bTankPromptForAll = bTankPromptForAll;

    DA.CMenuSetup();
    SendBuilderCatalogue(DA);
    UpdateBuilderInfo();

    if (MapManager != None && PlayerController(NewPlayer) != None)
        MapManager.AddPlayer(PlayerController(NewPlayer));

    super.NotifyLogin(NewPlayer);
}

// Settings each player's game needs, sent again after they are changed on the settings page
function SendClientSettings()
{
    local DummyActor DA;

    foreach DummyActors(DA)
    {
        if (DA == None || DA.bDeleteMe)
            continue;
        DA.bFSPlayersCanCall = bFSPlayersCanCall;
        DA.bTankPromptForAll = bTankPromptForAll;
    }
    UpdateBuilderInfo();
}

simulated function NotifyLogout(Controller Exiting)
{
    local DummyActor DA;

    //Destroy the players dummyactor when they leave the server
    foreach DummyActors(DA)
    {
        if (DA.Owner == Exiting)
        {
            DA.Destroy();
            break;
        }
    }

    if (MapManager != None)
        MapManager.RemovePlayer(Exiting);

    // A scrim admin who leaves is logged out
    if (Exiting != None && Exiting.PlayerReplicationInfo != None)
        LoggedInAdminIDs.RemoveItem(Exiting.PlayerReplicationInfo.PlayerID);

    super.NotifyLogout(Exiting);
}

// =================================================================
// Player Start Override
// =================================================================
// While a team has a custom spawn (the Builder's CMASpawn), its players spawn there: at the one they picked on the deploy
// map, or else the first one placed
function NavigationPoint FindPlayerStart(Controller Player, optional byte InTeam, optional string incomingName)
{
    local CMASpawn SMS, Chosen, First;
    local NavigationPoint SpawnPoint;
    local ROGameInfo ROGI;
    local vector SpawnLoc;
    local int Tries;

    ROGI = ROGameInfo(WorldInfo.Game);
    if (ROGI == None || Player == None)
        return super.FindPlayerStart(Player, InTeam, incomingName);

    // The game looks for a spot near the squad leader after this, and that search crashes on a custom objective
    HideObjectivesFromSpawnSearch();

    Chosen = PickedCustomSpawn(Player);
    foreach AllActors(class'CMASpawn', SMS)
    {
        if (SMS.TeamIndex == Player.GetTeamNum() && !SMS.bDeleteMe)
        {
            First = SMS;
            break;
        }
    }
    if (Chosen == None)
        Chosen = First;

    // The game's search picks random spots around the spawn (five tries a call) and can find none; then the spot it gives
    // back is the map's origin, often under the map. So it is asked a few times, and with no room around the spawn the
    // player uses the team's normal spawns.
    if (Chosen != None && Chosen.PSP != None)
    {
        for (Tries = 0; Tries < 4; Tries++)
        {
            if (ROGI.FindSpawnablePointForTunnel(Chosen.PSP, SpawnLoc))
            {
                SpawnPoint = Spawn(class'ROSpawnNavigationPoint',,, SpawnLoc);
                if (SpawnPoint != None)
                {
                    Chosen.MySpawns.AddItem(SpawnPoint);
                    return SpawnPoint;
                }
            }
        }
    }
    return super.FindPlayerStart(Player, InTeam, incomingName);
}

// The game's search for a spawn spot near a squad leader checks every open objective's area in native code, and crashes the
// server on a custom objective, which has none. Called as the game starts looking for a player's spawn spot: the custom
// objectives are switched off until the player's pawn appears (CheckReplacement), or the next tick at the latest. The
// game's own capture timer can't run in between, so nothing sees them closed.
function HideObjectivesFromSpawnSearch()
{
    local CMAObjective O;

    foreach DynamicActors(class'CMAObjective', O)
    {
        if (!O.bDeleteMe && O.bActive)
        {
            O.HideFromSpawnSearch();
            bObjectivesHidden = true;
        }
    }
    if (bObjectivesHidden)
        SetTimer(0.01, false, 'ShowObjectivesAgain');
}

function ShowObjectivesAgain()
{
    local CMAObjective O;

    if (!bObjectivesHidden)
        return;
    bObjectivesHidden = false;
    ClearTimer('ShowObjectivesAgain');
    foreach DynamicActors(class'CMAObjective', O)
        O.ShowAfterSpawnSearch();
}

// The player's pawn is made right after the spawn search: the custom objectives are open again before it does anything
function bool CheckReplacement(Actor Other)
{
    if (bObjectivesHidden && ROPawn(Other) != None)
        ShowObjectivesAgain();
    return super.CheckReplacement(Other);
}

function bool AnyCustomObjectiveOpen()
{
    local CMAObjective O;

    foreach DynamicActors(class'CMAObjective', O)
    {
        if (!O.bDeleteMe && O.IsOpen())
            return true;
    }
    return false;
}

// The North commander's ambush respawn makes the game search for a spot near the commander before any mutator is asked,
// the same search that crashes on a custom objective. So while a custom objective is open, ambush respawn is switched
// off again the moment it is called, and the North team is told why.
event Tick(float DeltaTime)
{
    local ROGameInfo ROGI;
    local PlayerController PC;

    super.Tick(DeltaTime);

    ROGI = ROGameInfo(WorldInfo.Game);
    if (ROGI == None || !ROGI.bEnableAmbushRespawn)
    {
        bToldAmbushOff = false;
        return;
    }
    if (!AnyCustomObjectiveOpen())
        return;

    ROGI.ClearAmbushRespawn();
    if (bToldAmbushOff)
        return;
    bToldAmbushOff = true;
    foreach WorldInfo.AllControllers(class'PlayerController', PC)
    {
        if (PC.GetTeamNum() == `AXIS_TEAM_INDEX)
            PrivateMessage(PC, "[CMenu] Ambush respawn is not available while a custom objective from the Builder is open.");
    }
}

// The custom spawn the player picked on the deploy map, if what they picked is one
function CMASpawn PickedCustomSpawn(Controller Player)
{
    local ROPlayerReplicationInfo ROPRI;
    local ROTeamInfo ROTI;
    local CMSpawnLocation Entry;
    local int Pick;

    ROPRI = ROPlayerReplicationInfo(Player.PlayerReplicationInfo);
    if (ROPRI == None)
        return None;
    ROTI = ROTeamInfo(ROPRI.Team);
    Pick = ROPRI.SpawnSelection;
    if (Pick >= 128)
        Pick -= 128;
    if (ROTI == None || Pick < 0 || Pick >= `MAX_ACTIVE_SPAWNS)
        return None;

    Entry = CMSpawnLocation(ROTI.AvailableSpawnLocations[Pick]);
    if (Entry == None || Entry.ForSpawn == None || Entry.ForSpawn.bDeleteMe || Entry.ForSpawn.TeamIndex != Player.GetTeamNum())
        return None;
    return Entry.ForSpawn;
}

// =================================================================
// Console Commands
// =================================================================
simulated function Mutate(string mutateString, PlayerController sender)
{
    local DummyActor DA, DASender, DAFound;
    local CMASpawn SMS;
    local Controller Target;

    local array<string> params;
    local string        command;
    local string        secondaryparam, tertiaryparam;
    local int           i;

    // `log("mutateString = "$mutateString);
    CurrentMutateString = mutateString;

    // Once, not again when a --look command runs a second time with the player's view
    if (LookCaller == None)
        WarnUnknownOptions(sender, SplitString(mutateString, " ", true));

    // Map drawing commands (mapundo, mapclear, mapdrawing) are for everyone; the map manager checks who may do what
    if (MapManager != None && MapManager.HandleCommand(sender, SplitString(mutateString, " ", true)))
    {
        if (LookCaller == None)
            super.Mutate(mutateString, sender);
        return;
    }

    // Parse the mutate string into command and parameters
    params = SplitString(mutateString, " ", true);
    // An empty command (a bare "mutate") has no first word: reading it crashed the server
    if (params.Length == 0)
    {
        if (LookCaller == None)
            super.Mutate(mutateString, sender);
        return;
    }
    command = Caps(params[0]);

    if (class'CmdOptions'.static.AnyOptions(params))
    {
        // "--option value" / "-o value" syntax
        ResolveOptionArgs(sender, command, params, secondaryparam, tertiaryparam);
    }
    else
    {
        // Legacy syntax: "command value" and "command value to value"
        params = SplitString(mutateString, " to ", false);
        tertiaryparam = params[1];
        params = SplitString(params[0], " ", true);

        // Reconstruct secondary parameter from remaining parts
        for(i = 1; i < params.Length; i++)
        {
            if(i == 1)
            {
                secondaryparam = params[i];
            }
            else
            {
                secondaryparam = secondaryparam$" "$params[i];
            }
        }
    }

    // Find the DummyActor for the sender and the target player (if any)
    foreach DummyActors(DA)
    {
        if (DA.Owner == sender)
        {
            DASender = DA;
        }
        if (DA.Owner == FindPlayer(secondaryparam))
        {
            DAFound = DA;
        }
    }
    
    switch (command) // Commands that do not need admin
    {
        case "GIVEWEAPON":
            GiveWeapon(sender, secondaryparam, false, 100);
            break;

        case "GIVEWEAPONALL":
            GiveWeapon(sender, secondaryparam, true, 100);
            break;

        case "GIVEWEAPONNORTH":
            GiveWeapon(sender, secondaryparam, false, `AXIS_TEAM_INDEX);
            break;

        case "GIVEWEAPONSOUTH":
            GiveWeapon(sender, secondaryparam, false, `ALLIES_TEAM_INDEX);
            break;

        case "CLEARWEAPONS":
            ClearWeapons(sender, false, 100);
            break;
    
        case "CLEARWEAPONSALL":
            ClearWeapons(sender, true);
            WorldInfo.Game.Broadcast(self, "[CMenu] "$sender.PlayerReplicationInfo.PlayerName$" cleared all weapons");
            break;
    
        case "CLEARWEAPONSNORTH":
            ClearWeapons(sender, false, `AXIS_TEAM_INDEX);
            Worldinfo.game.broadcast(self, "[CMenu] "$sender.PlayerReplicationInfo.PlayerName$" cleared north weapons");
            break;
    
        case "CLEARWEAPONSSOUTH":
            ClearWeapons(sender, false, `ALLIES_TEAM_INDEX);
            WorldInfo.Game.Broadcast(self, "[CMenu] "$sender.PlayerReplicationInfo.PlayerName$" cleared south weapons");
            break;

        case "SETCMENUTEXTCOLOR":
            DASender.SetCMenuColor(secondaryparam, "Text");
            break;

        case "SETCMENUBGCOLOR":
            DASender.SetCMenuColor(secondaryparam, "Background");
            break;

        case "SETCMENUBORDERCOLOR":
            DASender.SetCMenuColor(secondaryparam, "Border");
            break;

        case "SETCMENUCOLOR":
            SetCMenuColors(sender, DASender, params);
            break;

        case "CMENU":
            // The setting can be changed from the mutator settings page while the player is connected
            if (DASender != None)
                DASender.bFSPlayersCanCall = bFSPlayersCanCall;

            if (secondaryparam != "")
            {
                ToggleCMenuVisiblity(sender, secondaryparam, tertiaryparam);
            }
            else
            {
                ToggleCMenuVisiblity(sender, "CMENUMAIN");
            }
            break;

        case "SWITCHTEAM":
            ROPlayerController(Sender).SwapTeam(1);
            break;

        case "SCRIMADMINLOGIN":
            LogInAdmin(sender, secondaryparam);
            break;
            
        case "SCRIMADMINLOGOUT":
            LogOutAdmin(sender);
            break;

        case "FIRESUPPORT":
            FireSupportCommand(sender, secondaryparam, params);
            break;

        case "FIRESUPPORTHELP":
            FireSupportHelp(sender);
            break;

        case "CANCELFIRESUPPORT":
            CancelFireSupportCommand(sender, params);
            break;

        case "CLEAROBJS":
            ClearObjectivesCommand(sender);
            break;

        case "SPAWNOBJ":
            SpawnObjectiveCommand(sender, params);
            break;

        // Builder layouts: admins only (checked inside, so a player is told why)
        case "SAVELAYOUT":
        case "LOADLAYOUT":
        case "DELETELAYOUT":
        case "LAYOUTS":
            LayoutCommand(sender, command, SplitString(CurrentMutateString, " ", true));
            break;

        case "DELETEOBJ":
            DeleteObjectiveCommand(sender, params);
            break;

        case "CLEARCORNERS":
            if (FindDummyActor(sender) != None)
                FindDummyActor(sender).ServerClearCorners();
            break;

        case "DELNORTHSPAWNS":
            foreach AllActors(class'CMASpawn', SMS)
            {
                if (SMS.TeamIndex == 0)
                {
                    SMS.Destroy();
                }
            }
            break;

        case "DELSOUTHSPAWNS":
            foreach AllActors(class'CMASpawn', SMS)
            {
                if (SMS.TeamIndex == 1)
                {
                    SMS.Destroy();
                }
            }
            break;

        // Anyone can place a flag; resetting and removing them check for admins themselves, so a refused player is told why
        case "SPAWNFLAG":
            SpawnFlagCommand(sender, params);
            break;

        case "DROPFLAG":
            DropFlagCommand(sender);
            break;

        // The Builder's rules decide who may place it (checked inside)
        case "SPAWNPLANE":
            SpawnPlaneCommand(sender, params);
            break;

        case "RESETFLAGS":
        case "REMOVEFLAGS":
            FlagAdminCommand(sender, command);
            break;

        case "GIVEFLAG":
            GiveFlagCommand(sender, params);
            break;
    }
    if (IsAuthorized(sender))
    {
        switch (command)
        {
            case "AUDITPACKAGES":
                AuditCommand(sender);
                break;

            case "CMENUPCMANAGER":
                ToggleCMenuVisiblity(sender, "CMENUPCMANAGER", secondaryparam);
                break;

            // Kill, teleport and drop at grid work on bots too (the map's middle-click menu offers them on any player)
            case "KILLPLAYER":
                Target = FindAnyPlayer(secondaryparam);
                if (Target != None && Target.Pawn != None)
                    Target.Pawn.Suicide();
                else
                    PrivateMessage(sender, "[CMenu] No living player called "$secondaryparam$".");
                break;

            case "TELEPORTTOME":
                Target = FindAnyPlayer(secondaryparam);
                if (sender.Pawn == None)
                    PrivateMessage(sender, "[CMenu] You need to be in the game to bring someone to you.");
                else if (Target != None && Target.Pawn != None)
                    Target.Pawn.SetLocation(sender.Pawn.Location);
                else
                    PrivateMessage(sender, "[CMenu] No living player called "$secondaryparam$".");
                break;

            case "FORCESWITCHTEAM":
                if (FindPlayer(secondaryparam) != None)
                    FindPlayer(secondaryparam).SwapTeam(1);
                else
                    NotForBots(sender, secondaryparam, "Switch Team");
                break;

            case "TEMPADMINLOGIN":
                DAFound.ClientCMConsoleCommand("mutate scrimadminlogin "$MutRealismMatch(WorldInfo.Game.BaseMutator).MutatorAdmins[0]);
                WorldInfo.Game.Broadcast(self, "[CMenu] "$sender.PlayerReplicationInfo.PlayerName$" gave temporary admin powers to "$secondaryparam);
                break;

            case "TEMPADMINLOGOUT":
                DAFound.ClientCMConsoleCommand("mutate scrimadminlogout");
                WorldInfo.Game.Broadcast(self, "[CMenu] "$sender.PlayerReplicationInfo.PlayerName$" revoked temporary admin powers from "$secondaryparam);
                break;

            // These are run by the player's own game; a bot has none, so only drop at grid is done for it here
            case "FORCERESPAWN":
                if (DAFound != None)
                    DAFound.ClientCMConsoleCommand("mutate respawn");
                else
                    NotForBots(sender, secondaryparam, "Respawn");
                break;

            case "FDAO": //ForceDropAtObj
                if (DAFound != None)
                    DAFound.ClientCMConsoleCommand("mutate dropatobj "$tertiaryparam);
                else
                    NotForBots(sender, secondaryparam, "Drop At Objective");
                break;

            case "FDAG": //ForceDropAtGrid
                if (DAFound != None)
                    DAFound.ClientCMConsoleCommand("mutate dropatgrid "$tertiaryparam);
                else
                    PlaceAtGrid(sender, FindAnyPlayer(secondaryparam), secondaryparam, tertiaryparam);
                break;

            case "FORCESAFETYON":
            case "FORCESAFETYOFF":
            case "FORCEUNITPATCH":
            case "FORCERANKPATCH":
                if (DAFound == None)
                    NotForBots(sender, secondaryparam, "That");
                else if (command == "FORCESAFETYON")
                    DAFound.ClientCMConsoleCommand("mutate safetyon");
                else if (command == "FORCESAFETYOFF")
                    DAFound.ClientCMConsoleCommand("mutate safetyoff");
                else if (command == "FORCEUNITPATCH")
                    DAFound.ClientCMConsoleCommand("mutate changeunit "$tertiaryparam);
                else
                    DAFound.ClientCMConsoleCommand("mutate changerank "$tertiaryparam);
                break;

        }
    }
    // A command run again with the player's own view (AskClientForLook) has already been passed on the first time
    if (LookCaller == None)
        super.Mutate(MutateString, sender);
}

// Commands that act where the player is looking ask the player's own game where that is, then run again with the
// answer. The server's idea of a player's view is wrong for a spectator watching someone (it is that player's
// position, and its line hits that player), so --look fire support landed on the watched player. True when the
// question was sent and the command should stop for now.
function bool AskClientForLook(PlayerController Caller)
{
    local DummyActor DA;

    if (LookCaller == Caller)
        return false; // this is the run with the answer
    DA = FindDummyActor(Caller);
    if (DA == None)
        return false;
    DA.RequestLookTarget(CurrentMutateString);
    return true;
}

// The answer from the player's game: their command runs again with it
function RunWithClientLook(PlayerController Caller, string Command, bool bHit, vector Target, vector Normal)
{
    LookCaller = Caller;
    LookFromClient = Target;
    LookNormalFromClient = Normal;
    bLookFromClientHit = bHit;
    Mutate(Command, Caller);
    LookCaller = None;
}

// =================================================================
// Custom objectives (CMAObjective), built from the corners marked with the Builder
// =================================================================
// mutate spawnobj [--name <text>] [--time <seconds>] [--owner north|south|neutral] (-n, -t, -o): builds an objective from
// the corners the sender marked with Mark Corner (admins). It stands at the height of the corner poles.
function SpawnObjectiveCommand(PlayerController Sender, array<string> Tokens)
{
    local DummyActor DA;
    local array<Vector2D> NoCorners;
    local string TimeText, OwnerText;
    local int CapTime, OwnerTeam, i, Poles;
    local vector Where, ViewLoc;
    local rotator ViewRot;

    DA = FindDummyActor(Sender);
    if (DA == None)
        return;

    TimeText = class'CmdOptions'.static.Get(Tokens, "time", "t");
    if (TimeText != "")
    {
        CapTime = int(TimeText);
        if (CapTime <= 0)
        {
            PrivateMessage(Sender, "[CMenu] --time is the seconds it takes to capture, above 0 (up to "$class'CMAObjective'.const.MAX_CAPTURE_TIME$")");
            return;
        }
    }

    OwnerTeam = -1;
    OwnerText = class'CmdOptions'.static.Get(Tokens, "owner", "o");
    if (OwnerText != "" && !(OwnerText ~= "neutral") && !(OwnerText ~= "none") && !(OwnerText ~= "nobody"))
    {
        OwnerTeam = class'CmdOptions'.static.ParseTeam(OwnerText);
        if (OwnerTeam != `AXIS_TEAM_INDEX && OwnerTeam != `ALLIES_TEAM_INDEX)
        {
            PrivateMessage(Sender, "[CMenu] --owner must be north, south or neutral");
            return;
        }
    }

    // The height of the corner poles, or else where the builder is
    for (i = 0; i < DA.CornerMarkers.Length; i++)
    {
        if (DA.CornerMarkers[i] != None && !DA.CornerMarkers[i].bDeleteMe)
        {
            Where += DA.CornerMarkers[i].Location;
            Poles++;
        }
    }
    if (Poles > 0)
        Where /= Poles;
    else if (Sender.Pawn != None)
        Where = Sender.Pawn.Location;
    else
    {
        Sender.GetPlayerViewPoint(ViewLoc, ViewRot);
        Where = ViewLoc;
    }

    NoCorners.Length = 0;
    DA.ServerSpawnObjective(Where, NoCorners, class'CmdOptions'.static.GetOrPositional(Tokens, "name", "n"), CapTime, OwnerTeam);
}

// mutate deleteobj --obj <letter or name> (-o, or just the letter): removes one custom objective (admins). Only objectives
// placed with CMenu; the map's own objectives can't be removed.
function DeleteObjectiveCommand(PlayerController Sender, array<string> Tokens)
{
    local CMAObjective O, Best;
    local ROObjective MapObj;
    local ROGameReplicationInfo GRI;
    local string Which, What;
    local int i;

    if (!IsAuthorized(Sender))
    {
        PrivateMessage(Sender, "[CMenu] Only admins can remove objectives");
        return;
    }

    Which = class'CmdOptions'.static.GetOrPositional(Tokens, "obj", "o");
    if (Which == "")
    {
        PrivateMessage(Sender, "[CMenu] Name the objective to remove by its letter or name, for example: mutate deleteobj --obj B. Custom objectives: "$CustomObjectiveList());
        return;
    }
    foreach DynamicActors(class'CMAObjective', O)
    {
        if (O.bObjectiveReady && !O.bDeleteMe && (O.ObjShortName ~= Which || O.DisplayName ~= Which))
        {
            Best = O;
            break;
        }
    }
    if (Best == None)
    {
        // The map's own objectives: lettered by their place in the game's list, as custom ones are
        GRI = ROGameReplicationInfo(WorldInfo.GRI);
        for (i = 0; GRI != None && i < GRI.Objectives.Length; i++)
        {
            MapObj = GRI.Objectives[i];
            if (MapObj != None && CMAObjective(MapObj) == None && (Chr(65 + i) ~= Which || MapObj.ObjName ~= Which))
            {
                PrivateMessage(Sender, "[CMenu] Objective "$Chr(65 + i)$" is one of the map's own objectives and can't be removed. Custom objectives: "$CustomObjectiveList());
                return;
            }
        }
        PrivateMessage(Sender, "[CMenu] There is no custom objective '"$Which$"'. Custom objectives: "$CustomObjectiveList());
        return;
    }

    What = Best.ObjShortName$" (\""$Best.DisplayName$"\")";
    Best.Destroy();
    PrivateMessage(Sender, "[CMenu] Removed custom objective "$What);
}

// mutate clearobjs: removes every custom objective (admins)
function ClearObjectivesCommand(PlayerController Sender)
{
    local CMAObjective O;
    local int Count;

    if (!IsAuthorized(Sender))
    {
        PrivateMessage(Sender, "[CMenu] Only admins can remove objectives");
        return;
    }

    foreach DynamicActors(class'CMAObjective', O)
    {
        if (O.bDeleteMe)
            continue;
        O.Destroy();
        Count++;
    }
    PrivateMessage(Sender, "[CMenu] Removed "$Count$" custom objective"$(Count == 1 ? "" : "s"));
}

// "A (Village), B (Custom Objective B)", or "none"
function string CustomObjectiveList()
{
    local CMAObjective O;
    local string List;

    foreach DynamicActors(class'CMAObjective', O)
    {
        if (!O.bObjectiveReady || O.bDeleteMe)
            continue;
        if (List != "")
            List $= ", ";
        List $= O.ObjShortName$" ("$O.DisplayName$")";
    }
    return (List != "") ? List : "none";
}

// Who holds an objective, in words: "North", "South" or "nobody"
function string ObjectiveOwnerWord(ROObjective O)
{
    if (O.ObjState == OBJ_Axis)
        return "North";
    if (O.ObjState == OBJ_Allies)
        return "South";
    return "nobody";
}

// =================================================================
// Capture the Flag flags (CMAFlag)
// =================================================================
// mutate spawnflag [--team <team>] [--flag <faction>] [--beam] [--announce] [--map <teams>] [--timer <seconds>] [--carried]
// [--give <seconds>] [--giveto <team>] [--place] (-t, -f, -b, -a, -m, -d, -c, -g, -o, -p): a flag where the sender is looking. Anyone can place one. It shows the flag of the sender's
// team, the team named with --team (north/south, axis/allies, finnish/soviet, 0/1 or neutral, so any team's flag can be
// placed), or exactly the faction named with --flag. A spectator has no team, so they name one. The rest are the flag's own
// options, all off unless given: --beam a beam above it, --announce pickups and drops told to the server, --map which
// team's players see it on their map (north, south, both or none), --timer how long after the match goes live they first
// see it there, --carried that they see it there while it is carried too, --give that it is hidden until the match has been
// live that long and then given to a random player (--giveto: of one team, or anyone), --place that its carrier gets a
// CTF Flag item to plant it with. (--nobeam is still taken, from before beams were off by default.)
function SpawnFlagCommand(PlayerController Sender, array<string> Tokens)
{
    local vector ViewLoc, HitLoc, HitNorm, Loc;
    local rotator ViewRot;
    local string TeamText, FlagText, MapText, GiveToText;
    local int Team, Faction, MapTeams, GiveTeam;

    GiveTeam = class'CMAFlag'.const.GIVE_ANYONE;
    GiveToText = class'CmdOptions'.static.Get(Tokens, "giveto", "o");
    if (GiveToText != "" && !(GiveToText ~= "anyone") && !(GiveToText ~= "any") && !(GiveToText ~= "both"))
    {
        GiveTeam = ParseFlagTeam(GiveToText);
        if (GiveTeam != `AXIS_TEAM_INDEX && GiveTeam != `ALLIES_TEAM_INDEX)
        {
            PrivateMessage(Sender, "[CMenu] --giveto takes "$Locs(class'CMAFlag'.static.TeamWord(WorldInfo, `AXIS_TEAM_INDEX))$"|"
                $Locs(class'CMAFlag'.static.TeamWord(WorldInfo, `ALLIES_TEAM_INDEX))$"|anyone (who the flag can be given to)");
            return;
        }
    }

    MapTeams = 0;
    MapText = class'CmdOptions'.static.Get(Tokens, "map", "m");
    if (MapText != "")
    {
        MapTeams = ParseFlagMapTeams(MapText);
        if (MapTeams < 0)
        {
            PrivateMessage(Sender, "[CMenu] --map takes "$FlagMapChoices()$" (whose players see the flag on their map)");
            return;
        }
    }

    TeamText = class'CmdOptions'.static.GetOrPositional(Tokens, "team", "t");
    FlagText = class'CmdOptions'.static.Get(Tokens, "flag", "f");
    if (FlagText == "" && TeamText ~= "neutral")
        FlagText = "neutral";
    if (FlagText != "")
    {
        Faction = class'CMAFlag'.static.FindFaction(FlagText);
        if (Faction == -1)
        {
            PrivateMessage(Sender, "[CMenu] Unknown flag '"$FlagText$"'. Flags: "$class'CMAFlag'.static.FactionNames());
            return;
        }
    }
    else
    {
        Team = Sender.GetTeamNum();
        if (TeamText != "")
            Team = ParseFlagTeam(TeamText);

        if (Team != `AXIS_TEAM_INDEX && Team != `ALLIES_TEAM_INDEX)
        {
            if (TeamText == "")
                PrivateMessage(Sender, "[CMenu] You are not on a team: say whose flag it is with --team "$FlagTeamChoices()$", or pick one with --flag");
            else
                PrivateMessage(Sender, "[CMenu] Usage: mutate spawnflag [--team "$FlagTeamChoices()$"|neutral] [--flag <name>] [--beam] [--announce] [--map "$FlagMapChoices()$"] [--timer <seconds>] [--carried] [--give <seconds>] [--giveto <team>|anyone] [--place]");
            return;
        }
        Faction = class'CMAFlag'.static.FactionForTeam(WorldInfo, Team);
    }

    // Where they are looking (their own game says where, for spectators), otherwise just in front of them
    if (AskClientForLook(Sender))
        return;
    if (LookCaller == Sender)
    {
        // A little out from the surface, so a flag put against a wall isn't inside it
        if (bLookFromClientHit)
            Loc = LookFromClient + LookNormalFromClient * 20;
        else
        {
            PrivateMessage(Sender, "[CMenu] There is nothing in view to put the flag on. Look at the ground.");
            return;
        }
    }
    else
    {
        Sender.GetPlayerViewPoint(ViewLoc, ViewRot);
        if (Trace(HitLoc, HitNorm, ViewLoc + vector(ViewRot) * 5000, ViewLoc, false) != None)
            Loc = HitLoc + HitNorm * 20;
        else
            Loc = ViewLoc + vector(ViewRot) * 100;
    }

    PlaceFlag(Sender, Loc, Faction, class'CmdOptions'.static.Has(Tokens, "beam", "b") && !class'CmdOptions'.static.Has(Tokens, "nobeam", "n"),
        class'CmdOptions'.static.Has(Tokens, "announce", "a"), MapTeams, int(class'CmdOptions'.static.Get(Tokens, "timer", "d")),
        class'CmdOptions'.static.Has(Tokens, "carried", "c"), int(class'CmdOptions'.static.Get(Tokens, "give", "g")), GiveTeam,
        class'CmdOptions'.static.Has(Tokens, "place", "p"));
}

// mutate spawnplane [--fly]: MutExtras' O-1 Bird Dog. Placed on the ground where the caller looks, by the Builder's rules
// (the same as placing it from Builder > Vehicles). With --fly the caller is put in it as pilot, flying level at cruise
// speed 300 m above where they are, for maps with nowhere to take off.
function SpawnPlaneCommand(PlayerController Sender, array<string> Tokens)
{
    local DummyActor DA;
    local vector ViewLoc, HitLoc, HitNorm, Loc;
    local rotator ViewRot, Rot;
    local class<ROVehicle> PlaneClass;
    local ROVehicle BirdDog;
    local Pawn Pilot;

    PlaneClass = class<ROVehicle>(DynamicLoadObject(BIRD_DOG_CLASS, class'Class', true));
    if (PlaneClass == None)
    {
        PrivateMessage(Sender, "[CMenu] The Bird Dog needs MutExtras on the server.");
        return;
    }
    DA = FindDummyActor(Sender);
    if (DA == None)
        return;

    Sender.GetPlayerViewPoint(ViewLoc, ViewRot);
    Rot.Yaw = ViewRot.Yaw;
    if (!class'CmdOptions'.static.Has(Tokens, "fly", "f"))
    {
        if (Trace(HitLoc, HitNorm, ViewLoc + vector(ViewRot) * 5000, ViewLoc, false) == None)
        {
            PrivateMessage(Sender, "[CMenu] Look at the ground where the plane should go.");
            return;
        }
        DA.SpawnVehicle(BIRD_DOG_CLASS, HitLoc + vect(0, 0, 150), Rot);
        return;
    }

    Pilot = Sender.Pawn;
    if (Pilot == None || Pilot.Health <= 0 || Vehicle(Pilot) != None || Pilot.DrivenVehicle != None)
    {
        PrivateMessage(Sender, "[CMenu] --fly needs you alive and on foot: you are put in the plane as its pilot.");
        return;
    }
    Loc = Pilot.Location + vect(0, 0, 15000);
    if (!DA.CallerMayBuild('Vehicle', Loc, true))
        return;
    BirdDog = Spawn(PlaneClass, , class'DummyActor'.const.BUILT_VEHICLE_TAG, Loc, Rot);
    if (BirdDog == None)
    {
        PrivateMessage(Sender, "[CMenu] There is no room for the plane above you.");
        return;
    }
    BirdDog.bTeamLocked = false;
    BirdDog.Mesh.WakeRigidBody();
    BirdDog.Mesh.SetRBLinearVelocity(vector(Rot) * 1400);
    // The plane sets itself to cruise power when its pilot gets in while it is flying
    if (!BirdDog.TryToDrive(Pilot))
    {
        PrivateMessage(Sender, "[CMenu] Couldn't put you in the plane.");
        BirdDog.Destroy();
        return;
    }
}

// --map: north, south, both or none (the map's own team words and 0 / 1 too). -1 when it is none of them
function int ParseFlagMapTeams(string Text)
{
    switch (Caps(Text))
    {
        case "BOTH":
        case "ALL":
            return class'CMAFlag'.const.MAP_BOTH;
        case "NONE":
        case "OFF":
            return class'CMAFlag'.const.MAP_NONE;
    }
    switch (ParseFlagTeam(Text))
    {
        case `AXIS_TEAM_INDEX:
            return class'CMAFlag'.const.MAP_NORTH;
        case `ALLIES_TEAM_INDEX:
            return class'CMAFlag'.const.MAP_SOUTH;
    }
    return -1;
}

function string FlagMapChoices()
{
    return Locs(class'CMAFlag'.static.TeamWord(WorldInfo, `AXIS_TEAM_INDEX))$"|"$Locs(class'CMAFlag'.static.TeamWord(WorldInfo, `ALLIES_TEAM_INDEX))$"|both|none";
}

// Whether the match is live: Realism Match's LIVE when its match mode is on, otherwise the round having started
function bool MatchIsLive()
{
    local MutRealismMatch RM;

    RM = FindRealismMatch();
    if (RM != None && RM.bMatchEnabled)
        return RM.bMatchLive;
    return ROGameInfo(WorldInfo.Game) != None && ROGameInfo(WorldInfo.Game).bRoundHasBegun;
}

// Whether boundaries hold players: only while Realism Match's match mode is on and LIVE. Without match mode (practice,
// public play) nobody is held, round started or not. A server without Realism Match holds once the round has started.
function bool BoundariesLive()
{
    local MutRealismMatch RM;

    RM = FindRealismMatch();
    if (RM != None)
        return RM.bMatchEnabled && RM.bMatchLive;
    return ROGameInfo(WorldInfo.Game) != None && ROGameInfo(WorldInfo.Game).bRoundHasBegun;
}

// Seconds since the match went live, -1 when it isn't. The flags ask every second, so it is noticed going live within a
// second (Realism Match's LIVE); a round start without Realism Match is the game's own round start time.
function float LiveFor()
{
    if (!MatchIsLive())
    {
        LiveSince = -1;
        return -1;
    }
    if (LiveSince < 0)
    {
        LiveSince = WorldInfo.TimeSeconds;
        if (FindRealismMatch() == None || !FindRealismMatch().bMatchEnabled)
            LiveSince = FMin(LiveSince, ROGameInfo(WorldInfo.Game).RoundStartTime);
    }
    return WorldInfo.TimeSeconds - LiveSince;
}

// north/south, axis/allies, 0/1, and on Winter War maps finnish/soviet. -1 when it is none of them
function int ParseFlagTeam(string Text)
{
    switch (Caps(Text))
    {
        case "FINNISH":
        case "FINLAND":
            return `AXIS_TEAM_INDEX;
        case "SOVIET":
        case "SOVIETS":
            return `ALLIES_TEAM_INDEX;
    }
    return class'CmdOptions'.static.ParseTeam(Text);
}

// The team names to type on this map, for messages
function string FlagTeamChoices()
{
    return Locs(class'CMAFlag'.static.TeamWord(WorldInfo, `AXIS_TEAM_INDEX))$"|"$Locs(class'CMAFlag'.static.TeamWord(WorldInfo, `ALLIES_TEAM_INDEX))$"|0|1";
}

// Places a flag of that faction just above Loc, and it falls to the ground, with its own options (see SpawnFlagCommand).
// Used by spawnflag and the Builder's CTF Flags menu.
function CMAFlag PlaceFlag(PlayerController Sender, vector Loc, int Faction, optional bool bBeam, optional bool bAnnounce,
    optional int MapTeams, optional int MapDelay, optional bool bMapWhileCarried, optional int GiveDelay,
    optional int GiveTeam = 2, optional bool bPlaceable)
{
    local CMAFlag F;
    local DummyActor DA;

    if (!FlagAllowed(Sender, Faction) || !FlagLimitAllows(Sender))
        return None;

    F = Spawn(class'CMAFlag',,, Loc + vect(0, 0, 50),,, true);
    if (F == None)
    {
        PrivateMessage(Sender, "[CMenu] A flag can't be placed there");
        return None;
    }

    F.MyMut = self;
    F.PlacerID = (Sender.PlayerReplicationInfo != None) ? Sender.PlayerReplicationInfo.PlayerID : -1;
    DA = FindDummyActor(Sender);
    if (DA != None)
        DA.LastFlagTime = WorldInfo.TimeSeconds;
    F.SetBeam(bBeam);
    F.bAnnounce = bAnnounce;
    F.SetMapOptions(MapTeams, MapDelay, bMapWhileCarried);
    F.bPlaceable = bPlaceable;
    F.SetFaction(Faction);
    F.SetGiveOptions(GiveDelay, GiveTeam);
    F.SetPhysics(PHYS_Falling);

    FlagAnnounce(Sender.PlayerReplicationInfo.PlayerName$" placed the "$F.Label()$" flag");
    return F;
}

// Anyone can place flags, so players (not admins) have a limit on how many they have out and a wait between them
function int FlagLimit()
{
    return CTFMaxFlagsPerPlayer > 0 ? CTFMaxFlagsPerPlayer : 4;
}

function int FlagCooldown()
{
    return CTFPlaceCooldown > 0 ? CTFPlaceCooldown : 5;
}

function bool FlagLimitAllows(PlayerController Sender)
{
    local CMAFlag F;
    local DummyActor DA;
    local int Count;
    local float Wait;

    if (IsAuthorized(Sender) || Sender.PlayerReplicationInfo == None)
        return true;

    DA = FindDummyActor(Sender);
    if (DA != None && DA.LastFlagTime > 0)
    {
        Wait = DA.LastFlagTime + FlagCooldown() - WorldInfo.TimeSeconds;
        if (Wait > 0)
        {
            PrivateMessage(Sender, "[CMenu] Wait "$(int(Wait) + 1)$" more second"$(int(Wait) + 1 == 1 ? "" : "s")$" before placing another flag");
            return false;
        }
    }

    foreach DynamicActors(class'CMAFlag', F)
    {
        if (F.PlacerID == Sender.PlayerReplicationInfo.PlayerID)
            Count++;
    }
    if (Count >= FlagLimit())
    {
        PrivateMessage(Sender, "[CMenu] You already have "$Count$" flags out, the most a player can have. An admin can remove them with Remove Flags");
        return false;
    }
    return true;
}

// A WW2 or Winter War flag needs bLoadWW2 / bLoadWW, unless the map is from that mod (then its content is loaded anyway).
// Vietnam flags are always allowed.
function bool FlagAllowed(PlayerController Sender, int Faction)
{
    local int Mod;

    Mod = class'CMAFlag'.default.Factions[Faction].Mod;
    if (Mod == class'CMAFlag'.const.MOD_VN || Mod == class'CMAFlag'.static.ModOfMap(WorldInfo))
        return true;
    if (Mod == class'CMAFlag'.const.MOD_WW2 && (bLoadWW2 || bForceModLoads))
        return true;
    if (Mod == class'CMAFlag'.const.MOD_WW && (bLoadWW || bForceModLoads))
        return true;

    PrivateMessage(Sender, "[CMenu] "$(Mod == class'CMAFlag'.const.MOD_WW2 ? "bLoadWW2" : "bLoadWW")
        $" must be enabled in the WebAdmin mutators settings for you to place the "$class'CMAFlag'.default.Factions[Faction].Label$" flag on this map!");
    return false;
}

// Every flag message to the whole server goes through here, so bCTFSilent (also on the settings page) silences them all
function FlagAnnounce(string Msg)
{
    if (!bCTFSilent)
        WorldInfo.Game.Broadcast(self, "[CMenu] "$Msg);
}

// mutate dropflag: anyone carrying a flag throws it down in front of them (from a vehicle too)
function DropFlagCommand(PlayerController Sender)
{
    local CMAFlag F;

    foreach DynamicActors(class'CMAFlag', F)
    {
        if (F.IsCarriedBy(Sender.Pawn))
        {
            F.Drop(true);
            return;
        }
    }
    PrivateMessage(Sender, "[CMenu] You are not carrying a flag");
}

// mutate resetflags (every flag back where it was placed) / mutate removeflags
function FlagAdminCommand(PlayerController Sender, string Command)
{
    local CMAFlag F;

    if (!IsAuthorized(Sender))
    {
        PrivateMessage(Sender, "[CMenu] Only admins can reset or remove flags");
        return;
    }

    foreach DynamicActors(class'CMAFlag', F)
    {
        if (Command == "RESETFLAGS")
            F.ReturnHome();
        else
            F.Destroy();
    }

    if (Command == "RESETFLAGS")
        FlagAnnounce(Sender.PlayerReplicationInfo.PlayerName$" sent the flags back to where they were placed");
    else
        FlagAnnounce(Sender.PlayerReplicationInfo.PlayerName$" removed the flags");
}

// mutate giveflag [--team <team>|neutral] [--flag <name>] [--giveto <team>|anyone] (-t, -f, -o): admins only. Every flag
// lying on the ground (or only the ones of that team or faction) goes at once to a random living player (of the --giveto
// team, or anyone), each to a different player.
function GiveFlagCommand(PlayerController Sender, array<string> Tokens)
{
    local CMAFlag F;
    local Pawn P;
    local string TeamText, FlagText, GiveToText;
    local int Faction, GiveTeam, Given, Waiting;

    if (!IsAuthorized(Sender))
    {
        PrivateMessage(Sender, "[CMenu] Only admins can give flags out");
        return;
    }

    GiveTeam = class'CMAFlag'.const.GIVE_ANYONE;
    GiveToText = class'CmdOptions'.static.Get(Tokens, "giveto", "o");
    if (GiveToText != "" && !(GiveToText ~= "anyone") && !(GiveToText ~= "any") && !(GiveToText ~= "both"))
    {
        GiveTeam = ParseFlagTeam(GiveToText);
        if (GiveTeam != `AXIS_TEAM_INDEX && GiveTeam != `ALLIES_TEAM_INDEX)
        {
            PrivateMessage(Sender, "[CMenu] --giveto takes "$Locs(class'CMAFlag'.static.TeamWord(WorldInfo, `AXIS_TEAM_INDEX))$"|"
                $Locs(class'CMAFlag'.static.TeamWord(WorldInfo, `ALLIES_TEAM_INDEX))$"|anyone (who the flag is given to)");
            return;
        }
    }

    // Which flags: all of them, or one faction (by --flag, or a team's own flag, or the neutral one)
    Faction = -1;
    TeamText = class'CmdOptions'.static.GetOrPositional(Tokens, "team", "t");
    FlagText = class'CmdOptions'.static.Get(Tokens, "flag", "f");
    if (FlagText == "" && TeamText ~= "neutral")
        FlagText = "neutral";
    if (FlagText != "")
    {
        Faction = class'CMAFlag'.static.FindFaction(FlagText);
        if (Faction == -1)
        {
            PrivateMessage(Sender, "[CMenu] Unknown flag '"$FlagText$"'. Flags: "$class'CMAFlag'.static.FactionNames());
            return;
        }
    }
    else if (TeamText != "")
    {
        Faction = ParseFlagTeam(TeamText);
        if (Faction != `AXIS_TEAM_INDEX && Faction != `ALLIES_TEAM_INDEX)
        {
            PrivateMessage(Sender, "[CMenu] Usage: mutate giveflag [--team "$FlagTeamChoices()$"|neutral] [--flag <name>] [--giveto <team>|anyone]");
            return;
        }
        Faction = class'CMAFlag'.static.FactionForTeam(WorldInfo, Faction);
    }

    foreach DynamicActors(class'CMAFlag', F)
    {
        if (Faction != -1 && F.Faction != Faction)
            continue;
        if (F.Carrier != None)
            continue;
        Waiting++;
        P = F.GiveNow(GiveTeam);
        if (P == None)
            continue;
        F.bGiven = true; // its own give timer, if it has one, has nothing left to do until it goes home
        Given++;
        if (!F.bAnnounce) // otherwise the flag has told everyone already
            FlagAnnounce(P.PlayerReplicationInfo.PlayerName$" was given the "$F.Label()$" flag by "$Sender.PlayerReplicationInfo.PlayerName);
    }

    if (Waiting == 0)
        PrivateMessage(Sender, "[CMenu] There is no flag on the ground to give out"$(Faction != -1 ? " of that kind" : ""));
    else if (Given == 0)
        PrivateMessage(Sender, "[CMenu] Nobody can take a flag: no living player"$(GiveTeam < 2 ? " on that team" : "")$" without one");
    else
        PrivateMessage(Sender, "[CMenu] Gave out "$Given$" flag"$(Given == 1 ? "" : "s")$(Given < Waiting ? " ("$(Waiting - Given)$" left: not enough players to take them)" : ""));
}

// =================================================================
// Option syntax ("--option value" / "-o value")
// =================================================================

// The options each CMenu command takes, as "long/short" pairs (see CmdOptions). False for a command that is not CMenu's:
// every mutator sees every command, and only the one it belongs to warns about it. (scrimadminlogin and scrimadminlogout
// are Realism Match's, which warns for them.)
function bool CommandOptions(string Command, out string Known)
{
    Known = "";
    switch (Caps(Command))
    {
        case "CMENU":
            Known = "menu/m player/p item/i";
            return true;
        case "GIVEWEAPON":
        case "CLEARWEAPONS":
            Known = "weapon/w team/t";
            return true;
        case "GIVEWEAPONALL":
        case "GIVEWEAPONNORTH":
        case "GIVEWEAPONSOUTH":
            Known = "weapon/w";
            return true;
        case "SETCMENUCOLOR":
            Known = "text/t background/b border/o";
            return true;
        case "FIRESUPPORT":
            Known = "type/t grid/g mark/m sl/l look/k team salvos/s shells/n spread/r interval/i delay/d direction/b dir suppress/q persist/p";
            return true;
        case "CANCELFIRESUPPORT":
            Known = "all/a";
            return true;
        case "SPAWNOBJ":
            Known = "name/n time/t owner/o";
            return true;
        case "SAVELAYOUT":
        case "LOADLAYOUT":
        case "DELETELAYOUT":
            Known = "name/n";
            return true;
        case "LAYOUTS":
        case "AUDITPACKAGES":
            return true;
        case "DELETEOBJ":
            Known = "obj/o";
            return true;
        case "OBJBOUNDARIES":
            Known = "holds/h";
            return true;
        case "MAKEBOUNDARY":
            Known = "holds/h draws/d";
            return true;
        case "SPAWNFLAG":
            Known = "team/t flag/f beam/b announce/a map/m timer/d carried/c give/g giveto/o place/p nobeam/n";
            return true;
        case "GIVEFLAG":
            Known = "team/t flag/f giveto/o";
            return true;
        case "SPAWNPLANE":
            Known = "fly/f";
            return true;
        case "CMENUPCMANAGER":
        case "KILLPLAYER":
        case "TELEPORTTOME":
        case "FORCESWITCHTEAM":
        case "TEMPADMINLOGIN":
        case "TEMPADMINLOGOUT":
        case "FORCERESPAWN":
        case "FORCESAFETYON":
        case "FORCESAFETYOFF":
            Known = "player/p";
            return true;
        case "FDAO":
            Known = "player/p obj/o";
            return true;
        case "FDAG":
            Known = "player/p grid/g";
            return true;
        case "FORCEUNITPATCH":
            Known = "player/p unit/u";
            return true;
        case "FORCERANKPATCH":
            Known = "player/p rank/r";
            return true;
        // No options
        case "CLEARWEAPONSALL":
        case "CLEARWEAPONSNORTH":
        case "CLEARWEAPONSSOUTH":
        case "SETCMENUTEXTCOLOR":
        case "SETCMENUBGCOLOR":
        case "SETCMENUBORDERCOLOR":
        case "SWITCHTEAM":
        case "FIRESUPPORTHELP":
        case "CLEAROBJS":
        case "CLEARCORNERS":
        case "DELNORTHSPAWNS":
        case "DELSOUTHSPAWNS":
        case "DROPFLAG":
        case "RESETFLAGS":
        case "REMOVEFLAGS":
        case "MAPUNDO":
        case "MAPCLEAR":
        case "MAPDRAWING":
        case "TRACERS":
            return true;
    }
    return false;
}

// Tells the player about options their command does not take (they are ignored, and so is what was typed after them)
function WarnUnknownOptions(PlayerController Sender, array<string> Tokens)
{
    local string Known, Warning;

    if (Sender == None || Tokens.Length == 0 || !CommandOptions(Tokens[0], Known))
        return;
    Warning = class'CmdOptions'.static.UnknownOptionsWarning(Tokens[0], Tokens, Known);
    if (Warning != "")
        PrivateMessage(Sender, "[CMenu] "$Warning);
}
// Maps the options of a command onto the primary/secondary arguments the command handlers use, so
// "killplayer --player Name" and the older "killplayer Name" behave the same. Team options on the weapon
// commands turn into the matching legacy command (giveweapon --team north -> GIVEWEAPONNORTH).
function ResolveOptionArgs(PlayerController Sender, out string Command, array<string> Tokens, out string Primary, out string Secondary)
{
    local string TeamText, Rest, Grid;
    local array<string> TeamParts;
    local int TeamIndex;

    switch (Command)
    {
        case "CMENU":
            Primary = class'CmdOptions'.static.GetOrPositional(Tokens, "menu", "m");
            Secondary = class'CmdOptions'.static.Get(Tokens, "player", "p");
            // The Builder's custom vehicle and pickup: the thing to place
            if (Secondary == "")
                Secondary = class'CmdOptions'.static.Get(Tokens, "item", "i");
            break;

        case "GIVEWEAPON":
        case "CLEARWEAPONS":
            Primary = class'CmdOptions'.static.Get(Tokens, "weapon", "w");
            if (Primary == "")
                Primary = class'CmdOptions'.static.Positional(Tokens);

            if (class'CmdOptions'.static.Has(Tokens, "team", "t"))
            {
                // "--team north L1A1": the first word is the team, anything after it can still be the weapon
                TeamText = class'CmdOptions'.static.Get(Tokens, "team", "t");
                TeamParts = SplitString(TeamText, " ", true);
                Rest = (TeamParts.Length > 1) ? Mid(TeamText, Len(TeamParts[0]) + 1) : "";
                if (Primary == "")
                    Primary = Rest;

                TeamIndex = class'CmdOptions'.static.ParseTeam(TeamParts.Length > 0 ? TeamParts[0] : "");
                switch (TeamIndex)
                {
                    case 0:
                        Command = Command$"NORTH";
                        break;
                    case 1:
                        Command = Command$"SOUTH";
                        break;
                    case 100:
                        Command = Command$"ALL";
                        break;
                    default:
                        PrivateMessage(Sender, "[CMenu] --team must be north, south or all");
                        Command = "";
                        break;
                }
            }
            break;

        case "FIRESUPPORT":
            Primary = class'CmdOptions'.static.Get(Tokens, "type", "t");
            if (Primary == "")
                Primary = class'CmdOptions'.static.Positional(Tokens);

            if (class'CmdOptions'.static.Has(Tokens, "mark", "m"))
            {
                // "--mark" alone is the caller's own/selected mark, "--mark SL3" picks squad 3's mark
                Grid = "MARK "$class'CmdOptions'.static.Get(Tokens, "mark", "m");
            }
            else if (class'CmdOptions'.static.Has(Tokens, "sl", "l"))
            {
                // "--SL" is the caller's own squad mark, "--SL 3" is squad 3's
                Grid = Caps(class'CmdOptions'.static.Get(Tokens, "sl", "l"));
                if (Left(Grid, 2) == "SL")
                    Grid = Mid(Grid, 2);
                Grid = "MARK SL"$Grid;
            }
            else
                Grid = class'CmdOptions'.static.Get(Tokens, "grid", "g");

            Primary = Primary@Grid;
            break;

        case "FDAO":
            Primary = class'CmdOptions'.static.GetOrPositional(Tokens, "player", "p");
            Secondary = class'CmdOptions'.static.Get(Tokens, "obj", "o");
            break;

        case "FDAG":
            Primary = class'CmdOptions'.static.GetOrPositional(Tokens, "player", "p");
            Secondary = class'CmdOptions'.static.Get(Tokens, "grid", "g");
            break;

        case "FORCEUNITPATCH":
            Primary = class'CmdOptions'.static.GetOrPositional(Tokens, "player", "p");
            Secondary = class'CmdOptions'.static.Get(Tokens, "unit", "u");
            break;

        case "FORCERANKPATCH":
            Primary = class'CmdOptions'.static.GetOrPositional(Tokens, "player", "p");
            Secondary = class'CmdOptions'.static.Get(Tokens, "rank", "r");
            break;

        case "SCRIMADMINLOGIN":
            Primary = class'CmdOptions'.static.Get(Tokens, "user", "u")@class'CmdOptions'.static.Get(Tokens, "password", "p");
            break;

        case "CMENUPCMANAGER":
        case "KILLPLAYER":
        case "TELEPORTTOME":
        case "FORCESWITCHTEAM":
        case "TEMPADMINLOGIN":
        case "TEMPADMINLOGOUT":
        case "FORCERESPAWN":
        case "FORCESAFETYON":
        case "FORCESAFETYOFF":
            Primary = class'CmdOptions'.static.GetOrPositional(Tokens, "player", "p");
            break;

        default:
            Primary = class'CmdOptions'.static.Positional(Tokens);
            break;
    }
}

// mutate setcmenucolor --text 255 128 0 255 --background 0 0 0 200 --border 255 255 255 255 (-t -b -o)
function SetCMenuColors(PlayerController Sender, DummyActor DASender, array<string> Tokens)
{
    local bool bAny;

    if (DASender == None)
        return;

    if (class'CmdOptions'.static.Has(Tokens, "text", "t"))
    {
        DASender.SetCMenuColor(class'CmdOptions'.static.Get(Tokens, "text", "t"), "Text");
        bAny = true;
    }
    if (class'CmdOptions'.static.Has(Tokens, "background", "b"))
    {
        DASender.SetCMenuColor(class'CmdOptions'.static.Get(Tokens, "background", "b"), "Background");
        bAny = true;
    }
    if (class'CmdOptions'.static.Has(Tokens, "border", "o"))
    {
        DASender.SetCMenuColor(class'CmdOptions'.static.Get(Tokens, "border", "o"), "Border");
        bAny = true;
    }

    if (!bAny)
        PrivateMessage(Sender, "[CMenu] Usage: mutate setcmenucolor --text R G B A --background R G B A --border R G B A (-t -b -o)");
}

// =================================================================
// Menu Visibility
// =================================================================
function ToggleCMenuVisiblity(PlayerController PC, string CMenu, optional string TargetName)
{
    local DummyActor DA, DASender;

    // Find the DummyActor associated with the player
    foreach DummyActors(DA)
    {
        if (DA.Owner == PC)
        {
            DASender = DA;
        }
    }

    DASender.ToggleCMenuVisiblity(CMenu, IsAuthorized(PC), TargetName);
}

// =================================================================
// Admin Management
// =================================================================
// Scrim admins are kept by player ID, which stays the same through a rename and is never reused by someone else
function LogInAdmin(PlayerController sender, string MyAdminInfo)
{
    local string AdminInfo;

    if (sender == None || sender.PlayerReplicationInfo == None || LoggedInAdminIDs.Find(sender.PlayerReplicationInfo.PlayerID) != INDEX_NONE)
        return;

    // Check if the provided password matches any admin password (exactly: Find would ignore case)
    foreach MutatorAdmins(AdminInfo)
    {
        if (MyAdminInfo == AdminInfo)
        {
            LoggedInAdminIDs.AddItem(sender.PlayerReplicationInfo.PlayerID);
            return;
        }
    }
}

function LogOutAdmin(PlayerController sender)
{
    if (sender != None && sender.PlayerReplicationInfo != None)
        LoggedInAdminIDs.RemoveItem(sender.PlayerReplicationInfo.PlayerID);
}

// Who may place things with the Builder right now, under the match rules (all off by default). What is the kind of thing:
// 'Mesh' (a mesh or a structure's piece), 'Turret', 'Vehicle', 'Pickup', 'Spawn', or 'Delete' for removing a piece.
// Loc is where it goes (bAtLoc), for the build zones. Why says what to tell a player who may not.
function bool MayBuild(PlayerController PC, out string Why, optional name What, optional vector Loc, optional bool bAtLoc)
{
    local byte Team;

    if (PC == None || PC.PlayerReplicationInfo == None)
    {
        Why = "You can't build right now.";
        return false;
    }
    if (BuilderMode == BUILDER_OFF)
    {
        Why = "The Builder is turned off on this server.";
        return false;
    }
    if (IsAuthorized(PC))
        return true;
    if (BuilderMode == BUILDER_ADMINS)
    {
        Why = "Only admins can build on this server.";
        return false;
    }
    if (BuilderMode == BUILDER_BUILD_PHASE && !InBuildPhase())
    {
        Why = "Players can only build during the match briefing, before LIVE.";
        return false;
    }
    if (What == 'Delete')
        return true;
    if (bBuilderPiecesOnly && What != 'Mesh')
    {
        Why = "Players can only place pieces from the Builder's lists here.";
        return false;
    }
    Team = class'CMMapInfo'.static.PlayingTeam(PC.PlayerReplicationInfo);
    if ((bBuilderBudgets || bBuilderZones) && Team == 255)
    {
        Why = "Join a team to build.";
        return false;
    }
    if (bBuilderZones && bAtLoc && !InBuildZone(Team, Loc, Why))
        return false;
    return true;
}

// Any of the match rules is on: a player then only removes their own team's pieces
function bool BuilderMatchRules()
{
    return BuilderMode == BUILDER_BUILD_PHASE || bBuilderPiecesOnly || bBuilderBudgets || bBuilderZones;
}

function MutRealismMatch FindRealismMatch()
{
    local Mutator M;

    for (M = WorldInfo.Game.BaseMutator; M != None; M = M.NextMutator)
    {
        if (MutRealismMatch(M) != None)
            return MutRealismMatch(M);
    }
    return None;
}

// The build phase: a Realism Match briefing (match mode on, not LIVE yet)
function bool InBuildPhase()
{
    local MutRealismMatch RM;

    RM = FindRealismMatch();
    return RM != None && RM.bMatchEnabled && !RM.bMatchLive;
}

function bool InBuildZone(byte Team, vector Loc, out string Why)
{
    local int Zones;

    if (MapManager != None && MapManager.InBuildZone(Team, Loc, Zones))
        return true;
    Why = (Zones == 0) ? "No build zone has been drawn for your team yet." : "You can only build inside your team's build zones (see the map).";
    return false;
}

function int TeamBuildPoints()
{
    return BuilderTeamPoints > 0 ? BuilderTeamPoints : DEFAULT_TEAM_POINTS;
}

// The points a team's standing pieces cost (a destroyed piece still counts until it is removed)
function int BuildPointsUsed(byte Team)
{
    local CMAStaticMesh P;
    local int Used;

    foreach DynamicActors(class'CMAStaticMesh', P)
    {
        if (P.bBuilderPiece && !P.bDeleteMe && P.BuiltByTeam == Team)
            Used += P.PaidCost;
    }
    return Used;
}

// A mesh piece, after MayBuild: with pieces only on, a player's piece must be in the catalogue and gets the catalogue's
// health (Health, otherwise -1); with team budgets on, the team must have the points (Cost, otherwise 0). Admins are
// free of both. Team is the placer's team (255: none).
function bool MayPlacePiece(PlayerController PC, string Mesh, out int Cost, out int Health, out byte Team, out string Why)
{
    local array<BuilderPiece> List;
    local int i, Left;

    Cost = 0;
    Health = -1;
    Team = class'CMMapInfo'.static.PlayingTeam(PC.PlayerReplicationInfo);
    if (IsAuthorized(PC) || (!bBuilderPiecesOnly && !bBuilderBudgets))
        return true;
    GetBuilderPieces(List);
    i = class'CMBuilderCatalogue'.static.FindMesh(List, Mesh);
    if (bBuilderPiecesOnly)
    {
        if (i == INDEX_NONE)
        {
            Why = "Only pieces from the Builder's lists can be placed here.";
            return false;
        }
        Health = Max(List[i].Health, 0);
    }
    if (bBuilderBudgets)
    {
        Cost = (i != INDEX_NONE) ? Max(List[i].Cost, 0) : UNLISTED_PIECE_COST;
        Left = TeamBuildPoints() - BuildPointsUsed(Team);
        if (Cost > Left)
        {
            Why = "Not enough team points: that piece needs "$Cost$", your team has "$Max(Left, 0)$" left.";
            return false;
        }
    }
    return true;
}

// Each player's game is told the rules and their team's points left (every second, and after a piece is placed or removed)
function UpdateBuilderInfo()
{
    local DummyActor DA;
    local PlayerController PC;
    local int Used[2];
    local byte Team;
    local bool bPhase;

    if (bBuilderBudgets)
    {
        Used[0] = BuildPointsUsed(0);
        Used[1] = BuildPointsUsed(1);
    }
    bPhase = InBuildPhase();
    foreach DummyActors(DA)
    {
        if (DA == None || DA.bDeleteMe)
            continue;
        DA.BuilderMode = BuilderMode;
        DA.bBuildPhaseOpen = bPhase;
        DA.bBuilderPiecesOnly = bBuilderPiecesOnly;
        DA.bBuilderBudgets = bBuilderBudgets;
        DA.bBuilderZones = bBuilderZones;
        DA.BuildPointsTotal = TeamBuildPoints();
        PC = PlayerController(DA.Owner);
        Team = (PC != None) ? class'CMMapInfo'.static.PlayingTeam(PC.PlayerReplicationInfo) : 255;
        DA.BuildPointsLeft = (Team < 2) ? Max(TeamBuildPoints() - Used[Team], 0) : 0;
    }
}

// =================================================================
// Builder layouts
// =================================================================

function string LayoutMapName()
{
    return WorldInfo.GetMapName(true);
}

// savelayout, loadlayout, deletelayout (--name / -n, or just the name) and layouts, for admins
function LayoutCommand(PlayerController PC, string Command, array<string> Tokens)
{
    local array<string> Names;
    local array<int> Counts;
    local string LayoutName, List;
    local int N, Skipped, i;

    if (!IsAuthorized(PC))
    {
        PrivateMessage(PC, "[CMenu] Only admins can save and load Builder layouts.");
        return;
    }
    LayoutName = class'CmdOptions'.static.GetOrPositional(Tokens, "name", "n");
    if (Command != "LAYOUTS" && LayoutName == "")
    {
        PrivateMessage(PC, "[CMenu] Give the layout a name: mutate "$Locs(Command)$" --name Alpha   (or just: mutate "$Locs(Command)$" Alpha)");
        return;
    }
    switch (Command)
    {
        case "SAVELAYOUT":
            N = SaveLayout(LayoutName, PC);
            if (N == 0)
                PrivateMessage(PC, "[CMenu] There are no Builder pieces on the map to save.");
            else
                PrivateMessage(PC, "[CMenu] Saved the layout \""$LayoutName$"\" for this map: "$N$" piece"$(N == 1 ? "" : "s")$".");
            break;
        case "LOADLAYOUT":
            N = LoadLayout(LayoutName, Skipped);
            if (N < 0)
                PrivateMessage(PC, "[CMenu] This map has no layout called \""$LayoutName$"\". mutate layouts lists them.");
            else
            {
                WorldInfo.Game.Broadcast(self, "[CMenu] "$PC.PlayerReplicationInfo.PlayerName$" loaded the Builder layout \""$LayoutName$"\": "$N$" piece"$(N == 1 ? "" : "s")$".");
                if (Skipped > 0)
                    PrivateMessage(PC, "[CMenu] "$Skipped$" piece"$(Skipped == 1 ? " wasn't" : "s weren't")$" placed: a soldier was in the way, or the mesh is missing.");
                if (bRebuildLayoutEachRound)
                    PrivateMessage(PC, "[CMenu] It is built again at every round start.");
            }
            break;
        case "DELETELAYOUT":
            if (DeleteLayout(LayoutName))
                PrivateMessage(PC, "[CMenu] Deleted the layout \""$LayoutName$"\".");
            else
                PrivateMessage(PC, "[CMenu] This map has no layout called \""$LayoutName$"\".");
            break;
        case "LAYOUTS":
            class'CMBuilderLayout'.static.GetLayouts(LayoutMapName(), Names, Counts);
            for (i = 0; i < Names.Length; i++)
                List $= (i > 0 ? ", " : "") $ Names[i] $ " (" $ Counts[i] $ ")";
            PrivateMessage(PC, "[CMenu] Builder layouts for this map: "$(Names.Length > 0 ? List : "none yet")$(ActiveLayout != "" ? ". Loaded: "$ActiveLayout : ""));
            break;
    }
}

// Every standing Builder piece on the map, saved as the layout LayoutName (replacing one with that name). The pieces placed.
function int SaveLayout(string LayoutName, optional PlayerController PC)
{
    local CMBuilderLayout L;
    local CMAStaticMesh P;

    L = class'CMBuilderLayout'.static.Open(LayoutMapName(), LayoutName);
    L.MapName = LayoutMapName();
    L.LayoutName = LayoutName;
    L.SavedBy = (PC != None && PC.PlayerReplicationInfo != None) ? PC.PlayerReplicationInfo.PlayerName : "";
    L.Pieces.Length = 0;
    foreach DynamicActors(class'CMAStaticMesh', P)
    {
        if (P.Class == class'CMAStaticMesh' && P.bBuilderPiece && !P.bDeleteMe && P.CrateDisplayStatus != CMDS_Destroyed
            && P.ReplicatedMeshPath != "" && L.Pieces.Length < class'CMBuilderLayout'.const.MAX_LAYOUT_PIECES)
            L.Pieces.AddItem(class'CMBuilderLayout'.static.PieceText(P));
    }
    if (L.Pieces.Length > 0)
        L.SaveConfig();
    return L.Pieces.Length;
}

function bool DeleteLayout(string LayoutName)
{
    local CMBuilderLayout L;

    L = class'CMBuilderLayout'.static.Open(LayoutMapName(), LayoutName);
    if (L.Pieces.Length == 0)
        return false;
    L.Pieces.Length = 0;
    L.LayoutName = "";
    L.SaveConfig();
    if (ActiveLayout ~= LayoutName)
        ActiveLayout = "";
    return true;
}

// Every Builder mesh piece removed (not resupply points, spawns or corner poles). How many.
function int ClearBuilderPieces()
{
    local CMAStaticMesh P;
    local int N;

    foreach DynamicActors(class'CMAStaticMesh', P)
    {
        if (P.Class == class'CMAStaticMesh' && P.bBuilderPiece && !P.bDeleteMe)
        {
            P.ShutDown();
            P.Destroy();
            N++;
        }
    }
    return N;
}

// The layout LayoutName built: the Builder's pieces on the map are replaced by it. The pieces placed, or -1 when there is no
// such layout; Skipped counts those that couldn't be (a soldier in the way, a mesh the game doesn't have).
function int LoadLayout(string LayoutName, out int Skipped)
{
    local CMBuilderLayout L;
    local CMAStaticMesh Piece;
    local StaticMesh SM;
    local string Mesh;
    local vector Loc, Scale;
    local rotator Rot;
    local int Health, i, N;
    local byte Team;

    Skipped = 0;
    L = class'CMBuilderLayout'.static.Open(LayoutMapName(), LayoutName);
    if (L.Pieces.Length == 0)
        return -1;
    ClearBuilderPieces();
    for (i = 0; i < L.Pieces.Length; i++)
    {
        if (!class'CMBuilderLayout'.static.ParsePiece(L.Pieces[i], Mesh, Loc, Rot, Scale, Health, Team))
        {
            Skipped++;
            continue;
        }
        SM = PathAllowed(Mesh) ? StaticMesh(DynamicLoadObject(Mesh, class'StaticMesh', true)) : None;
        Piece = (SM != None) ? Spawn(class'CMAStaticMesh',, 'StaticMesh', Loc, Rot,, true) : None;
        if (Piece == None)
        {
            Skipped++;
            continue;
        }
        Piece.bBuilderPiece = true;
        Piece.ServerSetStaticMesh(SM);
        Piece.ServerSetScale3D(Scale);
        Piece.Health = Max(Health, 0);
        Piece.StartHealth = Piece.Health;
        Piece.BuiltByTeam = Team;
        Piece.ForceUpdateComponents(true, false);
        if (FindDummyActorAny() != None && FindDummyActorAny().SoldierInside(Piece))
        {
            Piece.Destroy();
            Skipped++;
            continue;
        }
        N++;
    }
    ActiveLayout = L.LayoutName;
    UpdateBuilderInfo();
    return N;
}

// Any player's DummyActor, for its soldier check (it doesn't depend on whose it is)
function DummyActor FindDummyActorAny()
{
    local DummyActor DA;

    foreach DummyActors(DA)
    {
        if (DA != None && !DA.bDeleteMe)
            return DA;
    }
    return None;
}

// A new round: with bRebuildLayoutEachRound on, the layout loaded on this map is built again, every piece whole, once
// the round's reset is done
function Reset()
{
    super.Reset();
    if (bRebuildLayoutEachRound && ActiveLayout != "")
        SetTimer(0.5, false, 'RebuildLayout');
}

function RebuildLayout()
{
    local int N, Skipped;

    if (ActiveLayout == "")
        return;
    N = LoadLayout(ActiveLayout, Skipped);
    `log("[MutCMenu] New round: Builder layout "$ActiveLayout$" built again ("$N$" pieces, "$Skipped$" left out)");
}

function bool IsAuthorized(PlayerController Sender)
{
    if (Sender == None || Sender.PlayerReplicationInfo == None)
        return false;
    return WorldInfo.Game.AccessControl.IsAdmin(Sender) || LoggedInAdminIDs.Find(Sender.PlayerReplicationInfo.PlayerID) != INDEX_NONE;
}

// A player command that only a real player's game can carry out
function NotForBots(PlayerController Sender, string PlayerName, string What)
{
    if (FindAnyPlayer(PlayerName) == None)
        PrivateMessage(Sender, "[CMenu] No player called "$PlayerName$".");
    else
        PrivateMessage(Sender, "[CMenu] "$What$" only works on players, not on bots.");
}

// Drop at grid for a bot: put down on the ground in that square and keypad, as a player would land
function PlaceAtGrid(PlayerController Sender, Controller Target, string PlayerName, string Grid)
{
    local vector Loc;

    if (Target == None || Target.Pawn == None)
    {
        PrivateMessage(Sender, "[CMenu] No living player called "$PlayerName$".");
        return;
    }
    if (!GridToWorldLocation(Grid, Loc))
    {
        PrivateMessage(Sender, "[CMenu] "$Grid$" isn't a grid square on this map.");
        return;
    }
    Loc.Z += Target.Pawn.GetCollisionHeight() + 10;
    if (!Target.Pawn.SetLocation(Loc))
        PrivateMessage(Sender, "[CMenu] There is no room for "$PlayerName$" there.");
}

// =================================================================
// Utility Functions
// =================================================================
// A human player or a bot, by name
function Controller FindAnyPlayer(string PlayerName)
{
    local Controller C;

    if (PlayerName == "")
        return None;
    foreach WorldInfo.AllControllers(class'Controller', C)
    {
        if (C.PlayerReplicationInfo != None && C.PlayerReplicationInfo.PlayerName ~= PlayerName)
            return C;
    }
    return None;
}

function ROPlayerController FindPlayer(string PlayerName)
{
    local ROPlayerController PC;

    if(PlayerName != "")
    {
        // Search for a player controller with a matching name
        foreach WorldInfo.AllControllers(class'ROPlayerController', PC)
        {
            if (PC.PlayerReplicationInfo.PlayerName ~= PlayerName)
            {
                return PC;
            }
        }
    }
}

function PrivateMessage(PlayerController receiver, coerce string msg)
{
    // Send a private message to a specific player
    // Sent as an 'Event' from the receiver's own PRI, the same way ClientMessage does, so it shows in the chat feed
    // as well as the console (an untyped message with no PRI could be missed)
    receiver.TeamMessage(receiver.PlayerReplicationInfo, msg, 'Event');
}

// =================================================================
// Weapon Management
// =================================================================
function GiveWeapon(PlayerController PC, string WeaponName, optional bool bGiveAll, optional int TeamIndex)
{
	local ROInventoryManager        InvManager;
    local ROPawn                    ROP;
    local bool                    bSuccess;

    if (PC != none)
    {
        if (bGiveAll)
        { 
            // Give weapon to all pawns
            foreach worldinfo.allpawns(class'ROPawn', ROP)
            {
                InvManager = ROInventoryManager(ROP.InvManager);

                bSuccess = DoGiveWeapon(PC, InvManager, WeaponName);
                if (!bSuccess)
                    break;
            }
            if (bSuccess)
                WorldInfo.Game.Broadcast(self, "[CMenu] "$PC.PlayerReplicationInfo.PlayerName$" gave a "$WeaponName$" to everyone");
        }   
        else if (TeamIndex == `AXIS_TEAM_INDEX)
        {
            // Give weapon to all Axis pawns
            foreach worldinfo.allpawns(class'ROPawn', ROP)
            {
                if (ROP.GetTeamNum() == `AXIS_TEAM_INDEX)
                {
                    InvManager = ROInventoryManager(ROP.InvManager);

                    bSuccess = DoGiveWeapon(PC, InvManager, WeaponName);
                    if (!bSuccess)
                        break;
                }
            }
            if (bSuccess)
                WorldInfo.Game.Broadcast(self, "[CMenu] "$PC.PlayerReplicationInfo.PlayerName$" gave a "$WeaponName$" to the north");
        }
        else if (TeamIndex == `ALLIES_TEAM_INDEX)
        {
            // Give weapon to all Allies pawns
            foreach worldinfo.allpawns(class'ROPawn', ROP)
            {
                if (ROP.GetTeamNum() == `ALLIES_TEAM_INDEX)
                {
                    InvManager = ROInventoryManager(ROP.InvManager);

                    bSuccess = DoGiveWeapon(PC, InvManager, WeaponName);
                    if (!bSuccess)
                        break;
                }
            }
            if (bSuccess)
                WorldInfo.Game.Broadcast(self, "[CMenu] "$PC.PlayerReplicationInfo.PlayerName$" gave a "$WeaponName$" to the south");
        }
        else if (TeamIndex == 100)
        {
            // Give weapon to the sender
            InvManager = ROInventoryManager(PC.Pawn.InvManager);

            bSuccess = DoGiveWeapon(PC, InvManager, WeaponName);
            if (bSuccess)
                WorldInfo.Game.Broadcast(self, "[CMenu] "$PC.PlayerReplicationInfo.PlayerName$" spawned a "$WeaponName);
        }
    }
    else
    {
        // `log ("[MutExtras Debug] Error: GW PlayerController is none!");
    }
}

// =================================================================
// Helper: DoGiveWeapon
// =================================================================
// Performs the actual weapon giving logic.
// Checks if the weapon name is valid and if the required content package is loaded.
// If valid, it attempts to load and create the inventory item for the player.
// =================================================================
function bool DoGiveWeapon(PlayerController PC, ROInventoryManager InvManager, string WeaponName)
{
    local int i;

    // Search in config array for friendly name match
    for (i = 0; i < WeaponMappings.Length; i++)
    {
        if (WeaponMappings[i].FriendlyName ~= WeaponName)
        {
            WeaponName = WeaponMappings[i].ClassPath;
            break;
        }
    }

    // Check if it is a valid path
    if (InStr(WeaponName, "Weap") != -1 || InStr(WeaponName, "Item") != -1)
    {
        // Check for specific mod content requirements
        if (InStr(WeaponName, "WinterWar") != -1 && !(bLoadWW || bForceModLoads))
        {
            PrivateMessage(PC, "bLoadWinterWar must be enabled in the WebAdmin mutators settings for you to spawn this weapon!");
            return false;
        }
        else if (InStr(WeaponName, "GOM4") != -1 && !(bLoadGOM4 || bForceModLoads))
        {
            PrivateMessage(PC, "bLoadGOM4 must be enabled in the WebAdmin mutators settings for you to spawn this weapon!");
            return false;
        }
        else if (InStr(WeaponName, "GOM3") != -1 && !(bLoadGOM3 || bForceModLoads))
        {
            PrivateMessage(PC, "bLoadGOM3 must be enabled in the WebAdmin mutators settings for you to spawn this weapon!");
            return false;
        }
        else if (InStr(WeaponName, "WW2") != -1 && !(bLoadWW2 || bForceModLoads))
        {
            PrivateMessage(PC, "bLoadWW2 must be enabled in the WebAdmin mutators settings for you to spawn this weapon!");
            return false;
        }
        else if (InStr(WeaponName, "AC") != -1 && !(bLoadExtras || bForceModLoads))
        {
            PrivateMessage(PC, "bLoadExtras must be enabled in the WebAdmin mutators settings for you to spawn this weapon!");
            return false;
        }
        
        // Attempt to load
        InvManager.LoadAndCreateInventory(WeaponName, false, true);
        return true;
    }
    else
    {
        PrivateMessage(PC, "Not a valid weapon name.");
        return false;
    }
}

function ClearWeapons(PlayerController PC, bool ClearAll, optional int TeamIndex)
{
    local array<ROWeapon>       WeaponsToRemove;
    local ROWeapon              Weapon;
    local ROInventoryManager    ROIM;
    local ROPawn                ROP;

    if (ClearAll)
    { 
        // Remove weapons from all pawns
        foreach worldinfo.allpawns(class'ROPawn', ROP)
        {
            ROIM = ROInventoryManager(ROP.InvManager);
            ROIM.GetWeaponList(WeaponsToRemove);

            foreach WeaponsToRemove(Weapon)
            {
                ROIM.RemoveFromInventory(Weapon);
            }
        }
    }   
    else if (TeamIndex != 100)
    {
        // Remove weapons from pawns of a specific team
        foreach worldinfo.allpawns(class'ROPawn', ROP)
        {
            if (ROP.GetTeamNum() == TeamIndex)
            {
                ROIM = ROInventoryManager(ROP.InvManager);
                ROIM.GetWeaponList(WeaponsToRemove);

                foreach WeaponsToRemove(Weapon)
                {
                    ROIM.RemoveFromInventory(Weapon);
                }
            }
        }
    }
    else if (TeamIndex == 100)
    {
        // Remove weapons from the sender
        ROIM = ROInventoryManager(PC.Pawn.InvManager);
        ROIM.GetWeaponList(WeaponsToRemove);

        foreach WeaponsToRemove(Weapon)
        {
            ROIM.RemoveFromInventory(Weapon);
        }
    }
}

// =================================================================
// Fire Support
// =================================================================
// Usage: mutate FIRESUPPORT --type <MORTAR|ARTILLERY|AIRBURST|ROCKET|WP|MIXED|NAPALM|CANBERRA|SPOOKY> --grid <grid> (or --mark)
// Short options: -t -g -m. The older "FIRESUPPORT <type> <grid | MARK>" form still works.
// Grid format matches the paradrop commands (e.g. "E 5 kp 5", "E5"); MARK uses the team's base game arty marker.
// Shell strikes are tuned per type through FSProfiles in MutCMenu_Server.ini.
function InitFireSupportConfig()
{
    local int Before;

    Before = FSProfiles.Length;

    AddMissingFSProfile("MORTAR", 4, 4, 600, 6, 5);
    AddMissingFSProfile("ARTILLERY", 3, 3, 1250, 10, 8);
    AddMissingFSProfile("AIRBURST", 3, 3, 1250, 10, 8);
    AddMissingFSProfile("ROCKET", 3, 6, 1500, 8, 6);
    AddMissingFSProfile("WP", 2, 3, 500, 6, 4);
    AddMissingFSProfile("MIXED", 3, 6, 1250, 8, 6);

    // Servers that already have a profile list pick up types added later, without touching their own values
    if (FSProfiles.Length != Before)
        SaveConfig();
}

function AddMissingFSProfile(string InType, int InSalvos, int InShells, int InSpread, int InInterval, int InDelay)
{
    local FSProfile Existing;

    if (!FindFSProfile(InType, Existing))
        AddFSProfile(InType, InSalvos, InShells, InSpread, InInterval, InDelay);
}

function AddFSProfile(string InType, int InSalvos, int InShells, int InSpread, int InInterval, int InDelay)
{
    local FSProfile NewProfile;

    NewProfile.StrikeType = InType;
    NewProfile.Salvos = InSalvos;
    NewProfile.Shells = InShells;
    NewProfile.Spread = InSpread;
    NewProfile.Interval = InInterval;
    NewProfile.Delay = InDelay;
    FSProfiles.AddItem(NewProfile);
}

function bool FindFSProfile(string StrikeType, out FSProfile OutProfile)
{
    local int i;

    for (i = 0; i < FSProfiles.Length; i++)
    {
        if (FSProfiles[i].StrikeType ~= StrikeType)
        {
            OutProfile = FSProfiles[i];
            return true;
        }
    }
    return false;
}

function bool IsValidFSType(string StrikeType)
{
    switch (StrikeType)
    {
        case "MORTAR":
        case "ARTILLERY":
        case "AIRBURST":
        case "ROCKET":
        case "WP":
        case "MIXED":
        case "NAPALM":
        case "CANBERRA":
        case "SPOOKY":
            return true;
    }
    return false;
}

function string FSDisplayName(string StrikeType)
{
    switch (StrikeType)
    {
        case "MORTAR":    return "mortar barrage";
        case "ARTILLERY": return "artillery barrage";
        case "AIRBURST":  return "airburst artillery barrage";
        case "ROCKET":    return "rocket barrage";
        case "WP":        return "white phosphorus barrage";
        case "MIXED":     return "mixed barrage";
        case "NAPALM":    return "napalm strike";
        case "CANBERRA":  return "bombing run";
        case "SPOOKY":    return "AC-47 gunship strike";
    }
    return StrikeType;
}

function class<ROArtilleryShell> GetFSShellClass(string StrikeType)
{
    switch (StrikeType)
    {
        case "MORTAR":    return class'ROMortarShell';
        case "ARTILLERY": return class'ROArtilleryShell';
        case "AIRBURST":  return class'ROArtilleryShellAirburst';
        case "ROCKET":    return class'RORocketShell';
        case "WP":        return class'ROMortarShellWP';
    }
    return None;
}

// Every shell a barrage type fires. MIXED is the NLF barrage: each shell is picked at random from heavy artillery,
// rockets, mortars and white phosphorus (what ROArtillerySpawner gives the NLF)
function bool GetFSShellClasses(string StrikeType, out array<class<ROArtilleryShell> > Classes)
{
    Classes.Length = 0;

    if (StrikeType == "MIXED")
    {
        Classes.AddItem(class'ROArtilleryShell');
        Classes.AddItem(class'RORocketShell');
        Classes.AddItem(class'ROMortarShell');
        Classes.AddItem(class'ROMortarShellWP');
        return true;
    }

    if (GetFSShellClass(StrikeType) == None)
        return false;

    Classes.AddItem(GetFSShellClass(StrikeType));
    return true;
}

function DummyActor FindDummyActor(PlayerController PC)
{
    local DummyActor DA;

    foreach DummyActors(DA)
    {
        if (DA.Owner == PC)
            return DA;
    }
    return None;
}

// Shows guidance on the player's screen: short guidance in the chat and the mini console, long guidance in the large
// console (see DummyActor.ShowHelp). Prompt lines are separated by "|". Also bound to the other mutators' help output.
// Returns false when the player has no DummyActor to show it with.
function bool ShowHelpToPlayer(PlayerController PC, string Prompt, string Prefix)
{
    local DummyActor DA;

    DA = FindDummyActor(PC);
    if (DA == None)
        return false;

    // Long help goes in pieces: on a server one call can only carry so much, and a longer one never arrives
    while (Len(Prompt) > HELP_PART_CHARS)
    {
        DA.ClientAddHelpPart(Left(Prompt, HELP_PART_CHARS));
        Prompt = Mid(Prompt, HELP_PART_CHARS);
    }
    DA.ClientShowHelp(Prompt, Prefix, "", "");
    return true;
}

// A command was typed wrongly: say why in the chat and put the command back in the mini console to edit
function ArgError(PlayerController Caller, string Message)
{
    if (!ShowHelpToPlayer(Caller, "[CMenu] "$Message, "mutate "$CurrentMutateString))
        PrivateMessage(Caller, "[CMenu] "$Message);
}

function FireSupportHelp(PlayerController PC)
{
    local string Help;

    Help = "[CMenu] Fire support: mutate firesupport --type <type> --grid <grid>   (short: -t -g)";
    Help = Help$"|Types: Mortar, Artillery, Airburst, Rocket, WP, Mixed (random mix of artillery, rocket, mortar and WP shells), Napalm, Canberra, Spooky";
    Help = Help$"|Target: --grid E 5 kp 5 (or E5) for a grid square; --mark (-m) for your mark";
    Help = Help$"|Marks: with --mark a squad leader uses their own squad mark and the commander uses the mark selected on their map; anyone else uses the team's";
    Help = Help$"|    --mark SL3 (or --SL 3, -l 3) picks squad 3's mark, --mark CMD the commander's. Squad leaders can only pick their own squad, admins and the commander any";
    Help = Help$"|Napalm/Canberra heading: --direction -b <N, NE, ESE, ... or a 0-360 bearing> = the way the aircraft flies, e.g. --direction SW or -b 225";
    Help = Help$"|--delay -d <10-300 seconds> waits that long before the first strike (all types)";
    Help = Help$"|Barrages (mortar/artillery/airburst/rocket/wp/mixed): --salvos -s, --shells -n, --spread -r (meters), --interval -i = seconds between salvos. Admins can add --persist -p to save them as the new profile";
    Help = Help$"|Napalm/Canberra/Spooky: --salvos -s <1-10> repeats the strike that many times in all, --interval -i <1-300 seconds> is the time between each strike after the first (30 if left out)";
    Help = Help$"|--suppress -q skips the server-wide announcement for this call";
    Help = Help$"|--look -k targets the spot you are looking at (a spectator's camera too). Spectators, and admins calling for the other team, add --team north or --team south";
    Help = Help$"|mutate cancelfiresupport stops your team's fire support (barrages, shells in the air, aircraft and strikes still waiting). Admins can add --all (-a) to stop every team's";
    Help = Help$"|Admins: strikes can land inside no-artillery zones, including outside the combat area, and ignore the player cooldown";

    if (!ShowHelpToPlayer(PC, Help, "mutate firesupport "))
        PrivateMessage(PC, Repl(Help, "|", " "));
}

// Resolves which arty mark a "--mark [selector]" / "--SL [n]" call refers to. Selector is "", "SL", "SL<n>" (n = 1-10) or "CMD".
// "" means the caller's own mark: a squad leader's squad mark, the commander's selected mark, or the team's saved mark for anyone else.
function bool ResolveMarkTarget(PlayerController Caller, bool bAdmin, ROTeamInfo ROTI, string Selector, out vector Target, out vector2D Dir, out string Where)
{
    local ROPlayerReplicationInfo ROPRI;
    local bool bCommander, bSquadLeader, bOwnSquad;
    local int Idx, SquadNum;
    local string Sel;
    local vector Mark;

    ROPRI = ROPlayerReplicationInfo(Caller.PlayerReplicationInfo);
    bCommander = ROPRI != None && ROPRI.RoleInfo != None && ROPRI.RoleInfo.bIsTeamLeader;
    bSquadLeader = ROPRI != None && ROPRI.bIsSquadLeader;

    Sel = Caps(Repl(Selector, " ", ""));
    Idx = -1;

    if (Sel == "")
    {
        if (bCommander)
        {
            // The mark selected on the commander's map; falls back to the team's saved one
            if (ROTI.SelectedArtyIndex < `MAX_ARTY_TARGETS)
                Idx = ROTI.SelectedArtyIndex;
            else
                Idx = `MAX_SQUADS;
            if (!ROTI.GetArtyRequestValid(Idx))
                Idx = -1;
        }
        else if (bSquadLeader)
        {
            Idx = ROPRI.SquadIndex;
            if (Idx < 0 || Idx >= `MAX_SQUADS || !ROTI.GetArtyRequestValid(Idx))
            {
                ArgError(Caller, "Your squad has no arty mark. Mark one with the binoculars or map, or specify a grid.");
                return false;
            }
        }

        if (Idx == -1)
        {
            Mark = ROTI.SavedArtilleryCoords;
            if (Mark == vect(-999999.0,-999999.0,-999999.0) || Mark == vect(0,0,0))
            {
                ArgError(Caller, "No arty position is marked for your team. Mark one or specify a grid.");
                return false;
            }
            Target = Mark;
            Dir = ROTI.SavedStrikeDirection;
            Where = "the marked position";
            return true;
        }
    }
    else if (Sel == "CMD" || Sel == "CO" || Sel == "COMMANDER")
    {
        if (!bAdmin && !bCommander)
        {
            PrivateMessage(Caller, "[CMenu] Only admins and the commander can use the commander's mark.");
            return false;
        }
        Idx = `MAX_SQUADS;
    }
    else if (Left(Sel, 2) == "SL")
    {
        SquadNum = (Len(Sel) > 2) ? int(Mid(Sel, 2)) : ROPRI.SquadIndex + 1;
        if ((Len(Sel) > 2 && !IsNumeric(Mid(Sel, 2))) || SquadNum < 1 || SquadNum > `MAX_SQUADS)
        {
            ArgError(Caller, "Squad marks are SL1 to SL"$`MAX_SQUADS$" (--SL alone is your own squad).");
            return false;
        }
        Idx = SquadNum - 1;

        bOwnSquad = bSquadLeader && ROPRI.SquadIndex == Idx;
        if (!bAdmin && !bCommander && !bOwnSquad)
        {
            PrivateMessage(Caller, "[CMenu] You can only use your own squad's mark as a squad leader.");
            return false;
        }
    }
    else
    {
        ArgError(Caller, "Unknown mark '"$Selector$"'. Use SL1-SL"$`MAX_SQUADS$" or CMD, or leave it out for your own.");
        return false;
    }

    if (!ROTI.GetArtyRequestValid(Idx))
    {
        PrivateMessage(Caller, "[CMenu] "$MarkLabel(Idx)$" has no arty mark set.");
        return false;
    }

    Mark = ROTI.GetArtyRequestVector(Idx);
    if (Mark == vect(-999999.0,-999999.0,-999999.0) || Mark == vect(0,0,0))
    {
        PrivateMessage(Caller, "[CMenu] "$MarkLabel(Idx)$" has no arty mark set.");
        return false;
    }

    Target = Mark;
    // Only the commander's mark comes with a strike direction
    if (Idx == `MAX_SQUADS || Idx == ROTI.SelectedArtyIndex)
        Dir = ROTI.SavedStrikeDirection;
    Where = MarkLabel(Idx)$"'s mark";
    return true;
}

function string MarkLabel(int Idx)
{
    if (Idx == `MAX_SQUADS)
        return "The commander";
    return "Squad "$(Idx + 1);
}

// A tenth-of-a-unit count as text: 125 -> "12.5", 120 -> "12"
function string TenthsText(int Tenths)
{
    if (Tenths % 10 == 0)
        return string(Tenths / 10);
    return (Tenths / 10)$"."$(Tenths % 10);
}

// 50 unreal units = 1 meter
function string UUToMetersText(int UU)
{
    return TenthsText(Round(UU / 5.0));
}

// Digits with at most one decimal point, e.g. "12", "12.5"
function bool IsDecimal(string S)
{
    local int i, Dots;

    if (Len(S) == 0)
        return false;

    for (i = 0; i < Len(S); i++)
    {
        if (Mid(S, i, 1) == ".")
        {
            Dots++;
            if (Dots > 1)
                return false;
        }
        else if (InStr("0123456789", Mid(S, i, 1)) == -1)
            return false;
    }
    return Len(S) > Dots;
}

// Compass point (N, NE, ESE, ...) or a 0-360 bearing to degrees clockwise from north
function bool ParseBearing(string Text, out float Bearing)
{
    local string T;

    T = Caps(Repl(Text, " ", ""));
    switch (T)
    {
        case "N":   case "NORTH":      Bearing = 0.0;   return true;
        case "NNE":                    Bearing = 22.5;  return true;
        case "NE":  case "NORTHEAST":  Bearing = 45.0;  return true;
        case "ENE":                    Bearing = 67.5;  return true;
        case "E":   case "EAST":       Bearing = 90.0;  return true;
        case "ESE":                    Bearing = 112.5; return true;
        case "SE":  case "SOUTHEAST":  Bearing = 135.0; return true;
        case "SSE":                    Bearing = 157.5; return true;
        case "S":   case "SOUTH":      Bearing = 180.0; return true;
        case "SSW":                    Bearing = 202.5; return true;
        case "SW":  case "SOUTHWEST":  Bearing = 225.0; return true;
        case "WSW":                    Bearing = 247.5; return true;
        case "W":   case "WEST":       Bearing = 270.0; return true;
        case "WNW":                    Bearing = 292.5; return true;
        case "NW":  case "NORTHWEST":  Bearing = 315.0; return true;
        case "NNW":                    Bearing = 337.5; return true;
    }

    if (!IsDecimal(T))
        return false;

    Bearing = float(T);
    if (Bearing > 360.0)
        return false;
    if (Bearing == 360.0)
        Bearing = 0.0;
    return true;
}

// Where an aircraft must start to fly over Target on the given bearing (north = +X, east = +Y, matching the map grid):
// straight back along the flight path to the edge of the playable area plus the aircraft's usual spawn buffer
function bool GetDirectedSpawnLoc(vector Target, float Bearing, float HeightOffset, class<ROSupportAircraft> AircraftClass, out vector SpawnLoc)
{
    local array<actor> AllMapBounds;
    local float WorldMinX, WorldMinY, WorldMaxX, WorldMaxY, Buffer, Rad, BackX, BackY, DistX, DistY, Dist;

    if (!FindActorsOfClass(class'ROVolumeMapBounds', AllMapBounds)
        || !ROVolumeMapBounds(AllMapBounds[0]).GetBounds(WorldMinX, WorldMinY, WorldMaxX, WorldMaxY))
        return false;

    // A target outside the playable area still needs a run-in that starts beyond it
    WorldMinX = FMin(WorldMinX, Target.X);
    WorldMaxX = FMax(WorldMaxX, Target.X);
    WorldMinY = FMin(WorldMinY, Target.Y);
    WorldMaxY = FMax(WorldMaxY, Target.Y);

    Buffer = AircraftClass.static.GetWorldEdgeSpawnBuffer();
    Rad = Bearing * DegToRad;
    BackX = -Cos(Rad);
    BackY = -Sin(Rad);

    Dist = 10000000.0;
    if (Abs(BackX) > 0.0001)
    {
        DistX = ((BackX > 0 ? WorldMaxX + Buffer : WorldMinX - Buffer) - Target.X) / BackX;
        Dist = FMin(Dist, DistX);
    }
    if (Abs(BackY) > 0.0001)
    {
        DistY = ((BackY > 0 ? WorldMaxY + Buffer : WorldMinY - Buffer) - Target.Y) / BackY;
        Dist = FMin(Dist, DistY);
    }

    if (Dist <= 0.0 || Dist >= 10000000.0)
        return false;

    SpawnLoc.X = Target.X + BackX * Dist;
    SpawnLoc.Y = Target.Y + BackY * Dist;
    SpawnLoc.Z = AllMapBounds[0].Location.Z + HeightOffset;
    return true;
}

// Applies --salvos/-s, --shells/-n, --spread/-r and --interval/-i (and any --delay already put in the profile) on top of the strike type's profile for this
// call, and with --persist/-p (admins only, it rewrites the server's saved profile) stores the result as the saved profile. Returns false (after telling
// the caller) if the call must stop. Aircraft have no profile: their --salvos and --interval are read by ParseAircraftRepeat.
function bool ApplyProfileOverrides(PlayerController Caller, bool bAdmin, bool bShellType, string StrikeType, array<string> Tokens, out FSProfile Profile)
{
    local bool bSalvos, bShells, bSpread, bInterval, bPersist;
    local string Value;
    local int i;

    bSalvos = class'CmdOptions'.static.Has(Tokens, "salvos", "s");
    bShells = class'CmdOptions'.static.Has(Tokens, "shells", "n");
    bSpread = class'CmdOptions'.static.Has(Tokens, "spread", "r");
    bInterval = class'CmdOptions'.static.Has(Tokens, "interval", "i");
    bPersist = class'CmdOptions'.static.Has(Tokens, "persist", "p");

    if (!(bSalvos || bShells || bSpread || bInterval || bPersist))
        return true;

    if (!bShellType)
    {
        if (bShells || bSpread || bPersist)
        {
            PrivateMessage(Caller, "[CMenu] Shells, spread and persist only apply to mortar, artillery, airburst, rocket, wp and mixed.");
            return false;
        }
        return true;
    }
    if (bPersist && !bAdmin)
    {
        PrivateMessage(Caller, "[CMenu] Only admins can save a fire support profile with --persist.");
        return false;
    }

    if (bSalvos)
    {
        Value = class'CmdOptions'.static.Get(Tokens, "salvos", "s");
        if (!IsNumeric(Value)) { ArgError(Caller, "--salvos must be a whole number (1-20)"); return false; }
        Profile.Salvos = Clamp(int(Value), 1, 20);
    }
    if (bShells)
    {
        Value = class'CmdOptions'.static.Get(Tokens, "shells", "n");
        if (!IsNumeric(Value)) { ArgError(Caller, "--shells must be a whole number (1-100)"); return false; }
        Profile.Shells = Clamp(int(Value), 1, 100);
    }
    if (bSpread)
    {
        Value = class'CmdOptions'.static.Get(Tokens, "spread", "r");
        if (!IsDecimal(Value)) { ArgError(Caller, "--spread must be a number of meters (0-200)"); return false; }
        Profile.Spread = Clamp(Round(float(Value) * 50.0), 0, 10000);
    }
    if (bInterval)
    {
        Value = class'CmdOptions'.static.Get(Tokens, "interval", "i");
        if (!IsNumeric(Value)) { ArgError(Caller, "--interval must be a whole number of seconds (1-120)"); return false; }
        Profile.Interval = Clamp(int(Value), 1, 120);
    }

    if (bPersist)
    {
        for (i = 0; i < FSProfiles.Length; i++)
        {
            if (FSProfiles[i].StrikeType ~= StrikeType)
            {
                FSProfiles[i] = Profile;
                SaveConfig();
                PrivateMessage(Caller, "[CMenu] Saved "$StrikeType$" profile: "$Profile.Salvos$" salvos, "$Profile.Shells$" shells, spread "$UUToMetersText(Profile.Spread)$"m, interval "$Profile.Interval$"s, delay "$Profile.Delay$"s");
                break;
            }
        }
    }

    return true;
}

// Napalm, Canberra and gunship runs can be repeated: --salvos/-s is how many strikes in all (1-10) and --interval/-i the
// seconds between each strike after the first (1-300, 30 when only --salvos is given)
function bool ParseAircraftRepeat(PlayerController Caller, array<string> Tokens, out int Strikes, out int RepeatInterval)
{
    local string Value;
    local bool bInterval;

    Strikes = 1;
    RepeatInterval = 0;

    if (class'CmdOptions'.static.Has(Tokens, "salvos", "s"))
    {
        Value = class'CmdOptions'.static.Get(Tokens, "salvos", "s");
        if (!IsNumeric(Value))
        {
            ArgError(Caller, "--salvos must be a whole number of strikes (1-10)");
            return false;
        }
        Strikes = Clamp(int(Value), 1, 10);
    }

    bInterval = class'CmdOptions'.static.Has(Tokens, "interval", "i");
    if (bInterval)
    {
        Value = class'CmdOptions'.static.Get(Tokens, "interval", "i");
        if (!IsNumeric(Value))
        {
            ArgError(Caller, "--interval must be a whole number of seconds (1-300)");
            return false;
        }
        RepeatInterval = Clamp(int(Value), 1, 300);
        if (Strikes == 1)
            PrivateMessage(Caller, "[CMenu] --interval only matters with --salvos 2 or more, so this is a single strike.");
    }
    else if (Strikes > 1)
    {
        RepeatInterval = 30;
    }

    return true;
}

// The caller as the owner of a strike, when it is for their own team. Its damage is then the caller's, so the game's
// friendly fire rules apply to it as to any weapon: the server's friendly fire setting (and Realism Match's, which turns
// it off in the briefing and on at LIVE) decides whether it hurts the caller's team, and the caller is always hurt by it.
// A spectator, or an admin calling for the other team, has no team of their own on the strike, so it is started without
// an owner (no kill credit, and nothing in the commander's ability tracking).
function Actor StrikeOwner(PlayerController Caller, int Team)
{
    if (Caller != None && Caller.GetTeamNum() == Team)
        return Caller;
    return None;
}

// Which team a call is for: the caller's own, or --team north / south. Spectators have no team, so they must say which one.
// Admins can call for either team. Returns false (after telling the caller) when the call has to stop.
function bool ResolveStrikeTeam(PlayerController Caller, bool bAdmin, array<string> Tokens, out int Team)
{
    local string Text;
    local int Parsed, Own;

    Own = Caller.GetTeamNum();
    Team = Own;

    if (class'CmdOptions'.static.Has(Tokens, "team"))
    {
        Text = class'CmdOptions'.static.Get(Tokens, "team");
        Parsed = class'CmdOptions'.static.ParseTeam(Text);
        if (Parsed != `AXIS_TEAM_INDEX && Parsed != `ALLIES_TEAM_INDEX)
        {
            ArgError(Caller, "--team must be north or south");
            return false;
        }
        if (Own == `AXIS_TEAM_INDEX || Own == `ALLIES_TEAM_INDEX)
        {
            if (Parsed != Own && !bAdmin)
            {
                PrivateMessage(Caller, "[CMenu] Only admins can use fire support for the other team.");
                return false;
            }
        }
        Team = Parsed;
        return true;
    }

    if (Own != `AXIS_TEAM_INDEX && Own != `ALLIES_TEAM_INDEX)
    {
        PrivateMessage(Caller, "[CMenu] Spectators pick a side: add --team north or --team south.");
        return false;
    }
    return true;
}

// Where the caller is looking: the spot their view line first hits on the ground or a building. Their own game's answer
// when there is one (see AskClientForLook), otherwise the server's view of them (right for a player, not a spectator).
function bool GetLookTarget(PlayerController Caller, out vector Target)
{
    local vector ViewLoc, HitLoc, HitNormal;
    local rotator ViewRot;
    local Actor Hit;

    if (LookCaller == Caller)
    {
        Target = LookFromClient;
        return bLookFromClientHit;
    }

    Caller.GetPlayerViewPoint(ViewLoc, ViewRot);
    Hit = Trace(HitLoc, HitNormal, ViewLoc + vector(ViewRot) * 100000.0, ViewLoc, false);
    if (Hit == None)
        return false;

    Target = HitLoc;
    return true;
}

// ArgText is "<type> <grid | MARK>"; Tokens is the whole command, searched for the barrage setting options
function FireSupportCommand(PlayerController Caller, string ArgText, array<string> Tokens)
{
    local array<string> Args;
    local bool bAdmin, bUseMark, bShellType, bDirection, bSuppress, bLook;
    local array<class<ROArtilleryShell> > ShellClasses;
    local string StrikeType, GridText, Where, DirText, Value;
    local int Team, i, FirstDelay, Strikes, RepeatInterval;
    local float Remaining, Bearing;
    local vector Target;
    local vector2D StrikeDir;
    local ROTeamInfo ROTI;
    local ROGameInfo ROGI;
    local FSProfile Profile;
    local bool bFired;

    // --look: first ask the caller's game where they are looking (the command runs again with the answer)
    if (class'CmdOptions'.static.Has(Tokens, "look", "k") && AskClientForLook(Caller))
        return;

    Args = SplitString("FIRESUPPORT "$ArgText, " ", true);

    bAdmin = IsAuthorized(Caller);
    if (!bAdmin && !bFSPlayersCanCall)
    {
        PrivateMessage(Caller, "[CMenu] Fire support is not enabled for players.");
        return;
    }

    if (Args.Length < 2)
    {
        FireSupportHelp(Caller);
        return;
    }

    StrikeType = Caps(Args[1]);
    if (!IsValidFSType(StrikeType))
    {
        FireSupportHelp(Caller);
        return;
    }

    bShellType = GetFSShellClasses(StrikeType, ShellClasses);
    if (bShellType && !FindFSProfile(StrikeType, Profile))
    {
        PrivateMessage(Caller, "[CMenu] No fire support profile configured for "$StrikeType$".");
        return;
    }

    bSuppress = class'CmdOptions'.static.Has(Tokens, "suppress", "q");

    bDirection = class'CmdOptions'.static.Has(Tokens, "direction", "b") || class'CmdOptions'.static.Has(Tokens, "dir");
    if (bDirection)
    {
        if (StrikeType != "NAPALM" && StrikeType != "CANBERRA")
        {
            PrivateMessage(Caller, "[CMenu] --direction only applies to napalm and canberra.");
            return;
        }

        DirText = class'CmdOptions'.static.Get(Tokens, "direction", "b");
        if (DirText == "")
            DirText = class'CmdOptions'.static.Get(Tokens, "dir");
        if (!ParseBearing(DirText, Bearing))
        {
            ArgError(Caller, "--direction must be a compass point (N, NE, ESE, ...) or a bearing from 0 to 360, e.g. --direction SW or -b 225");
            return;
        }
    }

    // First strike delay: barrages hold their first salvo back, aircraft wait before taking off
    if (class'CmdOptions'.static.Has(Tokens, "delay", "d"))
    {
        Value = class'CmdOptions'.static.Get(Tokens, "delay", "d");
        if (!IsNumeric(Value))
        {
            ArgError(Caller, "--delay must be a whole number of seconds (10-300)");
            return;
        }

        FirstDelay = Clamp(int(Value), 10, 300);
        if (FirstDelay != int(Value))
            PrivateMessage(Caller, "[CMenu] The first strike delay is between 10 and 300 seconds, using "$FirstDelay$".");
        if (bShellType)
            Profile.Delay = FirstDelay;
    }

    if (!ApplyProfileOverrides(Caller, bAdmin, bShellType, StrikeType, Tokens, Profile))
        return;

    Strikes = 1;
    if (!bShellType && !ParseAircraftRepeat(Caller, Tokens, Strikes, RepeatInterval))
        return;

    if (!ResolveStrikeTeam(Caller, bAdmin, Tokens, Team))
        return;

    // Fire support does not wait for a round: it works between rounds, in the briefing and for spectators
    ROGI = ROGameInfo(WorldInfo.Game);
    ROTI = ROTeamInfo(WorldInfo.GRI.Teams[Team]);
    if (ROTI == None || ROGI == None || ROPlayerController(Caller) == None)
    {
        PrivateMessage(Caller, "[CMenu] Fire support is not available right now.");
        return;
    }

    if (!bAdmin && WorldInfo.TimeSeconds < FSNextCallTime[Team])
    {
        Remaining = FSNextCallTime[Team] - WorldInfo.TimeSeconds;
        PrivateMessage(Caller, "[CMenu] Fire support is on cooldown for "$int(Remaining + 0.99)$" more seconds.");
        return;
    }

    for (i = 2; i < Args.Length; i++)
    {
        if (GridText == "")
            GridText = Args[i];
        else
            GridText = GridText$" "$Args[i];
    }

    bLook = class'CmdOptions'.static.Has(Tokens, "look", "k");
    bUseMark = !bLook && (GridText == "" || IsMarkSelector(GridText));
    if (bLook)
    {
        if (!GetLookTarget(Caller, Target))
        {
            PrivateMessage(Caller, "[CMenu] There is nothing in view to target. Look at the ground, or give a grid.");
            return;
        }
        Where = "the spot "$Caller.PlayerReplicationInfo.PlayerName$" is looking at";
    }
    else if (bUseMark)
    {
        if (!ResolveMarkTarget(Caller, bAdmin, ROTI, MarkSelectorText(GridText), Target, StrikeDir, Where))
            return;
    }
    else
    {
        if (!GridToWorldLocation(GridText, Target))
        {
            ArgError(Caller, "Invalid grid. Use a letter A-J and number 1-10, e.g. E 5 kp 5");
            return;
        }
        Where = "grid "$Caps(GridText);
    }

    if (!bAdmin && IsInNoArtyVolume(Target))
    {
        PrivateMessage(Caller, "[CMenu] That location is protected from fire support.");
        return;
    }

    // Admin strikes ignore the no-artillery zones, which also fence off the area outside the combat area
    if (bShellType)
    {
        bFired = SpawnShellStrike(Caller, StrikeType, Target, Profile, Team);
        RegisterFSStrike(Caller, Team, Profile.Delay + (Profile.Salvos * (Profile.Interval + Profile.Shells)) + 30.0);
    }
    else
    {
        if (FirstDelay > 0)
        {
            QueueAircraftStrike(Caller, StrikeType, Target, StrikeDir, bDirection, Bearing, bAdmin, FirstDelay, Team);
            bFired = (ROPlayerController(Caller) != None);
        }
        else
        {
            bFired = LaunchAircraftStrike(Caller, StrikeType, Target, StrikeDir, bDirection, Bearing, bAdmin, Team);
        }

        // Every strike after the first waits its turn behind the first strike delay
        if (bFired)
        {
            for (i = 1; i < Strikes; i++)
                QueueAircraftStrike(Caller, StrikeType, Target, StrikeDir, bDirection, Bearing, bAdmin, FirstDelay + i * RepeatInterval, Team);
        }
        RegisterFSStrike(Caller, Team, 120.0 + FirstDelay + (Strikes - 1) * RepeatInterval + (StrikeType == "SPOOKY" ? FSGunshipDuration : 0));
    }

    if (!bFired)
    {
        PrivateMessage(Caller, "[CMenu] Fire support failed to spawn.");
        return;
    }

    if (!bAdmin)
        FSNextCallTime[Team] = WorldInfo.TimeSeconds + FSPlayerCooldown;

    if (bDirection)
        Where = Where$", flying on a heading of "$TenthsText(Round(Bearing * 10.0))$" degrees";
    if (FirstDelay > 0)
        Where = Where$", first strike in "$FirstDelay$" seconds";
    if (Strikes > 1)
        Where = Where$", "$Strikes$" strikes "$RepeatInterval$" seconds apart";

    if (Caller.GetTeamNum() != Team)
    {
        if (Team == `AXIS_TEAM_INDEX)
            Where = Where$" for the North";
        else
            Where = Where$" for the South";
    }

    if (!bFSSilent && !bSuppress)
        WorldInfo.Game.Broadcast(self, "[CMenu] "$Caller.PlayerReplicationInfo.PlayerName$" called in a "$FSDisplayName(StrikeType)$" at "$Where);
    else
        PrivateMessage(Caller, "[CMenu] Called in a "$FSDisplayName(StrikeType)$" at "$Where);
}

// Puts a strike on the map of the team it is for, or of both teams when a spectator called it. The game draws the target
// (with the salvos left and the heading) and the aircraft from the team's info, so this fills it in the way a commander's
// call does, and UpdateFSMap keeps it up to date and clears it when the strike is over.
function ShowOnMap(Actor Strike, int Team, PlayerController Caller, vector Target, vector2D Dir)
{
    local FSMapStrike Entry;
    local int Own;

    Own = 255;
    if (Caller != None)
        Own = Caller.GetTeamNum();

    Entry.Strike = Strike;
    Entry.Team = Team;
    Entry.bBothTeams = (Own != `AXIS_TEAM_INDEX && Own != `ALLIES_TEAM_INDEX);
    Entry.Target = Target;
    Entry.Dir = Dir;
    FSMapStrikes.AddItem(Entry);

    if (!IsTimerActive('UpdateFSMap'))
        SetTimer(1.0, true, 'UpdateFSMap');
    UpdateFSMap();
}

function bool IsNoStrikeLocation(vector V)
{
    return V == vect(-999999.0,-999999.0,-999999.0);
}

// Takes a strike off a team's map, unless the commander's own strike has taken the spot
function ClearMapFor(FSMapStrike Entry, int T)
{
    local ROTeamInfo ROTI;

    ROTI = ROTeamInfo(WorldInfo.GRI.Teams[T]);
    if (ROTI == None)
        return;

    if (ROTI.ArtyStrikeLocation == FSMapShown[T] && !IsNoStrikeLocation(FSMapShown[T]))
    {
        ROTI.ArtyStrikeLocation = vect(-999999.0,-999999.0,-999999.0);
        ROTI.StrikeDirection = vect2D(0,0);
        FSMapShown[T] = ROTI.ArtyStrikeLocation;
    }

    if (ROSupportAircraft(Entry.Strike) != None)
    {
        if (ROTI.ActiveSupportAircraft == ROSupportAircraft(Entry.Strike))
        {
            ROTI.ActiveSupportAircraft = ROTI.SecondarySupportAircraft;
            ROTI.SecondarySupportAircraft = None;
        }
        else if (ROTI.SecondarySupportAircraft == ROSupportAircraft(Entry.Strike))
            ROTI.SecondarySupportAircraft = None;
    }
}

function ApplyMapFor(FSMapStrike Entry, int T)
{
    local ROTeamInfo ROTI;
    local ROArtillerySpawner Spawner;
    local ROSupportAircraft Aircraft;

    ROTI = ROTeamInfo(WorldInfo.GRI.Teams[T]);
    if (ROTI == None)
        return;

    // The spot is free, or it is the one this mod put there; a commander's own strike is left alone
    if (IsNoStrikeLocation(ROTI.ArtyStrikeLocation) || ROTI.ArtyStrikeLocation == FSMapShown[T])
    {
        ROTI.ArtyStrikeLocation = Entry.Target;
        ROTI.StrikeDirection = Entry.Dir;
        FSMapShown[T] = Entry.Target;

        Spawner = ROArtillerySpawner(Entry.Strike);
        if (Spawner != None)
            ROTI.RemainingSalvos = Max(Spawner.SalvoAmount - Spawner.SalvoCounter, 0) + 1;
    }

    // Aircraft started without an owner are not tracked by the game, so show them here
    Aircraft = ROSupportAircraft(Entry.Strike);
    if (Aircraft != None && Aircraft.bNoGameTracking && ROTI.ActiveSupportAircraft != Aircraft && ROTI.SecondarySupportAircraft != Aircraft)
    {
        if (ROTI.ActiveSupportAircraft == None || ROTI.ActiveSupportAircraft.bDeleteMe)
            ROTI.ActiveSupportAircraft = Aircraft;
        else if (ROTI.SecondarySupportAircraft == None)
            ROTI.SecondarySupportAircraft = Aircraft;
    }
}

function UpdateFSMap()
{
    local int i, t;

    for (i = FSMapStrikes.Length - 1; i >= 0; i--)
    {
        if (FSMapStrikes[i].Strike == None || FSMapStrikes[i].Strike.bDeleteMe)
        {
            for (t = 0; t < 2; t++)
            {
                if (FSMapStrikes[i].bBothTeams || FSMapStrikes[i].Team == t)
                    ClearMapFor(FSMapStrikes[i], t);
            }
            FSMapStrikes.Remove(i, 1);
        }
    }

    for (i = 0; i < FSMapStrikes.Length; i++)
    {
        for (t = 0; t < 2; t++)
        {
            if (FSMapStrikes[i].bBothTeams || FSMapStrikes[i].Team == t)
                ApplyMapFor(FSMapStrikes[i], t);
        }
    }

    if (FSMapStrikes.Length == 0)
        ClearTimer('UpdateFSMap');
}

// Remembers a strike so CancelFireSupport can stop it
function TrackFSStrike(Actor Strike, int Team)
{
    local FSTrackedStrike Entry;
    local int i;

    for (i = FSTrackedStrikes.Length - 1; i >= 0; i--)
    {
        if (FSTrackedStrikes[i].Strike == None || FSTrackedStrikes[i].Strike.bDeleteMe)
            FSTrackedStrikes.Remove(i, 1);
    }

    Entry.Strike = Strike;
    Entry.Team = Team;
    FSTrackedStrikes.AddItem(Entry);
}

// Stops this mod's fire support: the barrages and shells already in the air, the aircraft and the strikes still waiting
// for their delay. Only one team's, or every team's with bAll. Returns how many strikes were stopped.
function int CancelFireSupport(int Team, bool bAll)
{
    local int i, Count;
    local ROArtillerySpawner Spawner;
    local ROSupportAircraft Aircraft;
    local ROArtilleryShell Shell;
    local Actor Strike;

    for (i = FSPendingStrikes.Length - 1; i >= 0; i--)
    {
        if (bAll || FSPendingStrikes[i].Caller == None || FSPendingStrikes[i].Team == Team)
        {
            FSPendingStrikes.Remove(i, 1);
            Count++;
        }
    }
    if (FSPendingStrikes.Length == 0)
        ClearTimer('ProcessPendingStrikes');

    for (i = FSTrackedStrikes.Length - 1; i >= 0; i--)
    {
        Strike = FSTrackedStrikes[i].Strike;
        if (Strike == None || Strike.bDeleteMe)
        {
            FSTrackedStrikes.Remove(i, 1);
            continue;
        }
        if (!bAll && FSTrackedStrikes[i].Team != Team)
            continue;

        Spawner = ROArtillerySpawner(Strike);
        if (Spawner != None)
        {
            foreach DynamicActors(class'ROArtilleryShell', Shell)
            {
                if (Shell.MyArtySpawner == Spawner)
                    Shell.Destroy();
            }
            if (Spawner.AvoidMarker != None)
                Spawner.AvoidMarker.Destroy();
            Spawner.Destroy();
        }
        else
        {
            Aircraft = ROSupportAircraft(Strike);
            if (Aircraft != None)
            {
                // Not refunded: the commander's own ability timers are not ours to change
                Aircraft.CallOffStrike(false);
                Aircraft.Destroy();
            }
        }

        FSTrackedStrikes.Remove(i, 1);
        Count++;
    }

    for (i = FSActiveStrikes.Length - 1; i >= 0; i--)
    {
        if (bAll || FSActiveStrikes[i].Team == Team)
            FSActiveStrikes.Remove(i, 1);
    }

    UpdateFSMap();
    return Count;
}

// mutate cancelfiresupport: stops your team's fire support. With --all (-a, admins only) stops every team's.
function CancelFireSupportCommand(PlayerController Caller, array<string> Tokens)
{
    local bool bAdmin, bAll;
    local int Team, Count;
    local string Who;

    bAdmin = IsAuthorized(Caller);
    if (!bAdmin && !bFSPlayersCanCall)
    {
        PrivateMessage(Caller, "[CMenu] Fire support is not enabled for players.");
        return;
    }

    bAll = class'CmdOptions'.static.Has(Tokens, "all", "a");
    if (bAll && !bAdmin)
    {
        PrivateMessage(Caller, "[CMenu] Only admins can cancel every team's fire support.");
        return;
    }

    if (!bAll && !ResolveStrikeTeam(Caller, bAdmin, Tokens, Team))
        return;

    Count = CancelFireSupport(Team, bAll);
    if (Count == 0)
    {
        PrivateMessage(Caller, bAll ? "[CMenu] There is no fire support in progress." : "[CMenu] Your team has no fire support in progress.");
        return;
    }

    Who = bAll ? "every team's" : "their team's";
    if (!bFSSilent)
        WorldInfo.Game.Broadcast(self, "[CMenu] "$Caller.PlayerReplicationInfo.PlayerName$" cancelled "$Who$" fire support ("$Count$" stopped)");
    else
        PrivateMessage(Caller, "[CMenu] Cancelled "$Who$" fire support ("$Count$" stopped)");
}

function bool SpawnShellStrike(PlayerController Caller, string StrikeType, vector Target, FSProfile Profile, int Team)
{
    local ROArtillerySpawner Spawner;
    local array<class<ROArtilleryShell> > ShellClasses;
    local vector SpawnLoc, MyGravity;
    local int i;

    if (!GetFSShellClasses(StrikeType, ShellClasses))
        return false;

    MyGravity.Z = WorldInfo.WorldGravityZ;

    SpawnLoc = Target;
    SpawnLoc.Z = ROGameReplicationInfo(WorldInfo.GRI).ArtySpawn.Z;
    if (SpawnLoc.Z < Target.Z + 1000)
        SpawnLoc.Z = Target.Z + 5000;

    // Spawned without an owner so the base game doesn't track it against the team commander's strike
    Spawner = Spawn(class'CMArtillerySpawner',,, SpawnLoc, rotator(MyGravity));
    if (Spawner == None)
        return false;

    Spawner.ClearTimer();
    Spawner.bValuesPreConfigured = true;
    Spawner.InstigatorController = Controller(StrikeOwner(Caller, Team));
    Spawner.OwningTeam = Team;
    Spawner.SpawnTeam = Team;
    Spawner.OriginalArtyLocation = Target;
    Spawner.BatterySize = Max(Profile.Shells, 1);
    Spawner.SalvoAmount = Max(Profile.Salvos - 1, 0);
    Spawner.SpreadAmount = Max(Profile.Spread, 0);
    Spawner.SalvoInterval = Max(Profile.Interval, 1);
    Spawner.StrikeDelay = Max(Profile.Delay, 1);

    Spawner.ArtilleryShellClassesAvailNorth.Length = 0;
    Spawner.ArtilleryShellClassesAvailSouth.Length = 0;
    for (i = 0; i < ShellClasses.Length; i++)
    {
        if (Team == `AXIS_TEAM_INDEX)
            Spawner.ArtilleryShellClassesAvailNorth.AddItem(ShellClasses[i]);
        else
            Spawner.ArtilleryShellClassesAvailSouth.AddItem(ShellClasses[i]);
    }

    TrackFSStrike(Spawner, Team);
    Spawner.StartBarrage();
    ShowOnMap(Spawner, Team, Caller, Target, vect2D(0, 0));
    return true;
}

// "--mark", "--mark SL3", "SL1" or "CMD" rather than a grid
function bool IsMarkSelector(string Text)
{
    local string T;

    T = Caps(Text);
    return Left(T, 4) == "MARK" || Left(T, 2) == "SL" || T == "CMD" || T == "CO" || T == "COMMANDER";
}

// The part of "MARK SL3" that picks the mark: "SL3"
function string MarkSelectorText(string Text)
{
    if (Caps(Left(Text, 4)) == "MARK")
        return Mid(Text, 4);
    return Text;
}

// Takes the aircraft off now; false if it couldn't be spawned
function bool LaunchAircraftStrike(PlayerController Caller, string StrikeType, vector Target, vector2D StrikeDir, bool bForceBearing, float Bearing, bool bIgnoreNoArty, int Team)
{
    local ROPlayerController ROPC;

    ROPC = ROPlayerController(Caller);
    if (ROPC == None)
        return false;

    switch (StrikeType)
    {
        case "NAPALM":
            return SpawnNapalmStrike(ROPC, Target, StrikeDir, bForceBearing, Bearing, bIgnoreNoArty, Team);
        case "CANBERRA":
            return SpawnBombingRun(ROPC, Target, StrikeDir, bForceBearing, Bearing, bIgnoreNoArty, Team);
        case "SPOOKY":
            return SpawnGunshipStrike(ROPC, Target, Team);
    }
    return false;
}

// Holds an aircraft strike back for the first strike delay
function QueueAircraftStrike(PlayerController Caller, string StrikeType, vector Target, vector2D StrikeDir, bool bForceBearing, float Bearing, bool bIgnoreNoArty, int Delay, int Team)
{
    local FSPendingStrike Pending;

    Pending.Caller = Caller;
    Pending.StrikeType = StrikeType;
    Pending.Target = Target;
    Pending.StrikeDir = StrikeDir;
    Pending.bForceBearing = bForceBearing;
    Pending.Bearing = Bearing;
    Pending.bIgnoreNoArty = bIgnoreNoArty;
    Pending.FireTime = WorldInfo.TimeSeconds + Delay;
    Pending.Team = Team;
    FSPendingStrikes.AddItem(Pending);

    if (!IsTimerActive('ProcessPendingStrikes'))
        SetTimer(1.0, true, 'ProcessPendingStrikes');
}

function ProcessPendingStrikes()
{
    local FSPendingStrike Pending;
    local ROGameInfo ROGI;
    local int i;

    ROGI = ROGameInfo(WorldInfo.Game);

    for (i = FSPendingStrikes.Length - 1; i >= 0; i--)
    {
        if (FSPendingStrikes[i].FireTime > WorldInfo.TimeSeconds)
            continue;

        Pending = FSPendingStrikes[i];
        FSPendingStrikes.Remove(i, 1);

        // The caller left while the strike was waiting
        if (Pending.Caller == None || ROGI == None)
            continue;

        if (!LaunchAircraftStrike(Pending.Caller, Pending.StrikeType, Pending.Target, Pending.StrikeDir, Pending.bForceBearing, Pending.Bearing, Pending.bIgnoreNoArty, Pending.Team))
            PrivateMessage(Pending.Caller, "[CMenu] Fire support failed to spawn.");
    }

    if (FSPendingStrikes.Length == 0)
        ClearTimer('ProcessPendingStrikes');
}

// Aircraft are despawned once they leave the map bounds after reaching their target, which would end a run on a
// target outside the combat area straight away. Make room around the target so they get to finish.
function WidenAircraftLimits(ROSupportAircraft Aircraft, vector Target)
{
    local float Margin;

    Margin = 12500.0; // 250 meters
    Aircraft.WorldMinX = FMin(Aircraft.WorldMinX, Target.X - Margin);
    Aircraft.WorldMaxX = FMax(Aircraft.WorldMaxX, Target.X + Margin);
    Aircraft.WorldMinY = FMin(Aircraft.WorldMinY, Target.Y - Margin);
    Aircraft.WorldMaxY = FMax(Aircraft.WorldMaxY, Target.Y + Margin);
}

function bool SpawnNapalmStrike(ROPlayerController Caller, vector Target, vector2D StrikeDir, bool bForceBearing, float Bearing, bool bIgnoreNoArty, int Team)
{
    local ROMapInfo ROMI;
    local ROGameReplicationInfo ROGRI;
    local class<RONapalmStrikeAircraft> AircraftClass;
    local RONapalmStrikeAircraft Aircraft;
    local vector SpawnLoc, AimTarget;

    ROMI = ROMapInfo(WorldInfo.GetMapInfo());
    ROGRI = ROGameReplicationInfo(WorldInfo.GRI);

    if (ROMI != None && ROMI.SouthernForce == SFOR_ARVN)
        AircraftClass = class'CMNapalmStrikeAircraftARVN';
    else
        AircraftClass = class'CMNapalmStrikeAircraft';

    if (!bForceBearing || !GetDirectedSpawnLoc(Target, Bearing, ROMI.NapalmStrikeHeightOffset, AircraftClass, SpawnLoc))
        SpawnLoc = Caller.GetBestAircraftSpawnLoc(Target, ROMI.NapalmStrikeHeightOffset, AircraftClass, StrikeDir);
    AimTarget = Target;
    AimTarget.Z = SpawnLoc.Z;

    Aircraft = Spawn(AircraftClass, StrikeOwner(Caller, Team),, SpawnLoc, rotator(AimTarget - SpawnLoc));
    if (Aircraft == None)
        return false;
    Aircraft.OwningTeam = Team;

    if (CMNapalmStrikeAircraft(Aircraft) != None)
        CMNapalmStrikeAircraft(Aircraft).bIgnoreNoArty = bIgnoreNoArty;
    else if (CMNapalmStrikeAircraftARVN(Aircraft) != None)
        CMNapalmStrikeAircraftARVN(Aircraft).bIgnoreNoArty = bIgnoreNoArty;
    WidenAircraftLimits(Aircraft, Target);

    Aircraft.TargetLocation = Target;
    Aircraft.CachedAirSupportTime = ROGRI.NextAbilityThreeTime[Team]; // Keeps the commander's ability timer unchanged if the strike is aborted
    Aircraft.SetDropPoint();
    TrackFSStrike(Aircraft, Team);
    ShowOnMap(Aircraft, Team, Caller, Target, StrikeDir);
    return true;
}

function bool SpawnBombingRun(ROPlayerController Caller, vector Target, vector2D StrikeDir, bool bForceBearing, float Bearing, bool bIgnoreNoArty, int Team)
{
    local ROMapInfo ROMI;
    local ROGameReplicationInfo ROGRI;
    local CMCarpetBomberAircraft Aircraft;
    local vector SpawnLoc, AimTarget;
    local float HeightOffset;
    local int i, NumBombers;

    ROMI = ROMapInfo(WorldInfo.GetMapInfo());
    ROGRI = ROGameReplicationInfo(WorldInfo.GRI);
    NumBombers = (FSBomberCount <= 0) ? 2 : Clamp(FSBomberCount, 1, 2);

    HeightOffset = ROMI.bUseNapalmHeightOffsetForAll ? ROMI.NapalmStrikeHeightOffset : ROMI.CarpetBomberHeightOffset;
    if (!bForceBearing || !GetDirectedSpawnLoc(Target, Bearing, HeightOffset, class'ROCarpetBomberAircraft', SpawnLoc))
        SpawnLoc = Caller.GetBestAircraftSpawnLoc(Target, HeightOffset, class'ROCarpetBomberAircraft', StrikeDir);

    AimTarget = Target;
    AimTarget.Z = SpawnLoc.Z;

    for (i = 1; i <= NumBombers; i++)
    {
        Aircraft = Spawn(class'CMCarpetBomberAircraft', StrikeOwner(Caller, Team),, SpawnLoc, rotator(AimTarget - SpawnLoc));
        if (Aircraft == None)
            return (i > 1);

        Aircraft.OwningTeam = Team;

        Aircraft.bIgnoreNoArty = bIgnoreNoArty;
        WidenAircraftLimits(Aircraft, Target);

        Aircraft.TargetLocation = Target;
        Aircraft.CachedAirSupportTime = ROGRI.NextAbilityOneTime[Team];
        if (i == 2)
            Aircraft.InboundDelay += 1;
        Aircraft.SetDropPoint();
        Aircraft.SetOffset(i);
        TrackFSStrike(Aircraft, Team);
        ShowOnMap(Aircraft, Team, Caller, Target, StrikeDir);
    }
    return true;
}

function bool SpawnGunshipStrike(ROPlayerController Caller, vector Target, int Team)
{
    local ROGameReplicationInfo ROGRI;
    local ROGunshipAircraft Aircraft;
    local vector SpawnLoc, AimTarget;

    ROGRI = ROGameReplicationInfo(WorldInfo.GRI);

    SpawnLoc = Caller.GetBestAircraftSpawnLoc(Target, class'ROGunshipAircraft'.default.Altitude, class'ROGunshipAircraft');
    AimTarget = Target;
    AimTarget.Z = SpawnLoc.Z;

    Aircraft = Spawn(class'ROGunshipAircraft', StrikeOwner(Caller, Team),, SpawnLoc, rotator(AimTarget - SpawnLoc));
    if (Aircraft == None)
        return false;
    Aircraft.OwningTeam = Team;

    WidenAircraftLimits(Aircraft, Target);

    Aircraft.TargetLocation = Target;
    Aircraft.CachedAirSupportTime = ROGRI.NextAbilityOneTime[Team];
    Aircraft.CalculateOrbit();
    if (FSGunshipDuration > 0)
        Aircraft.OrbitDuration = FSGunshipDuration;
    TrackFSStrike(Aircraft, Team);
    ShowOnMap(Aircraft, Team, Caller, Target, vect2D(0, 0));
    return true;
}

// Remembers who called a strike so friendly fire can be suppressed for it when bFSNoFriendlyFire is on (see NetDamage)
function RegisterFSStrike(PlayerController Caller, int Team, float Duration)
{
    local FSActiveStrike Entry;
    local int i;

    for (i = FSActiveStrikes.Length - 1; i >= 0; i--)
    {
        if (FSActiveStrikes[i].Caller == None || FSActiveStrikes[i].ExpireTime < WorldInfo.TimeSeconds)
            FSActiveStrikes.Remove(i, 1);
    }

    Entry.Caller = Caller;
    Entry.Team = Team;
    Entry.bNoOwner = (StrikeOwner(Caller, Team) == None);
    Entry.ExpireTime = WorldInfo.TimeSeconds + Duration;
    FSActiveStrikes.AddItem(Entry);
}

function bool IsFSStrikeDamage(class<DamageType> DamageType)
{
    return ClassIsChildOf(DamageType, class'RODmgTypeArtillery')
        || ClassIsChildOf(DamageType, class'RODmgType_Napalm')
        || ClassIsChildOf(DamageType, class'RODmgType_AC47Gunship');
}

function NetDamage(int OriginalDamage, out int Damage, Pawn Injured, Controller InstigatedBy, vector HitLocation, out vector Momentum, class<DamageType> DamageType, Actor DamageCauser)
{
    local int i;

    // Runs before the base game applies friendly fire punishment, so zeroed damage can't get the caller kicked
    if (bFSNoFriendlyFire && Damage > 0 && Injured != None && IsFSStrikeDamage(DamageType))
    {
        for (i = 0; i < FSActiveStrikes.Length; i++)
        {
            if (((FSActiveStrikes[i].bNoOwner && InstigatedBy == None) || (InstigatedBy != None && FSActiveStrikes[i].Caller == InstigatedBy))
                && FSActiveStrikes[i].ExpireTime >= WorldInfo.TimeSeconds
                && Injured.GetTeamNum() == FSActiveStrikes[i].Team)
            {
                Damage = 0;
                break;
            }
        }
    }

    super.NetDamage(OriginalDamage, Damage, Injured, InstigatedBy, HitLocation, Momentum, DamageType, DamageCauser);
}

function bool IsInNoArtyVolume(vector Loc)
{
    local ROVolumeTest RVT;
    local bool bResult;

    RVT = Spawn(class'ROVolumeTest',,, Loc);
    if (RVT == None)
        return false;

    bResult = RVT.IsInNoArtyVolume();
    RVT.Destroy();
    return bResult;
}

function bool IsNumeric(string S)
{
    local int i;

    if (Len(S) == 0)
        return false;

    for (i = 0; i < Len(S); i++)
    {
        if (InStr("0123456789", Mid(S, i, 1)) == -1)
            return false;
    }
    return true;
}

// Converts "E 5 kp 5" / "E5" / "E5 kp 5" to a world location, using the same grid math as MutParadrops
function bool GridToWorldLocation(string GridText, out vector OutLoc)
{
    local array<string> Parts;
    local array<actor> AllMapBounds;
    local float WorldMinX, WorldMinY, WorldMaxX, WorldMaxY, GridSizeX, GridSizeY, KeypadX, KeypadY;
    local int Letter, GridNum, KeyPad, i, Row, Col;
    local vector HitLocation, HitNormal, TraceStart, TraceEnd;
    local Actor HitActor;

    Parts = SplitString(Caps(GridText), " ", true);
    if (Parts.Length == 0)
        return false;

    // Split a combined token such as "E5" into "E" and "5"
    if (Len(Parts[0]) > 1 && IsNumeric(Mid(Parts[0], 1)))
    {
        Parts.InsertItem(1, Mid(Parts[0], 1));
        Parts[0] = Left(Parts[0], 1);
    }

    if (Parts.Length < 2 || Len(Parts[0]) != 1 || !IsNumeric(Parts[1]))
        return false;

    Letter = Asc(Parts[0]) - 64;
    GridNum = int(Parts[1]);
    if (Letter < 1 || Letter > 10 || GridNum < 1 || GridNum > 10)
        return false;

    for (i = 2; i < Parts.Length; i++)
    {
        if (IsNumeric(Parts[i]))
        {
            KeyPad = int(Parts[i]);
            break;
        }
    }

    if (!FindActorsOfClass(class'ROVolumeMapBounds', AllMapBounds)
        || !ROVolumeMapBounds(AllMapBounds[0]).GetBounds(WorldMinX, WorldMinY, WorldMaxX, WorldMaxY))
        return false;

    GridSizeX = Abs(WorldMaxX - WorldMinX) / 10;
    GridSizeY = Abs(WorldMaxY - WorldMinY) / 10;
    KeypadX = GridSizeX / 3;
    KeypadY = GridSizeY / 3;

    OutLoc.X = WorldMaxX - Letter * GridSizeX;
    OutLoc.Y = WorldMinY + GridNum * GridSizeY;

    if (KeyPad >= 1 && KeyPad <= 9)
    {
        Row = (KeyPad - 1) / 3;
        Col = (KeyPad - 1) % 3;
        OutLoc.X += (Row + 0.5) * KeypadX;
        OutLoc.Y -= (2.5 - Col) * KeypadY;
    }
    else
    {
        OutLoc.X += 1.5 * KeypadX;
        OutLoc.Y -= 1.5 * KeypadY;
    }

    // Drop onto the highest world geometry at that spot
    TraceStart = OutLoc;
    TraceStart.Z = 15000;
    TraceEnd = OutLoc;
    TraceEnd.Z = -15000;
    HitActor = Trace(HitLocation, HitNormal, TraceEnd, TraceStart, false);
    if (HitActor == None)
        return false;

    OutLoc.Z = HitLocation.Z;
    return true;
}

// =================================================================
// Content Loading
// =================================================================
// Long help from the other mutators opens in the large console instead of flooding the chat
function BindHelpOutput()
{
    local Mutator Mut;

    for (Mut = ROGameInfo(WorldInfo.Game).BaseMutator; Mut != None; Mut = Mut.NextMutator)
    {
        if (MutRealismMatch(Mut) != None)
            MutRealismMatch(Mut).OnShowHelp = ShowHelpToPlayer;
    }
}

function LoadObjects()
{
    local string Path;
    local int Shared;

    BindHelpOutput();

    // Load settings object
    Shared += AddSharedContent("MutCMenu.MutCMenuSettings");

    // The mods' content that is on (the lists in the ini, vehicles included), on the server only
    if (bLoadExtras || bForceModLoads)
        foreach ExtrasToLoad(Path)
            Shared += AddSharedContent(Path);
    if (bLoadGOM3 || bForceModLoads)
        foreach GOM3ToLoad(Path)
            Shared += AddSharedContent(Path);
    if (bLoadGOM4 || bForceModLoads)
        foreach GOM4ToLoad(Path)
            Shared += AddSharedContent(Path);
    if (bLoadWW || bForceModLoads)
        foreach WWToLoad(Path)
            Shared += AddSharedContent(Path);
    if (bLoadWW2 || bForceModLoads)
        foreach WW2ToLoad(Path)
            Shared += AddSharedContent(Path);
    `log("[MutCMenu] mod content loaded into the map's shared content: "$Shared$" classes");

    LoadBuilderMeshes();
    UpdateBuilderInfo();
    SetTimer(1.0, true, 'UpdateBuilderInfo');
    SetTimer(30.0, true, 'AuditModPackages');
}

// The Builder's catalogue: the server's own list when it has one, otherwise the built-in one
function GetBuilderPieces(out array<BuilderPiece> List)
{
    local int i;

    if (BuilderCatalogue.Length == 0)
    {
        List = class'CMBuilderCatalogue'.default.Pieces;
        return;
    }
    List.Length = 0;
    for (i = 0; i < BuilderCatalogue.Length && i < class'CMBuilderCatalogue'.const.MAX_PIECES; i++)
        List.AddItem(BuilderCatalogue[i]);
}

// Loads every catalogue mesh once, when the map starts: placing one then doesn't load a package in the middle of a match.
// The log says which meshes this game doesn't have.
function LoadBuilderMeshes()
{
    local array<BuilderPiece> List;
    local StaticMesh SM;
    local int i, Missing;

    GetBuilderPieces(List);
    BuilderMeshes.Length = 0;
    for (i = 0; i < List.Length; i++)
    {
        SM = StaticMesh(DynamicLoadObject(List[i].Mesh, class'StaticMesh', true));
        if (SM != None)
            BuilderMeshes.AddItem(SM);
        else
        {
            Missing++;
            `log("[MutCMenu] Builder catalogue: there is no mesh called "$List[i].Mesh$" ("$List[i].Label$")");
        }
    }
    `log("[MutCMenu] Builder catalogue: "$BuilderMeshes.Length$" pieces loaded"$(Missing > 0 ? ", "$Missing$" missing" : ""));
}

// A server with its own catalogue sends it to a player's game (which has the built-in one already)
function SendBuilderCatalogue(DummyActor DA)
{
    local array<BuilderPiece> List;
    local int i;

    if (DA == None || BuilderCatalogue.Length == 0)
        return;
    GetBuilderPieces(List);
    DA.ClientClearCatalogue();
    for (i = 0; i < List.Length; i++)
        DA.ClientAddCataloguePiece(List[i].Category, List[i].Label, List[i].Mesh, List[i].Cost, List[i].Health);
}

// =================================================================
// Mod content guard
// =================================================================

// Whether a mod's content may be loaded on this map: its bLoad setting is on (Winter War and WW2 maps turn theirs on in
// ApplyMapModLoads), or this is a standalone debug game, or (GreenMen) the map is a GreenMen one
function bool ModActive(int Mod)
{
    local string Prefix;

    if (bForceModLoads)
        return true;
    switch (Mod)
    {
        case class'CMModGuard'.const.MOD_WW: return bLoadWW;
        case class'CMModGuard'.const.MOD_WW2: return bLoadWW2;
        case class'CMModGuard'.const.MOD_GOM3: return bLoadGOM3;
        case class'CMModGuard'.const.MOD_GOM4: return bLoadGOM4;
        case class'CMModGuard'.const.MOD_EXTRAS: return bLoadExtras;
        case class'CMModGuard'.const.MOD_GM:
            Prefix = Caps(Left(WorldInfo.GetMapName(true), 4));
            return Prefix == "GMTE" || Prefix == "GMSU";
    }
    return true;
}

// False for a path in a mod's package when that mod is not active: it would be loaded on the server, and every joining
// player would have to download it
function bool PathAllowed(string Path)
{
    local int Mod;

    Mod = class'CMModGuard'.static.ModOfPackage(class'CMModGuard'.static.PackageOfPath(Path));
    if (Mod == class'CMModGuard'.const.MOD_NONE || ModActive(Mod))
        return true;
    `log("[MutCMenu] Not loading "$Path$": "$class'CMModGuard'.static.ModName(Mod)$" is not on for this map");
    return false;
}

// Looks for mod content that is loaded although its mod is not active here: the packages in CMModGuard.AuditPackages,
// and actors from a mod's packages. Not loaded by this check (FindObject only finds what is already there). Each find is
// logged and sent to the admins once; the Reporter is told about every one. Returns how many there are.
function int RunAudit(optional PlayerController Reporter)
{
    local int i, Mod, Found;
    local Actor A;
    local string Pkg, Key, Msg;
    local array<string> Seen;

    for (i = 0; i < class'CMModGuard'.default.AuditPackages.Length; i++)
    {
        Pkg = class'CMModGuard'.default.AuditPackages[i];
        Mod = class'CMModGuard'.static.ModOfPackage(Pkg);
        if (Mod == class'CMModGuard'.const.MOD_NONE || ModActive(Mod))
            continue;
        if (FindObject(Pkg, class'Package') != None)
        {
            Found++;
            AuditReport(Reporter, "pkg:"$Pkg, "[CMenu] Package "$Pkg$" is loaded but "$class'CMModGuard'.static.ModName(Mod)$" is not on for this map");
        }
    }

    foreach DynamicActors(class'Actor', A)
    {
        Pkg = string(A.Class.GetPackageName());
        Mod = class'CMModGuard'.static.ModOfPackage(Pkg);
        if (Mod == class'CMModGuard'.const.MOD_NONE || Mod == class'CMModGuard'.const.MOD_EXTRAS || ModActive(Mod))
            continue;
        Key = "actor:"$A.Class.Name;
        if (Seen.Find(Key) != INDEX_NONE)
            continue;
        Seen.AddItem(Key);
        Found++;
        Msg = "[CMenu] An actor of class "$A.Class.Name$" ("$Pkg$") exists but "$class'CMModGuard'.static.ModName(Mod)$" is not on for this map";
        AuditReport(Reporter, Key, Msg);
    }
    return Found;
}

function AuditModPackages()
{
    RunAudit();
}

function AuditReport(PlayerController Reporter, string Key, string Msg)
{
    local PlayerController PC;

    if (Reporter != None)
        PrivateMessage(Reporter, Msg);
    if (AuditReported.Find(Key) != INDEX_NONE)
        return;
    AuditReported.AddItem(Key);
    `log("[MutCMenu] Audit: "$Msg);
    foreach WorldInfo.AllControllers(class'PlayerController', PC)
    {
        if (PC != Reporter && IsAuthorized(PC))
            PrivateMessage(PC, Msg);
    }
}

// mutate auditpackages: admins. Says whether any mod's content is loaded without being on for this map.
function AuditCommand(PlayerController Sender)
{
    local int Found;

    Found = RunAudit(Sender);
    PrivateMessage(Sender, Found == 0 ? "[CMenu] Package audit: no mod content is loaded that this map doesn't use."
        : "[CMenu] Package audit: "$Found$" stray mod package(s) or actor(s) listed above (also in the server log).");
}

// Loads a class into the map's shared content list (the game empties that list while it starts up, before this runs).
// 1 when it was added.
function int AddSharedContent(string Path)
{
    local ROMapInfo ROMI;
    local Object O;

    ROMI = ROMapInfo(WorldInfo.GetMapInfo());
    if (Path == "" || ROMI == None || !PathAllowed(Path))
        return 0;
    O = DynamicLoadObject(Path, class'Class', true);
    if (O == None)
        return 0;
    if (ROMI.SharedContentReferences.Find(O) == INDEX_NONE)
        ROMI.SharedContentReferences.AddItem(O);
    return 1;
}

defaultproperties
{
    LiveSince=-1
}
