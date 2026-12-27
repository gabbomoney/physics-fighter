class_name HitEvent
extends RefCounted
## One physical strike, from first touch until the contact settles.

var attacker: Fighter
var defender: Fighter
var striker: int               ## Segment that hit.
var target: int                ## Segment that was hit.
var point := Vector3.ZERO
var normal := Vector3.ZERO     ## From striker into the target.
var approach_speed := 0.0      ## Closing speed along the normal just before contact (m/s).
var slip_speed := 0.0          ## Tangential speed: high = grazing hit.
var impulse := 0.0             ## Total impulse exchanged (N·s).
var peak_force := 0.0          ## Largest per-tick force (N).
var blade := false             ## Struck with the edge, not with the fist.
var shield := false            ## Stopped by a shield...
var clash := false             ## ...or by the other blade.
var cut := Vector3.ZERO        ## Velocity of the edge against what it met.
var blocked := false           ## Stopped by the defender's arms.
var weight := 0.0              ## Wind-up behind the punch, 0..1 (set by the rules).
var age := 0.0


func effective_mass() -> float:
	return impulse / approach_speed if approach_speed > 0.1 else 0.0
var stab := false                      ## Point first: the blade went in.
