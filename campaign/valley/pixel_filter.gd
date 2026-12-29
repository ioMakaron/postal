extends ColorRect
## Optional world-only post effect. UI and maps live on higher canvas layers.
const LABELS=["Выкл","2×2","3×3","4×4"]
func _init():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	material=ShaderMaterial.new()
	material.shader=preload("res://campaign/valley/retro.gdshader")
	configure(0)

func configure(index:int):
	visible=index>0
	material.set_shader_parameter("block",float(clampi(index+1,1,4)))

static func read_index(settings:ConfigFile)->int:
	var index=settings.get_value("graphics","pixel_filter",0)
	return clampi(index,0,3) if index is int else 0
