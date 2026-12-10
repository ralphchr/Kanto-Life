class_name HubTime
extends RefCounted
## One shared speed for everything that moves on the street. The hub sets it (1.0 normally, higher
## while the player hangs out at the bench) and walkers, animals, vehicles, laundry and carolers
## multiply their delta by it. Engine.time_scale is not used, so UI and audio stay normal.

static var speed: float = 1.0
