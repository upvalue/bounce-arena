class_name Item
## Something you can pick up. They are listed in content/items.gd.

var id := ""
var title := ""
var text := ""
## Changes to the gun: amounts to add, and amounts to multiply by.
var add := {}
var times := {}
var heal := 0
var max_health := 0
var armor := 0
## Not offered again once you have this many. 0 means no limit.
var most := 0
## Whether it can be one of the choices after a wave. Health items only drop from enemies.
var offered := true


static func create(item_id: String) -> Item:
	var item := Item.new()
	item.id = item_id
	Content.fill(item, Items.ALL[item_id])
	return item


## Healing with nothing else, which is wasted at full health.
func only_heals() -> bool:
	return heal > 0 and add.is_empty() and times.is_empty() and max_health == 0 and armor == 0
