extends Node
func _ready() -> void:
	var m := Terrain3DMaterial.new()
	var names: Array = []
	for p in m.get_property_list():
		if p["usage"] & PROPERTY_USAGE_EDITOR:
			names.append(p["name"])
	print("MATERIAL_PROPS ", names)
	get_tree().quit()
