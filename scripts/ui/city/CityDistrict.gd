class_name CityDistrict
extends RefCounted
## Estado de apresentação de um distrito (dados vêm do CityAssetRegistry).

var id := ""
var data: Dictionary = {}
var hotspot: CityHotspot
var status_text := ""
var alert := false


func _init(d: Dictionary) -> void:
	data = d
	id = String(d["id"])


func functional() -> bool:
	return int(data.get("tab", -1)) >= 0


func tab() -> int:
	return int(data.get("tab", -1))
