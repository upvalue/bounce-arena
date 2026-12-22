class_name Hud
extends CanvasLayer
## What is shown while playing: one thin row along the top, over the arena's far wall, with
## health, upgrades and the wave. A boss's health goes just under it. Runs while paused too,
## so changes made from the pause screen show at once.

const ICON := 26.0
## How faint an ability's icon gets while it recharges.
const USED := 0.25

var _shown: Array[Item] = []

@onready var _arena: Arena = get_parent()
@onready var _health: HealthBar = $Row/Health
@onready var _upgrades: HBoxContainer = $Row/Upgrades
@onready var _progress: Label = $Row/Progress
@onready var _boss_bar: ProgressBar = $BossBar


func _process(_delta: float) -> void:
	var player := _arena.player
	_health.show_health(player.health, player.max_health, player.armor)
	if player.items != _shown:
		_shown = player.items.duplicate()
		_list_upgrades(player)
	# Read by name, so this works with or without abilities in the game.
	var ability: Variant = player.get("ability")
	if ability != null and _upgrades.has_node(ability.item.id):
		_upgrades.get_node(ability.item.id).modulate.a = 1.0 if ability.charge() >= 1.0 \
				else lerpf(USED, 0.7, ability.charge())
	_progress.text = "%s    %s" % ["Practice" if _arena.stage == Arena.Stage.PRACTICE
			else "Wave %d of %d" % [_arena.wave_number, Waves.ALL.size()], _arena.clock()]
	var bosses := _arena.enemies().filter(func(enemy: Enemy) -> bool: return enemy.boss)
	_boss_bar.visible = not bosses.is_empty()
	if not bosses.is_empty():
		_boss_bar.max_value = bosses[0].full_health
		_boss_bar.value = bosses[0].health


func _list_upgrades(player: Player) -> void:
	for child in _upgrades.get_children():
		_upgrades.remove_child(child)
		child.queue_free()
	for item in player.different_items():
		var icon := Icon.create(item.id, ICON)
		icon.name = item.id
		_upgrades.add_child(icon)
		var count := player.count_of(item.id)
		if count > 1:
			var number := Label.new()
			number.text = str(count)
			number.add_theme_font_size_override("font_size", 16)
			number.add_theme_constant_override("outline_size", 6)
			number.add_theme_color_override("font_outline_color", Color.BLACK)
			number.position = Vector2(ICON - 7.0, ICON - 16.0)
			icon.add_child(number)
