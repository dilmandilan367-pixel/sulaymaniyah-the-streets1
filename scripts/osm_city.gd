extends Node3D
class_name OSMCity

const METERS_PER_DEGREE := 111320.0
const ORIGIN_LON := 45.435
const ORIGIN_LAT := 35.557

func build_from_file(path: String = "res://data/sulaymaniyah_osm.json") -> bool:
    if not FileAccess.file_exists(path):
        push_warning("Real city data missing. Run tools/download_sulaymaniyah_map.py first.")
        return false
    var data = JSON.parse_string(FileAccess.get_file_as_string(path))
    if typeof(data) != TYPE_DICTIONARY:
        push_error("Invalid OpenStreetMap JSON.")
        return false
    var nodes: Dictionary = data.get("nodes", {})
    var root := Node3D.new()
    root.name = "OSM_Sulaymaniyah_RealScale"
    add_child(root)
    var terrain := StaticBody3D.new()
    terrain.name = "CityGroundCollision"
    var ground_mesh := MeshInstance3D.new()
    var ground_box := BoxMesh.new()
    ground_box.size = Vector3(12000, 1, 12000)
    ground_mesh.mesh = ground_box
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color(0.38, 0.34, 0.27)
    ground_mesh.material_override = ground_mat
    ground_mesh.position.y = -0.55
    terrain.add_child(ground_mesh)
    var ground_collision := CollisionShape3D.new()
    var ground_shape := BoxShape3D.new()
    ground_shape.size = ground_box.size
    ground_collision.shape = ground_shape
    ground_collision.position.y = -0.55
    terrain.add_child(ground_collision)
    root.add_child(terrain)
    var road_root := Node3D.new()
    road_root.name = "Roads"
    root.add_child(road_root)
    var building_root := Node3D.new()
    building_root.name = "Buildings"
    root.add_child(building_root)
    var place_root := Node3D.new()
    place_root.name = "MappedPlaces"
    root.add_child(place_root)
    for way in data.get("ways", []):
        var points := PackedVector3Array()
        for node_id in way.get("nodes", []):
            var coord = nodes.get(str(node_id), [])
            if coord.size() == 2:
                points.append(_world(float(coord[0]), float(coord[1])))
        if way.get("kind", "") == "road" and points.size() >= 2:
            _road(road_root, points, _width(str(way.get("highway", "residential"))))
        elif way.get("kind", "") == "building" and points.size() >= 4:
            _building(building_root, points, float(way.get("height", 8.0)))
    for place in data.get("places", []):
        var p := _world(float(place.get("lat", ORIGIN_LAT)), float(place.get("lon", ORIGIN_LON)))
        _landmark_proxy(place_root, p, str(place.get("name", "Landmark")))
        var label := Label3D.new()
        label.text = str(place.get("name", "Landmark"))
        label.font_size = 36
        label.pixel_size = 0.012
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        label.position = p + Vector3.UP * 5.0
        place_root.add_child(label)
        var beacon := MeshInstance3D.new()
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.5
        mesh.bottom_radius = 1.4
        mesh.height = 5.0
        beacon.mesh = mesh
        beacon.position = p + Vector3.UP * 2.5
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.9, 0.58, 0.16)
        material.emission_enabled = true
        material.emission = Color(0.8, 0.3, 0.05)
        beacon.material_override = material
        place_root.add_child(beacon)
    return true

func _world(lat: float, lon: float) -> Vector3:
    var x := (lon - ORIGIN_LON) * METERS_PER_DEGREE * cos(deg_to_rad(ORIGIN_LAT))
    var z := -(lat - ORIGIN_LAT) * METERS_PER_DEGREE
    return Vector3(x, 0, z)

func _width(kind: String) -> float:
    match kind:
        "motorway", "trunk", "primary": return 12.0
        "secondary", "tertiary": return 8.0
        "residential", "unclassified": return 5.5
        "service": return 3.5
        _: return 4.5

func _road(parent: Node3D, points: PackedVector3Array, width: float) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(points.size() - 1):
        var a := points[i]
        var b := points[i + 1]
        var side := Vector3(-(b-a).z, 0, (b-a).x).normalized() * width * 0.5
        for p in [a+side, a-side, b-side, a+side, b-side, b+side]:
            st.add_vertex(p + Vector3.UP * 0.05)
    st.generate_normals()
    var instance := MeshInstance3D.new()
    instance.mesh = st.commit()
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.075, 0.085, 0.095)
    mat.roughness = 0.95
    instance.material_override = mat
    parent.add_child(instance)

