extends RefCounted
## Shared identifiers and paths. No gameplay autoload or import hooks.
const NPC_DIR := "res://characters/chapter00/"
const ART := "res://docs/Postal_Astra_Art03/art/"
const METRICS := "res://campaign/scale/source_metrics.json"
const IDS := ["fox", "cat", "borya", "semyonych", "zina", "sidecar"]
const NAMES := ["Лис", "Кот", "Боря", "Семёныч", "Зина", "Мотоцикл с коляской"]
const VERSION := 1
const SOURCE_TOLERANCE_M := 0.005

static func entries() -> Array[Dictionary]:
	var sources: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(METRICS))
	var result: Array[Dictionary] = []
	for i in IDS.size():
		var id: String = IDS[i]
		var source: Dictionary = sources[id]
		var row := {
			"id": id, "name": NAMES[i], "version": VERSION, "source": "res://" + str(source.source),
			"source_metrics": source, "quality": "measurements_only", "license_record": "res://ASSET_LICENSES.md",
			"lod": "unverified", "mass_kg": null, "dependencies": [],
		}
		if i < 2:
			row.merge({
				"category": "courier", "model": "res://courier_%s.glb" % id,
				"runtime": "res://courier.gd", "reference": ART + ("10_fox.png" if i == 0 else "couriers.png"),
				"preview": "res://source/motion/%s_view0.png" % id,
				"interaction": ["Hand1", "Hand-1", "Body"], "compatible": ["sidecar", "parcel"]
			})
			row.dependencies = ["res://courier_face.gd", "res://courier_motion.gd",
				"res://courier_lids.png", "res://courier_features.png", "res://courier_face.gdshader", "res://characters/textures/coat_pixels.png", "res://characters/textures/stitch_pixels.png"]
		elif id == "sidecar":
			row.merge({
				"category": "vehicle", "model": "res://steering.glb", "runtime": "res://bike.gd",
				"reference": ART + "vehicles.png", "preview": "res://source/bike/final/three_quarter.png",
				"interaction": ["Handlebars", "SEATS", "RACK"], "compatible": ["fox", "cat"]
			})
			row.mass_kg = BikeSpec.new().dry_mass
			row.dependencies = ["res://bike_spec.gd", "res://shape.gd"]
		else:
			row.merge({
				"category": "resident", "model": NPC_DIR + id + ".glb", "runtime": NPC_DIR + id + ".tscn",
				"reference": "res://docs/art/references/chapter_00_npcs/%s_v001.png" % id,
				"preview": "res://source/chapter00/villagers/%s/perspective.png" % id,
				"interaction": ["talking"], "compatible": ["fox", "cat"]
			})
			row.dependencies = [NPC_DIR + "villager.gd", NPC_DIR + "face.gdshader", "res://characters/textures/coat_pixels.png", "res://characters/textures/stitch_pixels.png"]
		result.append(row)
	for i in ParcelSpec.DATA.size():
		var spec := ParcelSpec.make(i)
		result.append({
			"id": "parcel_%02d" % i, "kind": i, "name": spec.title, "version": VERSION,
			"category": "parcel", "runtime": "res://parcel.gd", "reference": ART + "06_cargo.png",
			"mass_kg": spec.kg, "size_m": spec.size, "dependencies": ["res://parcel_spec.gd",
			"res://characters/parcel_harness.gd", "res://environment/cargo_material.gdshader"],
			"compatible": ["fox", "cat"], "interaction": ["grips"], "quality": "measurements_only",
			"license_record": "res://ASSET_LICENSES.md", "lod": "unverified"
		})
	return result

## Isolated instances, no simulation. The lab never calls drive/step/interaction.
static func place(parent: Node3D, row: Dictionary) -> Node3D:
	var node: Node3D
	match row.category:
		"courier":
			var actor := Courier.new()
			parent.add_child(actor)
			actor.build(row.id == "cat")
			node = actor
		"resident":
			node = load(row.runtime).instantiate()
			parent.add_child(node)
		"vehicle":
			var bike := Sidecar.new()
			bike.freeze = true
			parent.add_child(bike)
			bike.setup(null)
			bike.position = Vector3.ZERO
			node = bike
		"parcel":
			var box := Parcel.new()
			box.freeze = true
			parent.add_child(box)
			box.build(row.kind)
			node = box
	node.process_mode = Node.PROCESS_MODE_DISABLED
	node.name = row.id
	return node
