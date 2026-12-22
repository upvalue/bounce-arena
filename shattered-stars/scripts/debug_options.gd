class_name DebugOptions
## Switches for testing, shown on the pause screen. They last until the game is closed.
## To add one, add a variable here and a line to LABELS.

const LABELS: Dictionary[String, String] = {
	"bullet_path": "Show where your shots will go",
	"no_damage": "Take no damage",
}

static var bullet_path := false
static var no_damage := false
