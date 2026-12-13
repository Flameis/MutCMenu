class CMenuBActors extends CMenuB;

// The preview is made of the item's own meshes, where they sit on it, so each entry looks like what it places: a flag is
// its small pole with the cloth, the resupply point its stack of crates. With one mesh for everything most entries showed
// the same big flagpole, so picking another one looked like the preview never changed.
struct PreviewPart
{
	var StaticMesh		StaticMesh;		// One of these two
	var SkeletalMesh	SkeletalMesh;
	var vector			Offset;			// From the spot it goes at, turned with the item
	var rotator			Rotation;
	var vector			Scale;
};

var array<PreviewPart>				Parts;
var array<MeshComponent>			PartComps;		// The component showing each part, in the same order
var array<StaticMeshComponent>		StaticPool;		// Made when first needed and reused
var array<SkeletalMeshComponent>	SkeletalPool;
var bool							bFixedRotation;	// The item is placed facing north whatever way the player looks (flags)

// How far up the turrets start, so their legs are not in the ground. The arrow keys still move them from there.
const M2_RAISE = 20;
const DSHK_RAISE = 60;

// The menu goes: the custom objectives and boundaries (Mark Corner's corners become either), the turrets and resupply
// point, Clear All, then the spawns. The Capture the Flag
// flags have their own menu (CMenuBFlags, which shares this menu's previews).

// ====================================================
// What each entry previews
// ====================================================

// A new item: no parts yet, back on the spot the player aims at, facing where they look
function StartParts()
{
	Parts.Length = 0;
	ModifyLoc = vect(0, 0, 0);
	bFixedRotation = false;
}

function AddPart(StaticMesh SM, SkeletalMesh SkM, vector Offset, rotator Rot, vector Scale)
{
	local PreviewPart P;

	if (SM == None && SkM == None)
		return;

	P.StaticMesh = SM;
	P.SkeletalMesh = SkM;
	P.Offset = Offset;
	P.Rotation = Rot;
	P.Scale = Scale;
	Parts.AddItem(P);
}

// A part copied from one of the item's own components, as it sits on the item, with Lift added to its height
function AddComponentPart(MeshComponent C, optional float Lift)
{
	local vector Offset;

	if (C == None)
		return;

	Offset = C.Translation;
	Offset.Z += Lift;
	if (StaticMeshComponent(C) != None)
		AddPart(StaticMeshComponent(C).StaticMesh, None, Offset, C.Rotation, C.Scale3D * C.Scale);
	else if (SkeletalMeshComponent(C) != None)
		AddPart(None, SkeletalMeshComponent(C).SkeletalMesh, Offset, C.Rotation, C.Scale3D * C.Scale);
}

