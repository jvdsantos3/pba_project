extends Node
# A sample of the menu translations through the real translation server (headless).
func _ready() -> void:
	Settings.set_value("language", 1)
	await get_tree().process_frame
	var cases := {
		"BAG": "MOCHILA", "POKéDEX": "POKéDEX", "OPTIONS": "OPÇÕES", "SAVE": "SALVAR", "TITLE": "TÍTULO", "ATTACK": "ATAQUE", "SP. ATK": "ATQ. ESP.",
		"FIRE": "FOGO", "WATER": "ÁGUA", "Search bag...": "Buscar na mochila...", "MEDICINE": "REMÉDIOS", "TM CASE": "ESTOJO DE MT",
		"BUY": "COMPRAR", "TRAINER CARD": "CARTÃO DE TREINADOR", "RESUME": "CONTINUAR", "Move left": "Mover para a esquerda",
		"Cancel": "Cancelar", "TEXT SPEED": "VELOCIDADE DO TEXTO", "KANTO BADGES": "INSÍGNIAS DE KANTO", "BURNED": "QUEIMADO",
	}
	var fails := 0
	for en in cases:
		var got := TranslationServer.translate(en)
		var ok: bool = got == cases[en]
		fails += 0 if ok else 1
		if not ok:
			print("MTX FAIL ", en, " -> ", got)
	var fmt := TranslationServer.translate("Lv. %d") % 12
	var fmt_ok: bool = fmt == "Nv. 12"
	fails += 0 if fmt_ok else 1
	Settings.set_value("language", 0)
	await get_tree().process_frame
	var en_ok: bool = TranslationServer.translate("BAG") == "BAG" and TranslationServer.translate("Lv. %d") % 12 == "Lv. 12"
	fails += 0 if en_ok else 1
	print("MTX done failed=", fails, " samples=", cases.size() + 2)
	get_tree().quit(1 if fails > 0 else 0)
