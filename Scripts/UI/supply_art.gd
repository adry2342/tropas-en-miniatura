extends RefCounted
static var cache := {}

static func icon(id: String) -> Texture2D:
	if cache.has(id):
		return cache[id]
	var body := ""
	if id.begins_with("balas_"):
		var tip := {"balas_venenosas":"#81ee48","balas_aturdidoras":"#5adeff"}.get(id,"#ea6444") as String
		for x in [20,47]:
			body += '<g transform="translate(%d 0)"><path fill="%s" d="M0 39V26L10 6 20 26V39Z"/><path fill="#f3a43e" d="M0 34H20V77H0Z"/><path stroke="#fff090" d="M6 40V61"/><path d="M0 68H20"/></g>' % [x,tip]
	elif id.begins_with("granada"):
		var col := {"granada_gas":"#9bcc33","granada_cegadora":"#ffdc51"}.get(id,"#699957") as String
		body = '<circle cx="23" cy="21" r="11" fill="none"/><rect x="22" y="24" width="48" height="56" rx="18" fill="'+col+'"/><path d="M23 45H69M23 61H69M46 26V79"/><path fill="#879ab2" d="M29 27V12H59L79 48 71 52 54 27Z"/><path stroke="white" d="M31 39L34 34"/>'
	elif id in ["chaleco_tactico","blindaje_pesado"]:
		var col := "#839bb9" if id == "blindaje_pesado" else "#eb7637"
		body = '<path fill="'+col+'" d="M10 15L33 8Q44 35 57 8L78 15Q64 36 79 42V77H11V42Q24 35 10 15Z"/><path d="M45 23V75M24 33H65"/><path fill="#465674" d="M16 45H38V66H16ZM52 45H74V66H52Z"/><path stroke="#ffe296" d="M21 51H32M58 51H69"/>'
	elif id == "mira_telescopica":
		body = '<path fill="#657895" d="M8 32H74V60H8Z"/><path fill="#344669" d="M8 27H23V65H8ZM34 31V19H50V31ZM50 31L66 20V72L50 61Z"/><ellipse cx="69" cy="46" rx="14" ry="26" fill="#47cbfc"/><path stroke="white" d="M65 36L69 30"/>'
	elif id == "inyector_adrenalina":
		body = '<path d="M45 5V83M31 6H59"/><rect x="31" y="20" width="28" height="45" fill="#d4ffff"/><path fill="#fa4d59" d="M31 35H59V65H31Z"/><path d="M24 20H66M31 46H40M31 55H40"/>'
	else:
		body = '<rect x="29" y="10" width="32" height="23" rx="6" fill="#899db3"/><rect x="7" y="23" width="76" height="53" rx="11" fill="#e24d43"/><path fill="white" stroke="none" d="M39 32H51V44H63V56H51V68H39V56H27V44H39Z"/>'
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="-3 -3 96 96"><g transform="rotate(13 45 45)" stroke="#121a31" stroke-linejoin="round" stroke-linecap="round" stroke-width="4">'+body+'</g></svg>'
	var img := Image.new()
	if img.load_svg_from_string(svg,2.0) != OK:
		return null
	img.generate_mipmaps()
	cache[id] = ImageTexture.create_from_image(img)
	return cache[id]
