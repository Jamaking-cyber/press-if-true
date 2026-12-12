
extends Node3D

@export var wall_color: Color = Color("#555456")
@export var wall_roughness: float = 0.9

func _ready() -> void:
	apply_wall_materials()

func apply_wall_materials() -> void:
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = wall_color
	wall_material.metallic = 0.0
	wall_material.roughness = wall_roughness
	wall_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL

	var wall_names := [
		"Backwall",
		"Frontwall",
		"Leftwall",
        "Rightwall"
	]

	for wall_name in wall_names:
		var wall := find_child(wall_name, true, false)

		if wall == null:
			push_warning("Wall not found: " + wall_name)
			continue

		if wall is MeshInstance3D:
			wall.material_override = wall_material

			var mesh: Mesh = wall.mesh

			if mesh:
				for i in range(mesh.get_surface_count()):
					wall.set_surface_override_material(i, wall_material)

			print("Material applied: ", wall_name)
		else:
			push_warning(wall_name + " is not a MeshInstance3D")
