class_name Looks
## The factions: which palette rows each one owns, and how its rooms are lit.
## The colours themselves are in palette.py, 16 rows of 16 shades.

enum Row { IRON, PLAYER, FLESH, PLATE, RUST, MOLTEN, HULL, COPPER, PHOSPHOR,
		STONE, METAL, ROSE, BONE, INK, BLOOD, BULLETS }

## The same in every room, so players only learn them once. Nothing else may use them.
const BULLET := {"shot": "8ff0ff", "danger": "fff01f", "enemy_shot": "ff4436", "edge": "050308"}
const PLAYER := ["a8d0f4", 0.6, "98e0ff", "4a8cc8"]

## rows: main, second (rust, for example), trim, glow.   enemy: tint, amount, glow, edge colour.
const ALL := {
	"slagworks": {
		"title": "Slagworks", "textures": ["slag_floor", "slag_wall"],
		"rows": [Row.PLATE, Row.RUST, Row.IRON, Row.MOLTEN], "trim_row": 2, "cover_row": 2,
		"ambient": ["a8a4a8", 0.42], "sun": ["ffeedd", 0.62], "lamps": ["ffb070", "ff9a58"], "lamp_energy": 0.8,
		"glow": "b03c10", "background": "060403",
		"enemy": ["ff5a20", 0.75, "ffd080", "e03408"],
	},
	"drowned": {
		"title": "Drowned hull", "textures": ["hull_floor", "hull_wall"],
		"rows": [Row.HULL, Row.COPPER, Row.IRON, Row.PHOSPHOR], "trim_row": 2, "cover_row": 1,
		"ambient": ["9cc0c4", 0.45], "sun": ["dcf4e8", 0.62], "lamps": ["7ce8c4", "e8d0a0"], "lamp_energy": 0.7,
		"glow": "2a8c70", "background": "020506",
		"enemy": ["ffc49a", 0.85, "b6f7cf", "e08850"],
	},
	"reliquary": {
		"title": "Star reliquary", "textures": ["reliquary_floor", "reliquary_wall"],
		"rows": [Row.STONE, Row.METAL, Row.STONE, Row.ROSE], "trim_row": 1, "cover_row": 0,
		"ambient": ["c0b4d4", 0.45], "sun": ["fff2ec", 0.6], "lamps": ["ffb0cc", "dcd4f4"], "lamp_energy": 0.7,
		"glow": "9c2c5c", "background": "040308",
		"enemy": ["f04470", 0.75, "ffd4d8", "d82c60"],
	},
	"bonefield": {
		"title": "Bonefield", "textures": ["bone_floor", "bone_wall"],
		"rows": [Row.BONE, Row.INK, Row.INK, Row.BLOOD], "trim_row": 1, "cover_row": 1,
		"ambient": ["a09cb4", 0.3], "sun": ["fff0dc", 0.27], "lamps": ["fff0d8", "ffe0c8"], "lamp_energy": 0.28,
		"glow": "a82824", "background": "08070b",
		"enemy": ["34303c", 0.9, "ff5a48", "a01820"],
	},
}
