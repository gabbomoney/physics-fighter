extends Node
## Autoload "Tuning": every gameplay/physics knob that can be changed while playing.
##
## Systems read the plain variables directly each physics tick (no dictionary
## lookups in hot paths). PARAMS only describes them for the developer panel and
## for saving. To add a knob: declare a variable, then add one PARAMS row.

signal changed(param: StringName)

const SAVE_PATH := "user://tuning.cfg"

# --- Muscles -----------------------------------------------------------------
var muscle_strength := 1.0   ## Scales the torque ceiling of every joint.
var joint_stiffness := 1.0   ## Scales how hard joints pull toward their target pose.
var joint_damping := 1.0     ## Scales how much joints resist fast rotation.
var body_mass := 1.0         ## Scales the mass of every segment (1 = BodyProfile mass).
# --- Arms --------------------------------------------------------------------
var arm_strength := 1.0      ## Extra torque/stiffness scale for shoulder and elbow.
var arm_speed := 14.0        ## Max speed (m/s) the hand target can travel at.
var arm_sensitivity := 1.0   ## Hand metres per finger/mouse displacement.
var arm_smoothing := 0.012   ## Low-pass time (s) on the drag. 0 = raw input.
var arm_deadzone := 0.012    ## Metres of drag ignored right after the press.
var arm_reach := 0.99        ## Fraction of the anatomical reach usable by the target.
var depth_assist := 1.0      ## How strongly an extending hand aligns with the opponent in depth.
var aim_assist := 0.92       ## How much a strike is drawn to the opponent's head or torso height.
var lunge := 1.0             ## Step-in that closes the distance while striking.
# --- Combat ------------------------------------------------------------------
var impact_multiplier := 1.0 ## 1 = pure solver impulse. >1 adds momentum-conserving extra.
var shock_sensitivity := 1.0 ## How much muscle tone is lost when struck.
# --- Balance -----------------------------------------------------------------
var balance_strength := 1.0  ## Max corrective force/moment the legs can produce.
var recovery_strength := 1.0 ## Speed/strength of getting back up.
var stability := 1.0         ## 0 = pure physical balance, 1 = firmly planted (falls only when stunned).
var move_speed := 1.9        ## Walking speed (m/s).
# --- World -------------------------------------------------------------------
var gravity := 9.8
var time_scale := 1.0
var physics_quality := 1.0   ## 0 low, 1 medium, 2 high. See PlatformSettings.

## name, label, min, max, step, group
const PARAMS: Array = [
	[&"muscle_strength", "Forza muscolare", 0.0, 3.0, 0.05, "Muscoli"],
	[&"joint_stiffness", "Rigidità articolare", 0.1, 3.0, 0.05, "Muscoli"],
	[&"joint_damping", "Smorzamento articolare", 0.1, 3.0, 0.05, "Muscoli"],
	[&"body_mass", "Massa corporea", 0.5, 2.0, 0.05, "Muscoli"],
	[&"arm_strength", "Forza braccia", 0.2, 3.0, 0.05, "Braccia"],
	[&"arm_speed", "Velocità braccia (m/s)", 1.0, 20.0, 0.5, "Braccia"],
	[&"arm_sensitivity", "Sensibilità braccia", 0.3, 3.0, 0.05, "Braccia"],
	[&"arm_smoothing", "Filtro input (s)", 0.0, 0.15, 0.002, "Braccia"],
	[&"arm_deadzone", "Zona morta (m)", 0.0, 0.08, 0.002, "Braccia"],
	[&"arm_reach", "Portata massima", 0.5, 1.0, 0.01, "Braccia"],
	[&"depth_assist", "Assistenza profondità", 0.0, 1.0, 0.05, "Braccia"],
	[&"aim_assist", "Assistenza mira", 0.0, 1.0, 0.05, "Braccia"],
	[&"lunge", "Affondo automatico", 0.0, 1.5, 0.05, "Braccia"],
	[&"impact_multiplier", "Moltiplicatore impatto", 0.5, 4.0, 0.05, "Combattimento"],
	[&"shock_sensitivity", "Sensibilità allo shock", 0.0, 3.0, 0.05, "Combattimento"],
	[&"stability", "Stabilità", 0.0, 1.0, 0.05, "Equilibrio"],
	[&"balance_strength", "Forza equilibrio", 0.0, 2.0, 0.05, "Equilibrio"],
	[&"recovery_strength", "Forza recupero", 0.2, 3.0, 0.05, "Equilibrio"],
	[&"move_speed", "Velocità passo (m/s)", 0.3, 3.0, 0.05, "Equilibrio"],
	[&"gravity", "Gravità (m/s²)", 0.0, 20.0, 0.1, "Mondo"],
	[&"time_scale", "Scala temporale", 0.05, 1.5, 0.05, "Mondo"],
	[&"physics_quality", "Qualità fisica (0-2)", 0.0, 2.0, 1.0, "Mondo"],
]

var _defaults := {}


func _ready() -> void:
	for p: Array in PARAMS:
		_defaults[p[0]] = get(p[0])


func set_param(param: StringName, value: float) -> void:
	if is_equal_approx(get(param), value):
		return
	set(param, value)
	changed.emit(param)


func reset_to_defaults() -> void:
	for param: StringName in _defaults:
		set_param(param, _defaults[param])


func save_to_disk() -> Error:
	var cfg := ConfigFile.new()
	for p: Array in PARAMS:
		cfg.set_value("tuning", p[0], get(p[0]))
	return cfg.save(SAVE_PATH)


func load_from_disk() -> Error:
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	if err != OK:
		return err
	for p: Array in PARAMS:
		set_param(p[0], clampf(cfg.get_value("tuning", p[0], get(p[0])), p[2], p[3]))
	return OK
