class_name SaveStore
extends RefCounted
## Every save goes to two places. The file is written aside and then swapped in, with the
## previous one kept, so a phone that dies half way never leaves a broken save. In the
## browser a second copy goes to localStorage, which is written at once: the page may be
## closed the instant after. Reading takes the newest copy that is still in one piece.

const PREFIX := "pf_"

static var last_saved := ""            ## Clock time of the last good save, for the menus.
static var _asked := false


static func write(name: String, data: Dictionary) -> bool:
	var text := JSON.stringify({time = Time.get_unix_time_from_system(), data = data})
	var path := "user://%s.json" % name
	var ok := false
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
		var dir := DirAccess.open("user://")
		if dir.file_exists(path):
			dir.rename(path, path + ".old")
		ok = dir.rename(path + ".new", path) == OK
	if OS.has_feature("web"):
		ok = JavaScriptBridge.eval("(function(){try{localStorage.setItem(%s,%s);return 1}catch(e){return 0}})()" % [JSON.stringify(PREFIX + name), JSON.stringify(text)]) == 1 or ok
		if not _asked:
			# Ask the browser not to throw the saves away when space runs short.
			_asked = true
			JavaScriptBridge.eval("try{navigator.storage&&navigator.storage.persist&&navigator.storage.persist()}catch(e){}")
	if ok:
		last_saved = Time.get_time_string_from_system().left(5)
	else:
		push_warning("Could not save %s" % name)
	return ok


## Empty when there is nothing to read.
static func read(name: String) -> Dictionary:
	var best := {}
	var newest := -1.0
	var path := "user://%s.json" % name
	var copies: Array[String] = []
	for p: String in [path, path + ".old", path + ".new"]:
		if FileAccess.file_exists(p):
			copies.append(FileAccess.get_file_as_string(p))
	if OS.has_feature("web"):
		var kept: Variant = JavaScriptBridge.eval("(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()" % JSON.stringify(PREFIX + name))
		if kept is String:
			copies.append(kept)
	for text in copies:
		var parser := JSON.new()
		if text.is_empty() or parser.parse(text) != OK or not parser.data is Dictionary:
			continue
		var d: Dictionary = parser.data
		if d.get("data") is Dictionary and d.get("time", 0) is float and d.time > newest:
			newest = d.time
			best = whole(d.data)
	return best


## JSON only knows decimals: whole numbers become whole again.
static func whole(v: Variant) -> Variant:
	if v is float and v == floorf(v) and absf(v) < 1e9:
		return int(v)
	if v is Array:
		return v.map(whole)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = whole(v[k])
		return out
	return v


# --- Recovery code: a whole save in a line of text ----------------------------------------

static func to_code(kind: String, data: Dictionary) -> String:
	var raw := JSON.stringify({kind = kind, data = data}).to_utf8_buffer()
	var body := Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").replace("=", "")
	return "PF1.%s.%s" % [_check(body), body]


## { kind, data } or empty when the text is not a complete code.
static func from_code(text: String) -> Dictionary:
	var parts := text.replace(" ", "").replace("\n", "").replace("\r", "").strip_edges().split(".")
	if parts.size() != 3 or parts[0] != "PF1" or parts[1] != _check(parts[2]):
		return {}
	var body := parts[2].replace("-", "+").replace("_", "/")
	body += "=".repeat((4 - body.length() % 4) % 4)
	var raw := Marshalls.base64_to_raw(body).decompress_dynamic(65536, FileAccess.COMPRESSION_DEFLATE)
	var parser := JSON.new()
	if raw.is_empty() or parser.parse(raw.get_string_from_utf8()) != OK or not parser.data is Dictionary:
		return {}
	var d: Dictionary = whole(parser.data)
	return d if d.get("kind") is String and d.get("data") is Dictionary else {}


static func _check(body: String) -> String:
	return body.md5_text().left(4)
