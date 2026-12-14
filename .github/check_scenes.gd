extends SceneTree


func _initialize() -> void:
	var main_scene := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	var ok := true
	if not main_scene.is_empty():
		ok = _load_scene(main_scene)
	if not _check_directory("res://"):
		ok = false
	quit(0 if ok else 1)


func _check_directory(path: String) -> bool:
	var directory := DirAccess.open(path)
	if directory == null:
		push_error("ディレクトリを開けません: " + path)
		return false
	var ok := true
	for file in directory.get_files():
		if file.get_extension().to_lower() in ["tscn", "scn"] and not _load_scene(path.path_join(file)):
			ok = false
	for child in directory.get_directories():
		if not child.begins_with(".") and not _check_directory(path.path_join(child)):
			ok = false
	return ok


func _load_scene(path: String) -> bool:
	var resource := ResourceLoader.load(path, "PackedScene")
	if resource is PackedScene:
		return true
	push_error("シーンをロードできません: " + path)
	return false
