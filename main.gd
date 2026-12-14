extends Control

const GRASS_CARRIED = preload("uid://db54e556g2kjt")

@export var net_preview: Control
@export var block: MeshInstance3D
@export var face: PackedScene

@export var x: Node3D
@export var y: Node3D

@export var x_sensitivity: float = -0.3
@export var y_sensitivity: float = -0.1

var faces: Array[String] = ["Up", "Down", "North", "East", "South", "West"]

@export var zoom_speed: float = 0.5
@export var min_zoom: float = 1.5
@export var max_zoom: float = 8.0

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if not %PreviewPanel.get_global_rect().has_point(get_global_mouse_position()):
			return

		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			%Camera3D.position.z = maxf(
				min_zoom,
				%Camera3D.position.z - zoom_speed
			)

		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			%Camera3D.position.z = minf(
				max_zoom,
				%Camera3D.position.z + zoom_speed
			)
	if event is InputEventMouseMotion:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			return

		if not %PreviewPanel.get_global_rect().has_point(get_global_mouse_position()):
			return

		y.rotation.y += event.relative.x * x_sensitivity * 0.01
		x.rotation.x = clampf(
			x.rotation.x + event.relative.y * y_sensitivity * 0.01,
			-PI / 2,
			PI / 2
		)



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var popup: PopupMenu = %LoadButton.get_popup()
	popup.index_pressed.connect(load_block)

	get_window().files_dropped.connect(_on_files_dropped)
	
	for i in faces:
		var side = face.instantiate()
		
		var file_dialog = side.get_node("FileDialog") as FileDialog
		file_dialog.file_selected.connect(load_image.bind(side))
		
		var button = side.get_node("Button") as Button
		button.text=i
		button.pressed.connect(file_dialog.popup)
		
		var rotate_button = side.get_node("Rotate Button") as Button
		rotate_button.pressed.connect(rotate_image.bind(side))
		
		var texture = side.get_node("Texture") as TextureRect
		texture.texture = ImageTexture.create_from_image(GRASS_CARRIED)

		
		%FaceSelectors.add_child(side)
	update_block()


func rotate_image(node):
	var image = node.get_node("Texture") as TextureRect
	var texture = image.texture.get_image()
	texture.rotate_90(CLOCKWISE)
	image.texture = ImageTexture.create_from_image(texture)
	update_block()

func load_image(path, node):
	node.get_node("Texture").texture = ImageTexture.create_from_image(Image.load_from_file(path))
	update_block()


func update_block() -> void:
	var mesh := ArrayMesh.new()

	for i in range(faces.size()):
		var side = %FaceSelectors.get_child(i)
		var texture_rect := side.get_node("Texture") as TextureRect

		if texture_rect.texture == null:
			continue

		var material := StandardMaterial3D.new()
		material.albedo_texture = texture_rect.texture
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		material.metallic = 0
		material.metallic_specular = 0
		material.roughness = 1

		var vertices := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()

		match faces[i]:
			"Up":
				vertices = PackedVector3Array([
					Vector3(-0.5, 0.5, -0.5),
					Vector3(0.5, 0.5, -0.5),
					Vector3(0.5, 0.5, 0.5),
					Vector3(-0.5, 0.5, 0.5)
				])
			"Down":
				vertices = PackedVector3Array([
					Vector3(-0.5, -0.5, 0.5),
					Vector3(0.5, -0.5, 0.5),
					Vector3(0.5, -0.5, -0.5),
					Vector3(-0.5, -0.5, -0.5)
				])
			"North":
				vertices = PackedVector3Array([
					Vector3(0.5, 0.5, -0.5),
					Vector3(-0.5, 0.5, -0.5),
					Vector3(-0.5, -0.5, -0.5),
					Vector3(0.5, -0.5, -0.5)
				])
			"South":
				vertices = PackedVector3Array([
					Vector3(-0.5, 0.5, 0.5),
					Vector3(0.5, 0.5, 0.5),
					Vector3(0.5, -0.5, 0.5),
					Vector3(-0.5, -0.5, 0.5)
				])
			"East":
				vertices = PackedVector3Array([
					Vector3(0.5, 0.5, 0.5),
					Vector3(0.5, 0.5, -0.5),
					Vector3(0.5, -0.5, -0.5),
					Vector3(0.5, -0.5, 0.5)
				])
			"West":
				vertices = PackedVector3Array([
					Vector3(-0.5, 0.5, -0.5),
					Vector3(-0.5, 0.5, 0.5),
					Vector3(-0.5, -0.5, 0.5),
					Vector3(-0.5, -0.5, -0.5)
				])

		uvs = PackedVector2Array([
			Vector2(0, 0),
			Vector2(1, 0),
			Vector2(1, 1),
			Vector2(0, 1)
		])

		indices = PackedInt32Array([0, 1, 2, 0, 2, 3])

		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices

		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)

	block.mesh = mesh

	update_net()

func update_net() -> void:
	var texture_dictionary := {}

	for i in range(faces.size()):
		var side = %FaceSelectors.get_child(i)
		var texture_rect := side.get_node("Texture") as TextureRect

		texture_dictionary[faces[i]] = texture_rect.texture

	net_preview.set_textures(texture_dictionary)

func export_net() -> void:
	var texture_dictionary := {}
	var export_name = %BlockName.text as String

	for i in range(faces.size()):
		var side = %FaceSelectors.get_child(i)
		var texture_rect := side.get_node("Texture") as TextureRect
		texture_dictionary[faces[i]] = texture_rect.texture

	var error := SVGExporter.export_svg(
		texture_dictionary,
		"%s/%s.svg" % [OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), export_name.strip_edges()]
	)

	if error == OK:
		print("Exported papercraft SVG!")
	else:
		printerr("Export failed: ", error)

func _on_files_dropped(files: PackedStringArray):
	var path = files[0] as String
	if not path.ends_with(".png"):
		return
	
	for slot in %FaceSelectors.get_children():
		if slot.get_global_rect().has_point(get_global_mouse_position()):
			var image = Image.load_from_file(path)
			if image:
				slot.get_node("Texture").texture = ImageTexture.create_from_image(image)
				update_block()
			return
	if %PreviewPanel.get_global_rect().has_point(get_global_mouse_position()):
		for slot in %FaceSelectors.get_children():
			var image = Image.load_from_file(path)
			if image:
				slot.get_node("Texture").texture = ImageTexture.create_from_image(image)
		update_block()


func save_block():
	var dir_path: String = "user://blocks/" + %BlockName.text.strip_edges()
	DirAccess.make_dir_recursive_absolute(dir_path)
	for slot in %FaceSelectors.get_children():
		var texture = slot.get_node("Texture").texture as ImageTexture
		if texture:
			var image = texture.get_image()
			image.save_png(dir_path + "/" + slot.get_node("Button").text + ".png")


func populate_list():
	var popup = %LoadButton.get_popup() as PopupMenu
	popup.clear()
	for i in get_saved_blocks():
		popup.add_item(i)


func get_saved_blocks() -> PackedStringArray:
	var base_dir: String = "user://blocks"
	if not DirAccess.dir_exists_absolute(base_dir):
		return PackedStringArray()
	return DirAccess.get_directories_at(base_dir)


func load_block(block_id: int):
	var block_name = %LoadButton.get_popup().get_item_text(block_id)
	var dir_path: String = "user://blocks/" + block_name
	for face_id in faces.size():
		var file_path: String = dir_path + "/" + faces[face_id] + ".png"
		if FileAccess.file_exists(file_path):
			load_image(file_path, %FaceSelectors.get_child(face_id))
		else:
			print("File does not exist: " + file_path)