function bool CheckExceptions(string Command)
{
	local int i;

    switch (command)
	{
		case "NORTHSPAWN":
		case "SOUTHSPAWN":
			StartParts();
			AddComponentPart(class'CMASpawn'.default.StaticMeshComponent);
			if (Command ~= "NorthSpawn")
				SpawnTeamIndex = 0;
			else
			 	SpawnTeamIndex = 1;
            GoToState('ReadyToPlace',, true);
			return true;

		case "SPAWNOBJ":
			PromptForText("Spawn Objective|Builds a capture objective from the corners you marked with Mark Corner. Leave a box blank for its default.|"
				$"--name / -n : the objective's name (default: Custom Objective and its letter)|"
				$"--time / -t : seconds it takes to capture (default: 30)|"
				$"--owner / -o : who holds it at the start: north, south or neutral (default: neutral)|"
				$"Example: --name Village --time 45 --owner south", "mutate spawnobj ", , "name,time,owner");
			return true;

		case "MAKEBOUNDARY":
			PromptForText("Make Boundary|Makes a boundary from the corners you marked with Mark Corner: while the match is live, players inside it can't walk or drive out. Everyone sees it on the map and the ground; erase it on the map like any drawing. It can be a movement restriction or a build zone instead.|"
				$"--holds / -h : who it keeps in (a restriction or build zone: who it is for): everyone, north or south (default: everyone)|"
				$"--draws / -d : what it makes: boundary, restriction or buildzone (default: boundary)|"
				$"Example: --holds south   or   --draws restriction --holds north   (or leave it blank)", "mutate makeboundary ", , "holds,draws");
			return true;

		case "OBJBOUNDARIES":
			PromptForText("Objective Boundaries|While the match is live, players inside an objective (the map's own and the ones built here) can't walk or drive out, as with a drawn boundary.|"
				$"--holds / -h : off, everyone, north, south, or holders (the team holding each objective)|"
				$"Example: --holds holders   (or just: off)", "mutate objboundaries ", , "holds");
			return true;

		case "DELETEOBJ":
			PromptForText("Delete Objective|Removes one custom objective (one you placed, not the map's own).|"
				$"--obj / -o : the objective's letter or name|Example: --obj B", "mutate deleteobj ", , "obj");
			return true;

		case "SETCORNER":
		case "SETFLOOR":
		case "SETROOF":
			StartParts();
			AddPart(StaticMesh'ENV_VN_Flags.Meshes.S_VN_Flagpole', None, vect(0, 0, 0), rot(0, 0, 0), vect(1, 1, 1));
            GoToState('ReadyToPlace',, true);
			return true;

        case "CLEARALLACTORS":
            MyDA.ClearAllActors();
			MessageSelf("All actors have been cleared.");
            return true;

        case "TURRETM2":
			StartParts();
			ModifyLoc.Z = M2_RAISE;
			AddPart(None, class'CMATurret_M2_HMG_Destroyable'.default.Mesh.SkeletalMesh, vect(0, 0, 0), rot(0, 0, 0), vect(1, 1, 1));
            GoToState('ReadyToPlace',, true);
            return true;

		case "TURRETDSHK":
			StartParts();
			ModifyLoc.Z = DSHK_RAISE;
			AddPart(None, class'ROTurret_DShK_HMG_Destroyable'.default.Mesh.SkeletalMesh, vect(0, 0, 0), rot(0, 0, 0), vect(1, 1, 1));
			GoToState('ReadyToPlace',, true);
			return true;

		case "RESUPPLYPOINT":
			StartParts();
			for (i = 0; i < class'CMAResupplyPoint'.default.StaticMeshComponents.Length; i++)
				AddComponentPart(class'CMAResupplyPoint'.default.StaticMeshComponents[i]);
			GoToState('ReadyToPlace',, true);
			return true;
    }
    return false;
}

function DoPlace()
{
	switch (LastCmd)
	{
		case "NORTHSPAWN":
			MyDA.PlaceSpawn(class'CMASpawn',,, PlaceLoc, PlaceRot,,, SpawnTeamIndex);
			return;

		case "SOUTHSPAWN":
			MyDA.PlaceSpawn(class'CMASpawn',,, PlaceLoc, PlaceRot,,, SpawnTeamIndex);
			return;

		case "SETCORNER":
			MyDA.ServerMarkCorner(PlaceLoc, PlaceRot); // The server keeps the corner, stands the pole up and tells you
			return;

		case "SETFLOOR":
		case "SETROOF":
			MyDA.ServerMarkHeight(LastCmd == "SETROOF", PlaceLoc); // the height of the spot; aim at the floor or ceiling, or nudge up and down
			return;

		case "TURRETM2":
			MyDA.SpawnActor(class'CMATurret_M2_HMG_Destroyable',, 'Turret', PlaceLoc, PlaceRot,, true, LastCmd, 1.0, ModifyTime*10);
			return;

		case "TURRETDSHK":
			MyDA.SpawnActor(class'ROTurret_DShK_HMG_Destroyable',, 'Turret', PlaceLoc, PlaceRot,, true, LastCmd, 1.0, ModifyTime*10);
			return;

		case "RESUPPLYPOINT":
			// Through the server: spawned here, it only ever existed on this player's screen
			MyDA.SpawnActor(class'CMAResupplyPoint',, 'ResupplyPoint', PlaceLoc, PlaceRot,, true);
			return;
	}
}

// ====================================================
// The preview
// ====================================================

function MeshComponent PartComponent(int Index, out int NumStatic, out int NumSkeletal)
{
	if (Parts[Index].SkeletalMesh != None)
	{
		if (NumSkeletal >= SkeletalPool.Length)
			SkeletalPool.AddItem(new(PC) class'SkeletalMeshComponent'(PreviewSkeletalMesh[0]));
		SkeletalPool[NumSkeletal].SetSkeletalMesh(Parts[Index].SkeletalMesh);
		return SkeletalPool[NumSkeletal++];
	}

	if (NumStatic >= StaticPool.Length)
		StaticPool.AddItem(new(PC) class'StaticMeshComponent'(PreviewStaticMesh[0]));
	StaticPool[NumStatic].SetStaticMesh(Parts[Index].StaticMesh);
	return StaticPool[NumStatic++];
}

