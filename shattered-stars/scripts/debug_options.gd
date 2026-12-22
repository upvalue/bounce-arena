class_name DebugOptions
## Switches for testing, shown on the pause screen in wizard mode. They last until the game is
## closed. To add one, add a variable here and a line to LABELS.

const LABELS: Dictionary[String, String] = {
	"bullet_path": "Show where your shots will go",
	"no_damage": "Take no damage",
}

## Lets you change your character, items and wave from the pause screen, and carry on after dying.
## On while the game is being made.
static var wizard_mode := true

static var bullet_path := false
static var no_damage := false


static func set_wizard_mode(on: bool) -> void:
	wizard_mode = on
	if not on:
		bullet_path = false
		no_damage = false
