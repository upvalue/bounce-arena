class_name DebugOptions
## Switches for testing, shown on the pause screen in wizard mode. They last until the game is
## closed. To add one, add a variable here and a line to LABELS.

const LABELS: Dictionary[String, String] = {
	"bullet_path": "Show where your shots will go",
	"no_damage": "Take no damage",
}

## Lets you change your character, items and wave from the pause screen, and carry on after dying.
## Off unless the game is started with --wizard, and never saved.
static var wizard_mode := false
## Whether the menus show the switch for it, and Playtest. Also only with --wizard.
static var wizard_allowed := false

static var bullet_path := false
static var no_damage := false


static func allow_wizard_mode() -> void:
	wizard_allowed = true
	wizard_mode = true


static func set_wizard_mode(on: bool) -> void:
	wizard_mode = on
	if not on:
		bullet_path = false
		no_damage = false
