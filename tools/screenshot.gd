extends SceneTree
## Screenshot helper (Task 25). Instantiates a scene, waits a few frames and
## saves the viewport to user://shot_<name>.png, then quits.
## -s mode never registers autoloads, so ContentDB/RunState are added to /root
## by name first (same pattern as the smoke tools).
##
## NOTE: with --headless Godot uses the dummy rendering server and the capture
## comes out blank — run windowed (briefly) instead:
##   godot --rendering-driver opengl3 -s res://tools/screenshot.gd -- res://scenes/main_menu.tscn main_menu

const CAPTURE_FRAME := 12
const ACTION_FRAME := 6

var _frames := 0
var _scene_added := false
var _scene_path := ""
var _shot_name := "scene"
## Optional third user arg (Task 26): a zero-argument method to call on the
## scene a few frames before capture, e.g. _on_items_pressed to open the
## Items popup on the combat screen.
var _action := ""


func _initialize() -> void:
	var content_db: Node = load("res://scripts/run/content_db.gd").new()
	content_db.name = "ContentDB"
	root.add_child(content_db)
	var run_state: Node = load("res://scripts/run/run_state.gd").new()
	run_state.name = "RunState"
	root.add_child(run_state)

	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		_scene_path = args[0]
	if args.size() >= 2:
		_shot_name = args[1]
	elif _scene_path != "":
		_shot_name = _scene_path.get_file().get_basename()
	if args.size() >= 3:
		_action = args[2]


func _process(_delta: float) -> bool:
	if not _scene_added:
		_scene_added = true
		root.size = Vector2i(1152, 648)
		if _scene_path == "" or not ResourceLoader.exists(_scene_path, "PackedScene"):
			printerr("screenshot: scene not found: %s" % _scene_path)
			quit(1)
			return true
		var scene: Node = (load(_scene_path) as PackedScene).instantiate()
		root.add_child(scene)
		return false

	_frames += 1
	if _frames == ACTION_FRAME and _action != "":
		# The scene is the last child added to root (after ContentDB/RunState).
		var scene: Node = root.get_child(root.get_child_count() - 1)
		if scene.has_method(_action):
			scene.call(_action)
		else:
			printerr("screenshot: scene has no method '%s'" % _action)
	if _frames < CAPTURE_FRAME:
		return false

	var img: Image = root.get_texture().get_image()
	var out := "user://shot_%s.png" % _shot_name
	var err := img.save_png(out)
	if err != OK:
		printerr("screenshot: save failed (%d)" % err)
		quit(1)
		return true
	print("screenshot saved: %s" % ProjectSettings.globalize_path(out))
	quit(0)
	return true
