class_name Icon
extends TextureRect
## A small picture for an upgrade or anything else on screen. They are in assets/ui/icons/,
## named after the item.

const FILE := "res://assets/ui/icons/%s.svg"


static func create(id: String, side: float) -> Icon:
	var icon := Icon.new()
	if ResourceLoader.exists(FILE % id):
		icon.texture = load(FILE % id)
	icon.custom_minimum_size = Vector2.ONE * side
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
