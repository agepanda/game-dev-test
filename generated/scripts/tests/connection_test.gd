extends Node
## 暫定実装: シグナル・ノード参照と既存シーン読込のスモークテスト。
## ネットワーク等の接続確認は未実装(Issue未確定事項 #1, #3, #5, #6, #10 の回答待ち)。
## 実行方法と対象シーンはREADME.mdを参照。
## 終了コード: 0=全件PASS / 1=失敗あり。既定で終了し、--keep-open指定時のみ残る。

signal test_signal(value: int)

const SLIME_SCENE_PATH: String = 'res://scenes/slime.tscn'

var _pass_count: int = 0
var _fail_count: int = 0
var _received_value: int = 0
var _received_count: int = 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var code: int = run_all('--force-fail' in args)
	if '--keep-open' not in args:
		get_tree().quit(code)


## 全テストを実行し、終了コード(0/1)を返す。
func run_all(force_fail: bool = false) -> int:
	_pass_count = 0
	_fail_count = 0
	print('[ConnectionTest] 開始 (暫定: シグナル/ノード参照/シーン読込)')
	_test_signal_connection()
	_test_node_reference()
	_test_project_scene()
	_test_failure_detection()
	if force_fail:
		_check('forced failure (--force-fail)', false)
	print('[ConnectionTest] 結果: PASS=%d FAIL=%d' % [_pass_count, _fail_count])
	return _exit_code(_fail_count)


func _check(test_name: String, condition: bool) -> void:
	if condition:
		_pass_count += 1
		print('[PASS] ' + test_name)
	else:
		_fail_count += 1
		print('[FAIL] ' + test_name)


func _exit_code(fail_count: int) -> int:
	return 0 if fail_count == 0 else 1


func _on_test_signal(value: int) -> void:
	_received_value = value
	_received_count += 1


func _test_signal_connection() -> void:
	_received_value = 0
	_received_count = 0
	test_signal.connect(_on_test_signal)
	_check('signal: connect', test_signal.is_connected(_on_test_signal))
	test_signal.emit(42)
	_check('signal: receive value', _received_value == 42 and _received_count == 1)
	# 後始末はこのテスト内で完結させる
	if test_signal.is_connected(_on_test_signal):
		test_signal.disconnect(_on_test_signal)
	_check('signal: disconnect', not test_signal.is_connected(_on_test_signal))
	test_signal.emit(7)
	_check('signal: no receive after disconnect', _received_value == 42 and _received_count == 1)


func _test_node_reference() -> void:
	var child: Node = Node.new()
	child.name = 'TestChild'
	add_child(child)
	_check('node: get_node_or_null finds child', get_node_or_null('TestChild') == child)
	remove_child(child)
	child.free()
	_check('node: child removed', get_node_or_null('TestChild') == null)


func _test_project_scene() -> void:
	_check('scene: project scene exists', ResourceLoader.exists(SLIME_SCENE_PATH))
	if not ResourceLoader.exists(SLIME_SCENE_PATH):
		return

	var scene_resource: Resource = ResourceLoader.load(SLIME_SCENE_PATH)
	_check('scene: project scene loads', scene_resource is PackedScene)
	if not scene_resource is PackedScene:
		return

	var instance: Node = (scene_resource as PackedScene).instantiate()
	_check('scene: project scene instantiates', instance != null)
	if instance != null:
		_check('scene: expected Slime root node', instance.name == 'Slime')
		instance.free()


## 確認するテスト結果を実際に使う終了コードへ変換する処理を検証する。
func _test_failure_detection() -> void:
	_check('self-check: success returns zero', _exit_code(0) == 0)
	_check('self-check: failure returns non-zero', _exit_code(1) == 1)
