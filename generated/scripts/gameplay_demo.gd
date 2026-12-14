extends Node3D

@export var camera_follow_speed: float = 8.0
@export var camera_offset: Vector3 = Vector3(10.0, 12.0, 10.0)

@onready var _player: Node3D = $Player
@onready var _slime: Node3D = $Slime
@onready var _camera: Camera3D = $Camera3D
@onready var _player_health_label: Label = $HUD/PlayerHealth
@onready var _slime_status_label: Label = $HUD/SlimeStatus
@onready var _message_label: Label = $HUD/Message


func _ready() -> void:
	_player.connect(
		"health_changed",
		Callable(self, "_on_player_health_changed")
	)
	_player.connect(
		"respawn_started",
		Callable(self, "_on_player_respawn_started")
	)
	_player.connect(
		"respawned",
		Callable(self, "_on_player_respawned")
	)
	_slime.connect(
		"health_changed",
		Callable(self, "_on_slime_health_changed")
	)
	_slime.connect(
		"mode_changed",
		Callable(self, "_refresh_slime_status")
	)
	_slime.connect(
		"respawned",
		Callable(self, "_on_slime_respawned")
	)
	_camera.make_current()
	_refresh_player_health(int(_player.get("health")), int(_player.get("max_health")))
	_refresh_slime_status()
	_camera.global_position = _player.global_position + camera_offset
	_camera.look_at(_player.global_position + Vector3(0.0, 0.8, 0.0), Vector3.UP)
	_message_label.text = "敵を倒して、攻撃を避けよう。"


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var camera_target := _player.global_position + Vector3(0.0, 0.8, 0.0)
	var target_position := camera_target + camera_offset
	var weight := 1.0 - exp(-camera_follow_speed * delta)
	_camera.global_position = _camera.global_position.lerp(target_position, weight)
	_camera.look_at(camera_target, Vector3.UP)
	_refresh_slime_status()


func _on_player_health_changed(current_health: int, maximum_health: int) -> void:
	_refresh_player_health(current_health, maximum_health)


func _on_player_respawn_started() -> void:
	_message_label.text = "プレイヤー撃破。3秒後に再出現します。"


func _on_player_respawned() -> void:
	_message_label.text = "プレイヤーが再出現しました。"


func _on_slime_health_changed(_current_health: int, _maximum_health: int) -> void:
	_refresh_slime_status()


func _on_slime_respawned() -> void:
	_message_label.text = "スライムが再出現しました。"
	_refresh_slime_status()


func _refresh_player_health(current_health: int, maximum_health: int) -> void:
	_player_health_label.text = "プレイヤー HP: %d / %d" % [
		current_health,
		maximum_health
	]


func _refresh_slime_status(_mode_name: String = "") -> void:
	if not is_instance_valid(_slime):
		return
	var current_health := int(_slime.get("health"))
	var maximum_health := int(_slime.get("max_health"))
	var mode_text := "撃破・再出現待ち" if bool(_slime.get("is_dead")) \
		else str(_slime.call("get_mode_name"))
	_slime_status_label.text = "スライム: %s  HP: %d / %d" % [
		mode_text,
		current_health,
		maximum_health
	]
