class LedgeFinder extends Object;

struct Ledge {
    var Vector WallLocation;
    var Vector WallNormal;
    var Vector TopLocation;
    var Vector RiseLocation;
    var Vector StandLocation;
};

static function bool FindLedge(
    Pawn P,
    Vector Dir,
    float Reach,
    float MinHeight,
    float MaxHeight,
    out Ledge Found
) {
    return false;
}

defaultproperties
{
}
