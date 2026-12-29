extends RefCounted
## Local weather shared by Valley's sky, vegetation and precipitation.
## For a moving texture, subtract layer displacement from world XZ in metres.
const STEP := 1.0 / 120.0
const PREVAILING := Vector2(1.0, 0.24)

var low := Vector2.ZERO
var middle := Vector2.ZERO
var high := Vector2.ZERO
var velocity := Vector2.ZERO
var gust := 1.0
var humidity := 0.0
var growth := 0.0
var rain := 0.0
var _time := 0.0
var _remainder := 0.0

func _init() -> void:
	settle(Vector3.ZERO)

## Instant palette previews must not rewind the wind or teleport any clouds.
func settle(weather: Vector3) -> void:
	_update(weather, true)

## Fixed ticks make the same weather sequence repeatable at different frame rates.
func advance(delta: float, weather: Vector3) -> void:
	_remainder += maxf(delta, 0.0)
	var ticks := floori((_remainder + 1e-10) / STEP)
	_remainder -= ticks * STEP
	for i in ticks:
		_time += STEP
		_update(weather, false)
		low += velocity * STEP
		# Vertical wind shear. Short gusts weaken higher up, mean speed increases.
		middle += velocity.rotated(0.23) * (STEP * (0.65 + 1.1 / gust))
		high += velocity.rotated(0.49) * (STEP * (0.35 + 2.45 / gust))

func _update(weather: Vector3, instant: bool) -> void:
	var storm := clampf(weather.z, 0.0, 1.0)
	var lift := 1.0 - 0.42 * weather.x - 0.82 * weather.y
	var front := 0.06 * sin(_time * 0.037) + 0.035 * sin(_time * 0.105)
	var moisture := lerpf(0.54 + front, 1.0, storm)
	humidity = _approach(humidity, moisture, 0.72, instant)
	# Cumulus grows with surface heating and moisture. A wet front supplies
	# lift even at night. Rain follows condensation and fades before clearing.
	var cover := smoothstep(0.24, 0.96, humidity) * lerpf(lift, 1.0, storm)
	growth = _approach(growth, cover, 0.85 if cover > growth else 2.8, instant)
	var precipitation := storm * smoothstep(0.54, 0.93, growth)
	rain = _approach(rain, precipitation, 0.42, instant)

	var pulse := 0.5 + 0.32 * sin(_time * 1.37) + 0.18 * sin(_time * 2.19)
	var breeze := lerpf(1.0, 1.78, storm) + pulse * lerpf(0.27 * lift, 0.42, storm)
	gust = _approach(gust, breeze, 0.28, instant)
	var turn := 0.11 * sin(_time * 0.067) + 0.05 * sin(_time * 0.36)
	velocity = PREVAILING.normalized().rotated(turn) * (5.5 * gust)

func _approach(current: float, target: float, seconds: float, instant: bool) -> float:
	return target if instant else lerpf(current, target, 1.0 - exp(-STEP / seconds))
