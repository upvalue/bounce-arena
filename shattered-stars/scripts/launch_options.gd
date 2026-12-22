class_name LaunchOptions


## A setting given when the game was started: `-- --wave=3` on desktop, `?wave=3` on the web.
static func read(option_name: String, otherwise := "") -> String:
	if OS.has_feature("web"):
		var value: Variant = JavaScriptBridge.eval(
				"new URLSearchParams(location.search).get('%s') || ''" % option_name)
		return value if value is String and value != "" else otherwise
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--%s=" % option_name):
			return argument.get_slice("=", 1)
	return otherwise
