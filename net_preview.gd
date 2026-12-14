
extends Control

@export var face_size: float = 64.0
@export var tab_depth: float = 16.0
@export var tab_inset: float = 8.0

var tab_edges: Dictionary[String,Array] = {
	"Up": ["left", "right"],
	"Down": ["left", "right"],
	"West": ["left"]
}


var textures: Dictionary = {}

var net_layout := {
	"Up": Vector2i(1, 0),
	"Down": Vector2i(1, 2),
	"North": Vector2i(1, 1),
	"East": Vector2i(2, 1),
	"South": Vector2i(3, 1),
	"West": Vector2i(0, 1)
}

func _draw() -> void:
	var offset := Vector2(20, 20)

	for face_name in net_layout:
		var grid_position: Vector2i = net_layout[face_name]
		var rect := Rect2(
			offset + Vector2(grid_position) * face_size,
			Vector2.ONE * face_size
		)

		# Face texture
		var texture: Texture2D = textures.get(face_name)

		if texture != null:
			draw_texture_rect(texture, rect, false)

		# Cut outline
		draw_rect(rect, Color.BLACK, false, 2.0)
	_draw_tabs(offset)

func set_textures(new_textures: Dictionary) -> void:
	textures = new_textures
	queue_redraw()



func _draw_tabs(offset: Vector2) -> void:
	for face_name in tab_edges:
		var grid_position: Vector2i = net_layout[face_name]
		var rect := Rect2(
			offset + Vector2(grid_position) * face_size,
			Vector2.ONE * face_size
		)

		for edge in tab_edges[face_name]:
			draw_tab(rect, edge)


func draw_tab(rect: Rect2, edge: String) -> void:
	var p := PackedVector2Array()

	match edge:
		"top":
			p = PackedVector2Array([
				rect.position,
				rect.position + Vector2(face_size, 0),
				rect.position + Vector2(face_size - tab_inset, -tab_depth),
				rect.position + Vector2(tab_inset, -tab_depth)
			])

		"bottom":
			p = PackedVector2Array([
				rect.position + Vector2(0, face_size),
				rect.position + Vector2(face_size, face_size),
				rect.position + Vector2(face_size - tab_inset, face_size + tab_depth),
				rect.position + Vector2(tab_inset, face_size + tab_depth)
			])

		"left":
			p = PackedVector2Array([
				rect.position,
				rect.position + Vector2(0, face_size),
				rect.position + Vector2(-tab_depth, face_size - tab_inset),
				rect.position + Vector2(-tab_depth, tab_inset)
			])

		"right":
			p = PackedVector2Array([
				rect.position + Vector2(face_size, 0),
				rect.position + Vector2(face_size, face_size),
				rect.position + Vector2(face_size + tab_depth, face_size - tab_inset),
				rect.position + Vector2(face_size + tab_depth, tab_inset)
			])

	draw_colored_polygon(p, Color.WHITE)

	var outline := PackedVector2Array(p)
	outline.append(p[0])
	draw_polyline(outline, Color.BLACK, 1.5, true)
