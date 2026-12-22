class MovementPlayerController extends WillowPlayerController
    dependson(LedgeFinder);

var const int Version;

state Sliding extends PlayerWalking {
}

state Mantling extends PlayerWalking {
}

defaultproperties
{
    Version=1
}
