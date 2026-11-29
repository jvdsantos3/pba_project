extends RefCounted
# Game languages. The English text written in the scripts is the translation key; each other language
# is a JSON file in res://data/i18n/<locale>.json mapping that English text to its translation.
# Godot then translates every Label by itself (auto translate), and code that formats or draws text
# calls tr() on the English text. Text without an entry stays in English.

const LOCALES: = ["en", "pt_BR"]
const NAMES: = ["English", "Português (BR)"]
const DIR: = "res://data/i18n/"

static var _installed: = false


static func install() -> void:
	if _installed:
		return
	_installed = true
	for locale in LOCALES:
		var path: String = DIR + locale + ".json"
		if not FileAccess.file_exists(path):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			push_warning("[i18n] %s is not a JSON object" % path)
			continue
		var t: = Translation.new()
		t.locale = locale
		for key in parsed:
			if not String(key).begins_with("_"):
				t.add_message(String(key), String(parsed[key]))
		TranslationServer.add_translation(t)


static func apply(index: int) -> void:
	install()
	TranslationServer.set_locale(LOCALES[clampi(index, 0, LOCALES.size() - 1)])


# The language to start with when the player never chose one: Portuguese on a Portuguese system.
static func default_index() -> int:
	return 1 if OS.get_locale_language() == "pt" else 0
