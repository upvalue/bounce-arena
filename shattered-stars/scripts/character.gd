class_name Character
## A starting setup for the player. They are listed in content/characters.gd.

var title := ""
var text := ""
var health := 10
var speed := 7.0
var gun := {}
var items: Array[String] = []


static func create(id: String) -> Character:
	var character := Character.new()
	Content.fill(character, Characters.ALL[id])
	return character
