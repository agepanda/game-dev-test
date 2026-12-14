extends SceneTree

const GAMEPLAY_SCENE: PackedScene = preload("res://scenes/gameplay_demo.tscn")

var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var game: Node3D = GAMEPLAY_SCENE.instantiate()
	root.add_child(game)
	await process_frame

	var player: CharacterBody3D = game.get_node("Player") as CharacterBody3D
	var slime: CharacterBody3D = game.get_node("Slime") as CharacterBody3D
	_check("gameplay scene instantiates player and slime", player != null and slime != null)
	if player == null or slime == null:
		quit(1)
		return

	var start_position := player.global_position
	_send_key(KEY_D, true)
	await create_timer(0.25).timeout
	_send_key(KEY_D, false)
	_check("WASD moves the player", player.global_position.x > start_position.x + 0.5)

	var aim_target := player.global_position + Vector3(-5.0, 0.0, 3.0)
	player.call("aim_at_world_position", aim_target)
	var expected_direction := Vector3(
		aim_target.x - player.global_position.x,
		0.0,
		aim_target.z - player.global_position.z
	).normalized()
	var facing_direction := -player.global_transform.basis.z
	_check(
		"player faces the cursor target",
		facing_direction.dot(expected_direction) > 0.98
	)

	player.global_position = Vector3.ZERO
	slime.global_position = Vector3(4.0, 0.0, 2.0)
	await physics_frame
	_check(
		"slime enters chase range",
		str(slime.call("get_mode_name")) == "追跡"
	)
	var bounce_start := (slime.get_node("Visual") as Node3D).position.y
	await create_timer(0.2).timeout
	var bounce_end := (slime.get_node("Visual") as Node3D).position.y
	_check("slime bounces while moving", absf(bounce_end - bounce_start) > 0.02)

	player.global_position = Vector3(-20.0, 0.0, 0.0)
	await create_timer(0.1).timeout
	_check(
		"slime returns to patrol beyond disengage range",
		str(slime.call("get_mode_name")) == "巡回"
	)

	slime.set_physics_process(false)
	player.global_position = Vector3.ZERO
	slime.global_position = Vector3(4.0, 0.0, 0.0)
	var slime_health_before := int(slime.get("health"))
	var attack_started: bool = player.call(
		"fire_at_world_position",
		slime.global_position
	)
	await create_timer(0.35).timeout
	_check("player fires a projectile", attack_started)
	_check(
		"player projectile damages the slime",
		int(slime.get("health")) == slime_health_before - 25
	)

	slime.global_position = Vector3(1.2, 0.0, 0.0)
	slime.set_physics_process(true)
	var player_health_before := int(player.get("health"))
	await create_timer(1.2).timeout
	_check(
		"slime attacks the player in range",
		int(player.get("health")) < player_health_before
	)

	slime.set_physics_process(false)
	slime.call("take_damage", 1000)
	player.call("take_damage", 1000)
	await create_timer(3.2).timeout
	_check(
		"slime respawns with full health at its spawn",
		not bool(slime.get("is_dead"))
			and int(slime.get("health")) == int(slime.get("max_health"))
			and slime.global_position.distance_to(Vector3(4.0, 0.0, 2.0)) < 0.1
	)
	_check(
		"player respawns with full health at spawn",
		not bool(player.get("is_dead"))
			and int(player.get("health")) == int(player.get("max_health"))
			and player.global_position.distance_to(Vector3.ZERO) < 0.1
	)
	if "--force-fail" in OS.get_cmdline_user_args():
		_check("intentional failure probe", false)

	print("[GameplayTest] failures=%d" % _failures)
	quit(1 if _failures > 0 else 0)


func _send_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _check(test_name: String, condition: bool) -> void:
	if condition:
		print("[PASS] " + test_name)
	else:
		_failures += 1
		printerr("[FAIL] " + test_name)
