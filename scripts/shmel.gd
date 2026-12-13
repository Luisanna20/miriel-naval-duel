extends RefCounted
## Compact one-cell armoured launch with a forward gun and roof searchlight.

const SHIP_BUILDER := preload("res://scripts/leviathan.gd")
static var variants: Dictionary = {}

static func build(enemy: bool, sunk: bool) -> MeshInstance3D:
	var key := Vector2i(int(enemy), int(sunk))
	if not variants.has(key):
		variants[key] = assemble(enemy, sunk)
	var ship := MeshInstance3D.new()
	ship.mesh = variants[key]
	return ship

static func assemble(enemy: bool, sunk: bool) -> ArrayMesh:
	var builder = SHIP_BUILDER.new()
	builder.damage = 0.46 if sunk else 0.0
	builder.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deck := Color("96745f") if enemy else Color("758b8d")
	var armour := Color("a5786e") if enemy else Color("638692")
	var graphite := Color("374852")
	var edge := Color("c2cdcd")
	var brass := Color("c68b53")
	# A blunt transom and full beam distinguish the launch from the long warships.
	var outline := PackedVector2Array([
		Vector2(-0.43, -0.18), Vector2(-0.32, -0.29),
		Vector2(0.08, -0.30), Vector2(0.30, -0.21),
		Vector2(0.44, -0.035), Vector2(0.44, 0.035),
		Vector2(0.30, 0.21), Vector2(0.08, 0.30),
		Vector2(-0.32, 0.29), Vector2(-0.43, 0.18)
	])
	builder.plate(outline, Vector3.ZERO, Vector2.ONE, 0.10, graphite)
	builder.plate(outline, Vector3(0, 0.10, 0), Vector2(0.99, 0.98), 0.035, edge)
	builder.plate(outline, Vector3(0, 0.135, 0), Vector2(0.94, 0.86), 0.012, deck)

	# The barrel ends at X=0.43, safely inside the cell, even while rocking.
	builder.casing(Vector3(0.19, 0.15, 0), 0.24, 0.28, 0.045, graphite)
	builder.plate(SHIP_BUILDER.CHAMFER, Vector3(0.19, 0.195, 0), Vector2(0.21, 0.23), 0.075, armour.lightened(0.27), 0.70)
	builder.casing(Vector3(0.33, 0.22, 0), 0.20, 0.06, 0.045, graphite)
	builder.casing(Vector3(0.395, 0.25, 0), 0.065, 0.055, 0.02, edge)

	builder.casing(Vector3(-0.18, 0.15, 0), 0.29, 0.37, 0.075, graphite)
	builder.casing(Vector3(-0.18, 0.225, 0), 0.25, 0.31, 0.11, armour)
	for z: float in [-0.09, 0.09]:
		builder.casing(Vector3(-0.067, 0.335, z), 0.045, 0.08, 0.014, Color("ffcf82"))
	builder.casing(Vector3(-0.205, 0.335, 0), 0.16, 0.23, 0.035, edge)

	# Brass housing with a pale lens, aimed toward the bow.
	builder.casing(Vector3(-0.14, 0.37, -0.085), 0.12, 0.11, 0.07, brass)
	builder.casing(Vector3(-0.095, 0.44, -0.085), 0.035, 0.078, 0.012, Color("fff0bd") if not sunk else graphite)
	# Two short engine vents on the stern.
	for z: float in [-0.10, 0.10]:
		builder.casing(Vector3(-0.37, 0.15, z), 0.055, 0.10, 0.025, graphite)

	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.67
	material.metallic = 0.12
	builder.surface.set_material(material)
	builder.surface.generate_normals()
	return builder.surface.commit()
