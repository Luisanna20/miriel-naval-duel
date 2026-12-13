extends RefCounted
## Two-cell destroyer, with a forward gun and three aft torpedo tubes.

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
	var stations := PackedVector2Array([
		Vector2(-0.92, 0.13), Vector2(-0.83, 0.22),
		Vector2(-0.53, 0.285), Vector2(0.22, 0.30),
		Vector2(0.53, 0.25), Vector2(0.76, 0.15),
		Vector2(0.94, 0.012)
	])
	var outline := PackedVector2Array()
	for station in stations:
		outline.append(Vector2(station.x, -station.y))
	for index in range(stations.size() - 1, -1, -1):
		outline.append(stations[index])
	builder.plate(outline, Vector3.ZERO, Vector2.ONE, 0.12, graphite)
	builder.plate(outline, Vector3(0, 0.12, 0), Vector2(0.994, 0.98), 0.04, edge)
	builder.plate(outline, Vector3(0, 0.16, 0), Vector2(0.966, 0.88), 0.012, deck)

	# Forecastle gun, contained within the pointed bow.
	builder.casing(Vector3(0.53, 0.175, 0), 0.35, 0.34, 0.06, graphite)
	builder.plate(SHIP_BUILDER.CHAMFER, Vector3(0.53, 0.235, 0), Vector2(0.30, 0.28), 0.10, armour.lightened(0.27), 0.70)
	builder.casing(Vector3(0.76, 0.26, 0), 0.30, 0.065, 0.055, graphite)
	builder.casing(Vector3(0.85, 0.299, 0), 0.12, 0.060, 0.025, edge)

	# Stepped bridge and a small copper funnel behind it.
	builder.casing(Vector3(0.11, 0.175, 0), 0.31, 0.43, 0.11, graphite)
	builder.casing(Vector3(0.08, 0.285, 0), 0.25, 0.30, 0.11, armour)
	for z: float in [-0.09, 0.0, 0.09]:
		builder.casing(Vector3(0.19, 0.395, z), 0.04, 0.06, 0.015, Color("ffcf82"))
	builder.casing(Vector3(0.04, 0.395, 0), 0.14, 0.23, 0.05, edge)
	builder.casing(Vector3(-0.24, 0.175, 0), 0.21, 0.20, 0.27, Color("c68b53"))
	builder.casing(Vector3(-0.24, 0.445, 0), 0.135, 0.12, 0.014, graphite.darkened(0.38))

	# Three separated launch tubes make the stern recognisable from overhead.
	builder.casing(Vector3(-0.62, 0.175, 0), 0.25, 0.40, 0.055, graphite)
	for z: float in [-0.12, 0.0, 0.12]:
		builder.plate(SHIP_BUILDER.CHAMFER, Vector3(-0.62, 0.23, z), Vector2(0.40, 0.075), 0.075, edge, 0.66)
		builder.casing(Vector3(-0.77, 0.305, z), 0.07, 0.045, 0.012, graphite)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.67
	material.metallic = 0.12
	builder.surface.set_material(material)
	builder.surface.generate_normals()
	return builder.surface.commit()