function InitializePreview()
{
	local int i, j, NumStatic, NumSkeletal;

	PartComps.Length = 0;
	for (i = 0; i < Parts.Length; i++)
	{
		PartComps.AddItem(PartComponent(i, NumStatic, NumSkeletal));
		for (j = 0; j < Max(PartComps[i].GetNumElements(), 1); j++)
			PartComps[i].SetMaterial(j, PreviewLook());
	}
	bPreviewIsSkeletal = NumSkeletal > 0 && NumStatic == 0;
}

simulated function ShowPreviewMesh()
{
	local Actor Host;
	local int i;

	Host = GetPreviewHost();
	if (Host == None)
		return;

	// Nothing from an earlier item stays on, wherever it was left
	DetachAllParts();
	for (i = 0; i < PartComps.Length; i++)
	{
		Host.AttachComponent(PartComps[i]);
		PartComps[i].SetHidden(false);
	}

	PreviewHost = Host;
	bShowPreviewMesh = true;
	UpdatePreviewMesh(); // Where it goes straight away, not where the last item was for a frame
}

simulated function UpdatePreviewMesh()
{
	local rotator ItemRot;
	local int i;

	ItemRot = bFixedRotation ? rot(0, 0, 0) : PlaceRot;
	for (i = 0; i < PartComps.Length; i++)
	{
		PartComps[i].SetTranslation(PlaceLoc + (Parts[i].Offset >> ItemRot));
		PartComps[i].SetRotation(ItemRot + Parts[i].Rotation);
		PartComps[i].SetScale3D(Parts[i].Scale);
	}
	PreviewLook().SetVectorParameterValue('color', CantPlaceWhy == "" ? GoodPlacementColour : BadPlacementColour);
}

// Every pooled component and the base menu's own two, so nothing from an earlier item is left behind
simulated function DetachAllParts()
{
	local StaticMeshComponent PSM;
	local SkeletalMeshComponent PSkM;

	foreach StaticPool(PSM)
		DetachPreview(PSM);
	foreach SkeletalPool(PSkM)
		DetachPreview(PSkM);
	foreach PreviewStaticMesh(PSM)
		DetachPreview(PSM);
	foreach PreviewSkeletalMesh(PSkM)
		DetachPreview(PSkM);
}

simulated function HidePreviewMesh()
{
	if (!bShowPreviewMesh)
		return;

	DetachAllParts();
	PreviewHost = None;
	bShowPreviewMesh = false;
}

defaultproperties
{
    MenuName="ACTORS"

	bCanScale=false // Actors are always placed at their own size

	MenuText.Add("Mark Corner")
	MenuText.Add("Mark Floor")
	MenuText.Add("Mark Roof")
	MenuText.Add("Spawn Obj")
	MenuText.Add("Make Boundary")
	MenuText.Add("Clear Corners")
	MenuText.Add("Delete Obj")
	MenuText.Add("Clear Objs")
	MenuText.Add("Obj Boundaries")
	MenuText.Add("M2 Turret")
	MenuText.Add("DShK Turret")
	MenuText.Add("Resupply Point")
	MenuText.Add("Clear All")
	MenuText.Add("Set North Spawn")
	MenuText.Add("Set South Spawn")
	MenuText.Add("Delete North Spawns")
	MenuText.Add("Delete South Spawns")

	MenuCommand.Add("SETCORNER")
	MenuCommand.Add("SETFLOOR")
	MenuCommand.Add("SETROOF")
	MenuCommand.Add("SPAWNOBJ")
	MenuCommand.Add("MAKEBOUNDARY")
	MenuCommand.Add("CLEARCORNERS")
	MenuCommand.Add("DELETEOBJ")
	MenuCommand.Add("CLEAROBJS")
	MenuCommand.Add("OBJBOUNDARIES")
	MenuCommand.Add("TURRETM2")
	MenuCommand.Add("TURRETDSHK")
	MenuCommand.Add("RESUPPLYPOINT")
	MenuCommand.Add("CLEARALLACTORS")
	MenuCommand.Add("NORTHSPAWN")
	MenuCommand.Add("SOUTHSPAWN")
	MenuCommand.Add("DELNORTHSPAWNS")
	MenuCommand.Add("DELSOUTHSPAWNS")
}
