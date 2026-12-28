extends Node
func _ready() -> void:
	var t := Terrain3DTextureAsset.new()
	var names: Array = []
	for p in t.get_property_list():
		if p["usage"] & PROPERTY_USAGE_EDITOR:
			names.append(p["name"])
	print("TEXASSET_PROPS ", names)
	var a := Terrain3DAssets.new()
	var an: Array = []
	for p in a.get_property_list():
		if p["usage"] & PROPERTY_USAGE_EDITOR:
			an.append(p["name"])
	print("ASSETS_PROPS ", an)
	get_tree().quit()
