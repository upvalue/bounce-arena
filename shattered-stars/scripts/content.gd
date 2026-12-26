class_name Content
## Turns an entry in content/ into an object, and complains about misspelt settings.


static func fill(object: Object, settings: Dictionary) -> void:
	for setting: String in settings:
		if not setting in object:
			push_error("There is no setting called '%s'" % setting)
			continue
		var value: Variant = settings[setting]
		if value is Array:
			object.get(setting).assign(value)
		else:
			object.set(setting, value)
