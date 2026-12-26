class_name Item
## Something you can pick up. They are listed in content/items.gd, and scripts/item_changes.gd
## has any changes made while playing.

var id := ""
var title := ""
var text := ""
## Changes to the gun: amounts to add, and amounts to multiply by.
var add := {}
var times := {}
var heal := 0
var max_health := 0
var armor := 0
## Seconds before it disappears from the floor. 0 means never.
var lasts := 0.0
## Gives an ability with this script in scripts/abilities/, in place of any other.
var ability := ""
## Changes to the ability's own numbers.
var settings := {}
## Not offered again once you have this many. 0 means no limit.
var most := 0
## A new kind of shot. These are the choice after a boss, and at no other time.
var projectile := false
## Offered when there are too few upgrades left to make up the choice.
var filler := false
## Whether it can be one of the choices after a wave. Health items only drop from enemies.
var offered := true


static func create(item_id: String) -> Item:
	var item := Item.new()
	item.id = item_id
	Content.fill(item, ItemChanges.entry(item_id))
	return item


## Healing with nothing else, which is wasted at full health.
func only_heals() -> bool:
	return heal > 0 and ability.is_empty() and add.is_empty() and times.is_empty() and max_health == 0 and armor == 0
