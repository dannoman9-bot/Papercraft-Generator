
extends RefCounted
class_name SVGExporter

const MM_PER_INCH := 25.4
const FACE_SIZE := 25.4
const TAB_DEPTH := 6.35
const TAB_INSET := 3.0

const NET_LAYOUT := {
	"Up": Vector2i(1, 0),
	"Down": Vector2i(1, 2),
	"North": Vector2i(1, 1),
	"East": Vector2i(2, 1),
	"South": Vector2i(3, 1),
	"West": Vector2i(0, 1)
}

const TAB_EDGES := {
	"Up": ["left", "right"],
	"Down": ["left", "right"],
	"West": ["left"]
}


static func export_svg(textures: Dictionary, path: String) -> Error:
	# Calculate the complete net bounds, including glue tabs.
	var min_pos := Vector2(-TAB_DEPTH, 0)
	var max_pos := Vector2(
		4.0 * FACE_SIZE + TAB_DEPTH,
		3.0 * FACE_SIZE
	)

	var document_size := max_pos - min_pos
	var offset := -min_pos

	var svg := ""
	svg += '<?xml version="1.0" encoding="UTF-8"?>\n'
	svg += '<svg xmlns="http://www.w3.org/2000/svg" '
	svg += 'width="%smm" height="%smm" ' % [
		str(document_size.x),
		str(document_size.y)
	]
	svg += 'viewBox="0 0 %s %s" ' % [
		str(document_size.x),
		str(document_size.y)
	]
	svg += 'shape-rendering="crispEdges">\n'

	# Draw textures.
	for face_name in NET_LAYOUT:
		if not textures.has(face_name):
			continue

		var texture: Texture2D = textures[face_name]

		if texture == null:
			continue

		var image := texture.get_image()

		if image == null:
			continue

		var png_data := image.save_png_to_buffer()
		var base64 := Marshalls.raw_to_base64(png_data)

		var grid: Vector2i = NET_LAYOUT[face_name]
		var pos := offset + Vector2(grid) * FACE_SIZE

		svg += '<image x="%s" y="%s" width="%s" height="%s" ' % [
			str(pos.x),
			str(pos.y),
			str(FACE_SIZE),
			str(FACE_SIZE)
		]

		svg += 'href="data:image/png;base64,%s" ' % base64
		svg += 'preserveAspectRatio="none" image-rendering="pixelated"/>\n'

	# Draw glue tabs.
	for face_name in TAB_EDGES:
		var grid: Vector2i = NET_LAYOUT[face_name]
		var rect_pos := offset + Vector2(grid) * FACE_SIZE

		for edge in TAB_EDGES[face_name]:
			var points := _get_tab_points(rect_pos, edge)

			svg += '<polygon points="%s" fill="white" ' % _points_to_string(points)
			svg += 'stroke="black" stroke-width="0.3"/>\n'

	# Draw outer face outlines.
	for face_name in NET_LAYOUT:
		var grid: Vector2i = NET_LAYOUT[face_name]
		var pos := offset + Vector2(grid) * FACE_SIZE

		svg += '<rect x="%s" y="%s" width="%s" height="%s" ' % [
			str(pos.x),
			str(pos.y),
			str(FACE_SIZE),
			str(FACE_SIZE)
		]
		svg += 'fill="none" stroke="black" stroke-width="0.3"/>\n'

	# Draw fold lines between connected faces.
	var fold_lines := [
		[Vector2(1, 1), Vector2(2, 1)],
		[Vector2(2, 1), Vector2(3, 1)],
		[Vector2(0, 1), Vector2(1, 1)],
		[Vector2(1, 0), Vector2(1, 1)],
		[Vector2(1, 1), Vector2(1, 2)]
	]

	for connection in fold_lines:
		var a: Vector2 = connection[0]
		var b: Vector2 = connection[1]

		var midpoint := (a + b) / 2.0 + Vector2(0.5, 0.5)
		var center := offset + midpoint * FACE_SIZE

		var line_start: Vector2
		var line_end: Vector2

		if a.x != b.x:
			line_start = center + Vector2(0, -FACE_SIZE / 2.0)
			line_end = center + Vector2(0, FACE_SIZE / 2.0)
		else:
			line_start = center + Vector2(-FACE_SIZE / 2.0, 0)
			line_end = center + Vector2(FACE_SIZE / 2.0, 0)

		svg += '<line x1="%s" y1="%s" x2="%s" y2="%s" ' % [
			str(line_start.x),
			str(line_start.y),
			str(line_end.x),
			str(line_end.y)
		]
		svg += 'stroke="black" stroke-width="0.3" stroke-dasharray="1,1"/>\n'

	svg += '</svg>'

	var file := FileAccess.open(path, FileAccess.WRITE)

	if file == null:
		return FileAccess.get_open_error()

	file.store_string(svg)
	file.close()

	return OK


static func _get_tab_points(pos: Vector2, edge: String) -> PackedVector2Array:
	var p := PackedVector2Array()

	match edge:
		"top":
			p = PackedVector2Array([
				pos,
				pos + Vector2(FACE_SIZE, 0),
				pos + Vector2(FACE_SIZE - TAB_INSET, -TAB_DEPTH),
				pos + Vector2(TAB_INSET, -TAB_DEPTH)
			])

		"bottom":
			p = PackedVector2Array([
				pos + Vector2(0, FACE_SIZE),
				pos + Vector2(FACE_SIZE, FACE_SIZE),
				pos + Vector2(FACE_SIZE - TAB_INSET, FACE_SIZE + TAB_DEPTH),
				pos + Vector2(TAB_INSET, FACE_SIZE + TAB_DEPTH)
			])

		"left":
			p = PackedVector2Array([
				pos,
				pos + Vector2(0, FACE_SIZE),
				pos + Vector2(-TAB_DEPTH, FACE_SIZE - TAB_INSET),
				pos + Vector2(-TAB_DEPTH, TAB_INSET)
			])

		"right":
			p = PackedVector2Array([
				pos + Vector2(FACE_SIZE, 0),
				pos + Vector2(FACE_SIZE, FACE_SIZE),
				pos + Vector2(FACE_SIZE + TAB_DEPTH, FACE_SIZE - TAB_INSET),
				pos + Vector2(FACE_SIZE + TAB_DEPTH, TAB_INSET)
			])

	return p


static func _points_to_string(points: PackedVector2Array) -> String:
	var result := ""

	for point in points:
		result += "%s,%s " % [str(point.x), str(point.y)]

	return result.strip_edges()
