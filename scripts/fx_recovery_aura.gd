extends AnimatedSprite2D


@export var aura_type: String = ""
@export var max_lifetime: float = 9.0

const FADE_IN_TIME := 0.15
const FADE_OUT_TIME := 0.25

var _age: float = 0.0
var _stopping: bool = false
var _fade_out_left: float = FADE_OUT_TIME


func _ready() -> void:
	modulate.a = 0.0
	play(&"loop")
	if aura_type != "":
		var host: Node = get_parent()
		if host and "_ally_aura_fx" in host:
			var registry: Dictionary = host.get("_ally_aura_fx")
			if not (registry.has(aura_type) and is_instance_valid(registry[aura_type])):
				registry[aura_type] = self


func stop_aura() -> void:
	_stopping = true


func _process(delta: float) -> void:
	_age += delta
	if not _stopping and max_lifetime > 0.0 and _age >= max_lifetime:
		_stopping = true
	if _stopping:
		_fade_out_left -= delta
		modulate.a = minf(modulate.a, clampf(_fade_out_left / FADE_OUT_TIME, 0.0, 1.0))
		if _fade_out_left <= 0.0:
			queue_free()
		return
	modulate.a = clampf(_age / FADE_IN_TIME, 0.0, 1.0)
