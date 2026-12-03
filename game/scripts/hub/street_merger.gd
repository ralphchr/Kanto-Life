class_name StreetMerger
extends RefCounted
## Merges static MeshInstance3D children that share a material into one ArrayMesh per
## material, cutting hundreds of draw calls down to a few dozen without changing visuals.

static func merge_static(root: Node3D, exclude_groups: Array[StringName]) -> int:
	var buckets: Dictionary = {}  # String key -> { "mat": Material, "shadow": int, "meshes": Array[MeshInstance3D] }
	_collect(root, exclude_groups, buckets)

	var merged_container: Node3D = Node3D.new()
	merged_container.name = "MergedStreet"
	root.add_child(merged_container)

	var before_count: int = 0
	var removed_count: int = 0
	var created_count: int = 0
	for key: String in buckets.keys():
		var bucket: Dictionary = buckets[key] as Dictionary
		var list: Array = bucket["meshes"] as Array
		before_count += list.size()
		if list.size() < 2:
			created_count += list.size()
			continue
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for item: Variant in list:
			var mi: MeshInstance3D = item as MeshInstance3D
			var xform: Transform3D = root.global_transform.affine_inverse() * mi.global_transform
			st.append_from(mi.mesh, 0, xform)
			mi.get_parent().remove_child(mi)
			mi.queue_free()
			removed_count += 1
		var combined: MeshInstance3D = MeshInstance3D.new()
		combined.mesh = st.commit()
		combined.material_override = bucket["mat"] as Material
		combined.cast_shadow = int(bucket["shadow"]) as GeometryInstance3D.ShadowCastingSetting
		merged_container.add_child(combined)
		created_count += 1
	print("StreetMerger: %d static meshes -> %d merged meshes (removed %d)" % [before_count, created_count, removed_count])
	return removed_count


static func _collect(node: Node, exclude_groups: Array[StringName], buckets: Dictionary) -> void:
	for child: Node in node.get_children():
		if exclude_groups.has(StringName(child.name)):
			continue
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi != null and mi.mesh != null and mi.mesh.get_surface_count() == 1:
			var mat: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
			if mat != null and (mi.mesh is BoxMesh or mi.mesh is CylinderMesh or mi.mesh is QuadMesh or mi.mesh is PrismMesh or mi.mesh is TorusMesh):
				var key: String = "%d_%d" % [mat.get_instance_id(), int(mi.cast_shadow)]
				if not buckets.has(key):
					buckets[key] = {
						"mat": mat,
						"shadow": int(mi.cast_shadow),
						"meshes": [],
					}
				(buckets[key]["meshes"] as Array).append(mi)
				continue
		_collect(child, exclude_groups, buckets)
