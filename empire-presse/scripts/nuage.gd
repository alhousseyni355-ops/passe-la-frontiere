class_name Nuage
extends RefCounted
## La partie gardée par la page web : sur le téléphone, et en ligne quand la page le permet (voir web/index.html).
## Hors du navigateur, ces fonctions ne font rien : la partie est dans un fichier.

static func web() -> bool:
	return OS.has_feature("web")


static func _js(code: String) -> Variant:
	return JavaScriptBridge.eval("window.EP ? EP.%s : ''" % code, true)


## La page a-t-elle fini de chercher la partie en ligne ?
static func pret() -> bool:
	return not web() or str(_js("pret()")) != "non"


## La partie la plus récente que la page connaît, ou null.
static func lire() -> Variant:
	if not web():
		return null
	return decoder(str(_js("lire()")))


## La partie gardée en ligne, si elle a répondu après le départ et si elle est plus récente que celle qu'on joue.
static func tardif(charge_le: int) -> Variant:
	if not web():
		return null
	return decoder(str(_js("tardif(%d)" % charge_le)))


static func ecrire(d: Dictionary) -> void:
	if web():
		_js("ecrire('%s',%d)" % [coder(d), d.sauve])


## Où en est la sauvegarde en ligne ? "oui", "attente" ou "non"
static func en_ligne() -> String:
	return str(_js("etat()")) if web() else ""


## Le jeu est affiché : la page enlève l'écran d'ouverture.
static func affiche() -> void:
	if web():
		_js("affiche()")


## La place prise par l'encoche en haut et la barre du bas, en part de la hauteur de l'écran (jeu posé sur l'écran d'accueil).
static func marges() -> Vector2:
	var m := str(_js("marges()")).split(";") if web() else PackedStringArray()
	return Vector2(float(m[0]), float(m[1])) if m.size() == 2 else Vector2.ZERO


static func musique(oui: bool) -> void:
	if web():
		_js("musique(%s)" % ("true" if oui else "false"))


static func coder(d: Dictionary) -> String:
	var b := var_to_bytes(d)
	return "%d.%s" % [b.size(), Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE))]


static func decoder(t: String) -> Variant:
	var n := int(t.get_slice(".", 0))
	if n < 8 or n > 4000000 or not "." in t:
		return null
	var b := Marshalls.base64_to_raw(t.get_slice(".", 1)).decompress(n, FileAccess.COMPRESSION_DEFLATE)
	return bytes_to_var(b) if b.size() == n else null
