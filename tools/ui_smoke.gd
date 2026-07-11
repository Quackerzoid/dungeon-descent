extends SceneTree
## Headless UI smoke test for the combat scene (Task 14).
## Run: godot --headless -s res://tools/ui_smoke.gd
## -s mode never registers autoloads, so we add RunState/ContentDB to /root
## by name first (autoload identifier lookups resolve against /root children).

var _fails := 0
var _ran := false


func _check(cond: bool, what: String) -> void:
	if cond:
		print("  ok: %s" % what)
	else:
		_fails += 1
		printerr("  FAIL: %s" % what)


func _initialize() -> void:
	var content_db: Node = load("res://scripts/run/content_db.gd").new()
	content_db.name = "ContentDB"
	root.add_child(content_db)
	var run_state: Node = load("res://scripts/run/run_state.gd").new()
	run_state.name = "RunState"
	root.add_child(run_state)


## Root only becomes ready once the main loop starts, so the scene's _ready
## (and thus its debug boot) can't run inside _initialize — do it per-frame.
func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	_run_smoke()
	return true


func _run_smoke() -> void:
	var content_db: Node = root.get_node("ContentDB")
	var run_state: Node = root.get_node("RunState")
	var scene: Control = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)

	print("UI smoke: combat scene")
	_check(scene.engine != null, "engine initialised via debug boot")
	_check(scene.engine.player.is_player, "player combatant built")
	_check(scene.engine.enemies.size() >= 1, "at least one enemy spawned")
	_check(scene._log.get_parsed_text().length() > 0, "combat log has opening lines")

	# Simulate: press Attack, then click the first enemy panel (target chosen).
	var enemy: Combatant = scene.engine.enemies[0]
	var hp_before: int = enemy.hp
	var log_before: int = scene._log.get_parsed_text().length()
	scene._on_attack_pressed()
	_check(scene._selecting_target, "attack enters target-selection mode")
	scene._target_chosen(enemy)
	_check(scene._action_used, "attack consumed the action")
	_check(scene._log.get_parsed_text().length() > log_before, "log grew after attack")
	_check(enemy.hp <= hp_before, "enemy HP did not increase")
	_check(scene._btn_attack.disabled, "Attack button disabled after acting")
	_check(not scene._btn_end.disabled, "End Turn stays available")

	# Popups open and populate.
	scene._on_abilities_pressed()
	_check(scene._popup_panel.visible, "abilities popup opens")
	_check(scene._popup_list.get_child_count() > 1, "abilities popup has entries")
	scene._close_popup()

	scene._on_items_pressed()
	_check(scene._popup_panel.visible, "items popup opens")
	scene._close_popup()

	# Use a bonus-action consumable (debug boot stocks a health potion).
	var potion: ConsumableData = content_db.get_consumable("health_potion")
	if potion != null and scene.engine != null and not scene.engine.is_over():
		var count_before: int = run_state.consumables.size()
		scene._use_item(potion)
		_check(run_state.consumables.size() == count_before - 1, "consumable removed from inventory")
		_check(scene._bonus_used, "potion consumed the bonus action")

	# End turn — enemy acts, play returns to the player (or combat ends).
	if not scene.engine.is_over() and not scene.engine.pending_trauma:
		scene._on_end_turn_pressed()
		_check(scene.engine.pending_trauma
			or scene.engine.is_over()
			or scene.engine.current_actor() == scene.engine.player,
			"after End Turn, control returns to player (or combat resolved)")

	# Trauma modal wiring: force a broken meter and show the modal.
	if not scene.engine.is_over():
		scene.engine.player.resolve.value = 0
		scene.engine.pending_trauma = true
		scene._resume_after_trauma = ""
		scene._show_trauma_modal()
		_check(scene._trauma_layer != null, "trauma modal shown")
		scene._on_trauma_chosen("battle_scarred")
		_check(not scene.engine.pending_trauma, "trauma resolved via engine")
		_check(scene.engine.player.traumas.has("battle_scarred"), "trauma recorded on combatant")
		_check(scene.engine.player.resolve.value > 0, "resolve steadied after trauma")

	if _fails == 0:
		print("UI SMOKE PASS")
	else:
		printerr("UI SMOKE FAIL (%d)" % _fails)
	quit(1 if _fails > 0 else 0)