func _building(parent: Node3D, points: PackedVector3Array, height: float) -> void:
    var polygon := PackedVector2Array()
    for p in points:
        polygon.append(Vector2(p.x, p.z))
    if polygon.size() > 1 and polygon[0].distance_to(polygon[-1]) < 0.1:
        polygon.remove_at(polygon.size()-1)
    var triangles := Geometry2D.triangulate_polygon(polygon)
    if triangles.is_empty():
        return
    var body := StaticBody3D.new()
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for index in triangles:
        var p := polygon[index]
        st.add_vertex(Vector3(p.x, height, p.y))
    for i in range(polygon.size()):
        var a := polygon[i]
        var b := polygon[(i + 1) % polygon.size()]
        var a0 := Vector3(a.x, 0.0, a.y)
        var b0 := Vector3(b.x, 0.0, b.y)
        var a1 := Vector3(a.x, height, a.y)
        var b1 := Vector3(b.x, height, b.y)
        st.add_vertex(a0)
        st.add_vertex(b0)
        st.add_vertex(b1)
        st.add_vertex(a0)
        st.add_vertex(b1)
        st.add_vertex(a1)
    st.generate_normals()
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.mesh = st.commit()
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.65, 0.57, 0.45)
    mat.roughness = 0.92
    mesh_instance.material_override = mat
    body.add_child(mesh_instance)
    var min_x := polygon[0].x
    var max_x := polygon[0].x
    var min_z := polygon[0].y
    var max_z := polygon[0].y
    for p in polygon:
        min_x = minf(min_x, p.x)
        max_x = maxf(max_x, p.x)
        min_z = minf(min_z, p.y)
        max_z = maxf(max_z, p.y)
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(maxf(1.0, max_x-min_x), height, maxf(1.0, max_z-min_z))
    collision.shape = box
    collision.position = Vector3((min_x+max_x)*0.5, height*0.5, (min_z+max_z)*0.5)
    body.add_child(collision)
    parent.add_child(body)

func _landmark_proxy(parent: Node3D, p: Vector3, landmark_name: String) -> void:
    var proxy := Node3D.new()
    proxy.position = p
    proxy.name = "LandmarkProxy_" + landmark_name.replace(" ", "_")
    parent.add_child(proxy)
    var stone := StandardMaterial3D.new()
    stone.albedo_color = Color(0.72, 0.62, 0.48)
    stone.roughness = 0.88
    var roof := StandardMaterial3D.new()
    roof.albedo_color = Color(0.28, 0.36, 0.4)
    roof.roughness = 0.5
    var lower := landmark_name.to_lower()
    if lower.contains("mosque") or lower.contains("masjid") or lower.contains("mosque") or lower.contains("مزگەوت"):
        var base := MeshInstance3D.new()
        var base_mesh := BoxMesh.new()
        base_mesh.size = Vector3(22, 8, 18)
        base.mesh = base_mesh
        base.position.y = 4
        base.material_override = stone
        proxy.add_child(base)
        var dome := MeshInstance3D.new()
        var dome_mesh := SphereMesh.new()
        dome_mesh.radius = 5.0
        dome_mesh.height = 8.0
        dome.mesh = dome_mesh
        dome.position.y = 10
        dome.material_override = roof
        proxy.add_child(dome)
        for side in [-1.0, 1.0]:
            var tower := MeshInstance3D.new()
            var tower_mesh := CylinderMesh.new()
            tower_mesh.top_radius = 0.65
            tower_mesh.bottom_radius = 1.0
            tower_mesh.height = 17.0
            tower.mesh = tower_mesh
            tower.position = Vector3(side * 9.0, 8.5, -7.0)
            tower.material_override = stone
            proxy.add_child(tower)
    elif lower.contains("park") or lower.contains("garden") or lower.contains("پارک"):
        for i in range(7):
            var tree := Node3D.new()
            tree.position = Vector3(float(i % 3) * 7.0 - 7.0, 0, float(i / 3) * 7.0 - 7.0)
            proxy.add_child(tree)
            var trunk := MeshInstance3D.new()
            var trunk_mesh := CylinderMesh.new()
            trunk_mesh.top_radius = 0.35
            trunk_mesh.bottom_radius = 0.55
            trunk_mesh.height = 3.0
            trunk.mesh = trunk_mesh
            trunk.position.y = 1.5
            trunk.material_override = stone
            tree.add_child(trunk)
            var crown := MeshInstance3D.new()
            var crown_mesh := SphereMesh.new()
            crown_mesh.radius = 2.4
            crown.mesh = crown_mesh
            crown.position.y = 4.0
            var green := StandardMaterial3D.new()
            green.albedo_color = Color(0.12, 0.28, 0.16)
            crown.material_override = green
            tree.add_child(crown)
    else:
        var block := MeshInstance3D.new()
        var block_mesh := BoxMesh.new()
        block_mesh.size = Vector3(20, 9, 15)
        block.mesh = block_mesh
        block.position.y = 4.5
        block.material_override = stone
        proxy.add_child(block)
        var roof_cap := MeshInstance3D.new()
        var cap_mesh := BoxMesh.new()
        cap_mesh.size = Vector3(21, 0.8, 16)
        roof_cap.mesh = cap_mesh
        roof_cap.position.y = 9.4
        roof_cap.material_override = roof
        proxy.add_child(roof_cap)
