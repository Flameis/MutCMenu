// Which mod a package belongs to, so the server only loads a mod's content when that mod is on for the map. A package
// that loads on the server goes into the list every joining player has to download, so a stray load costs everyone a
// download. MutCMenu checks every load by name against this (PathAllowed) and sweeps what is loaded now and then
// (AuditModPackages).
class CMModGuard extends Object;

const MOD_NONE = 0;
const MOD_WW = 1;
const MOD_WW2 = 2;
const MOD_GOM3 = 3;
const MOD_GOM4 = 4;
const MOD_GM = 5;
const MOD_EXTRAS = 6;

// Packages looked for by name in the audit: the mods' script packages and the content the mutators have been seen to
// load (flags, UI, characters). Add a name here to watch another one.
var array<string> AuditPackages;

// The package name in front of the first dot of a path ("WinterWar.WWRoleInfoAxisTankCrew" is "WinterWar")
static function string PackageOfPath(string Path)
{
    local int Dot;

    Dot = InStr(Path, ".");
    return Dot == INDEX_NONE ? Path : Left(Path, Dot);
}

// The mod a package belongs to, MOD_NONE for the base game and anything unknown
static function int ModOfPackage(string Pkg)
{
    if (Pkg == "")
        return MOD_NONE;
    if (Left(Pkg, 9) ~= "WinterWar" || Left(Pkg, 6) ~= "WW_AUD")
        return MOD_WW;
    if (Pkg ~= "WW2" || Left(Pkg, 4) ~= "WW2_" || Left(Pkg, 6) ~= "ENV_DF" || Pkg ~= "ENV_RS_Japanese_Flag" || Pkg ~= "WFGameCustom")
        return MOD_WW2;
    if (Left(Pkg, 4) ~= "GOM3")
        return MOD_GOM3;
    if (Left(Pkg, 4) ~= "GOM4")
        return MOD_GOM4;
    if (Left(Pkg, 8) ~= "GreenMen")
        return MOD_GM;
    if (Left(Pkg, 9) ~= "MutExtras")
        return MOD_EXTRAS;
    return MOD_NONE;
}

static function string ModName(int Mod)
{
    switch (Mod)
    {
        case MOD_WW: return "Winter War (bLoadWW)";
        case MOD_WW2: return "WW2 (bLoadWW2)";
        case MOD_GOM3: return "GOM3 (bLoadGOM3)";
        case MOD_GOM4: return "GOM4 (bLoadGOM4)";
        case MOD_GM: return "GreenMen (a GreenMen map)";
        case MOD_EXTRAS: return "MutExtras (bLoadExtras)";
    }
    return "";
}

defaultproperties
{
    AuditPackages(0)="WinterWar"
    AuditPackages(1)="WW2"
    AuditPackages(2)="GOM3"
    AuditPackages(3)="GOM4"
    AuditPackages(4)="GreenMenMod"
    AuditPackages(5)="WinterWar_ENV_Flags"
    AuditPackages(6)="WinterWar_UI"
    AuditPackages(7)="WinterWar_CHR_ALL"
    AuditPackages(8)="WinterWar_FX"
    AuditPackages(9)="WinterWar_MasterMaterials"
    AuditPackages(10)="WinterWar_WP_COMMON"
    AuditPackages(11)="ENV_DF_Flag"
    AuditPackages(12)="ENV_DF_Apollonia"
    AuditPackages(13)="ENV_RS_Japanese_Flag"
    AuditPackages(14)="WFGameCustom"
}
