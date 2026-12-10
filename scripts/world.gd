extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CAR_SCRIPT = preload("res://scripts/car.gd")
var time_of_day := 0.38
var loading_layer: CanvasLayer
var mission_label: Label
var mission_index := 0
var mission_points: Array[Vector3] = [Vector3(260, 0, -120), Vector3(-380, 0, 250), Vector3(650, 0, 480)]
var mission_markers: Array[MeshInstance3D] = []

func _ready() -> void:
    # Build the world first, then remove the title screen. The player now has
    # a real collision floor so the camera cannot fall underneath the map.
    _show_loading()
    _build_environment()
    _build_city()
    _spawn_player()
    _spawn_traffic()
    _spawn_parked_cars()
    _setup_missions()
    _build_hud()
    await get_tree().create_timer(1.8).timeout
    if is_instance_valid(loading_layer):
        loading_layer.queue_free()

func _process(_delta: float) -> void:
    if mission_index >= mission_points.size():
        return
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player == null:
        return
    if player.global_position.distance_to(mission_points[mission_index]) < 12.0:
        if mission_index < mission_markers.size():
            mission_markers[mission_index].visible = false
        mission_index += 1
        if mission_index >= mission_points.size():
            mission_label.text = "ALL INTRO MISSIONS COMPLETE  •  Free roam"
        else:
            mission_label.text = "MISSION %02d  •  Reach the next gold checkpoint" % (mission_index + 1)

func _material(color: Color, roughness := 0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = pos
    node.material_override = mat
    parent.add_child(node)
    return node

func _solid_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
    var body := StaticBody3D.new()
    body.position = pos
    parent.add_child(body)
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.material_override = mat
    body.add_child(node)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    return node

func _build_environment() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.25, 0.42)
    sky_mat.sky_horizon_color = Color(0.78, 0.55, 0.38)
    sky_mat.ground_bottom_color = Color(0.12, 0.13, 0.15)
    sky_mat.ground_horizon_color = Color(0.48, 0.38, 0.3)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, -28, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

    _solid_box(self, Vector3(260, 1, 260), Vector3(0, -0.55, 0), _material(Color(0.42, 0.38, 0.29)))
    for i in range(16):
        var angle := TAU * float(i) / 16.0
        var mountain := MeshInstance3D.new()
        var cone := CylinderMesh.new()
        cone.top_radius = 0.0
        cone.bottom_radius = randf_range(14.0, 25.0)
        cone.height = randf_range(30.0, 55.0)
        mountain.mesh = cone
        mountain.position = Vector3(cos(angle) * 118.0, 8.0, sin(angle) * 118.0)
        mountain.material_override = _material(Color(0.25, 0.29, 0.28))
        add_child(mountain)

func _build_city() -> void:
    var osm_city = preload("res://scripts/osm_city.gd").new()
    add_child(osm_city)
    if osm_city.build_from_file():
        return
    osm_city.queue_free()
    var asphalt := _material(Color(0.095, 0.105, 0.12), 0.98)
    var sidewalk := _material(Color(0.58, 0.54, 0.46))
    var white := _material(Color(0.9, 0.83, 0.66))
    _box(self, Vector3(22, 0.12, 230), Vector3(0, 0.02, 0), asphalt)
    _box(self, Vector3(230, 0.12, 18), Vector3(0, 0.025, 0), asphalt)
    for x in [-13.0, 13.0]:
        _box(self, Vector3(2, 0.2, 230), Vector3(x, 0.08, 0), sidewalk)
    for z in [-11.0, 11.0]:
        _box(self, Vector3(230, 0.2, 2), Vector3(0, 0.08, z), sidewalk)
    for z in range(-110, 111, 10):
        _box(self, Vector3(0.25, 0.035, 4.0), Vector3(0, 0.11, z), white)
    for x in range(-110, 111, 10):
        _box(self, Vector3(4.0, 0.035, 0.25), Vector3(x, 0.11, 0), white)

    var palettes := [
        Color(0.68, 0.58, 0.46), Color(0.78, 0.71, 0.59),
        Color(0.54, 0.52, 0.48), Color(0.82, 0.77, 0.66),
        Color(0.62, 0.49, 0.38)
    ]
    for x in range(-5, 6):
        for z in range(-5, 6):
            if abs(x) <= 1 or abs(z) <= 1:
                continue
            var bx := float(x) * 19.0 + randf_range(-2, 2)
            var bz := float(z) * 19.0 + randf_range(-2, 2)
            var w := randf_range(9.0, 14.0)
            var d := randf_range(9.0, 14.0)
            var h := randf_range(7.0, 25.0)
            var building := _solid_box(self, Vector3(w, h, d), Vector3(bx, h / 2.0, bz), _material(palettes[randi() % palettes.size()]))
            building.name = "City Building"
            _box(self, Vector3(w * 0.92, 0.25, d * 0.92), Vector3(bx, h + 0.12, bz), _material(Color(0.31, 0.29, 0.27)))
            for floor_i in range(1, int(h / 3.2)):
                _box(self, Vector3(w * 0.82, 0.75, 0.12), Vector3(bx, float(floor_i) * 3.2, bz - d / 2.0 - 0.07), _material(Color(0.13, 0.2, 0.24), 0.35))

    var citadel := Node3D.new()
    citadel.position = Vector3(-44, 0, -42)
    add_child(citadel)
    _solid_box(citadel, Vector3(28, 3, 22), Vector3(0, 1.5, 0), _material(Color(0.66, 0.55, 0.4)))
    _solid_box(citadel, Vector3(21, 8, 16), Vector3(0, 6, 0), _material(Color(0.76, 0.64, 0.48)))
    _solid_box(citadel, Vector3(24, 1, 19), Vector3(0, 10.5, 0), _material(Color(0.43, 0.34, 0.25)))
    var sign := Label3D.new()
    sign.text = "SULAYMANIYAH"
    sign.font_size = 64
    sign.position = Vector3(-44, 13, -30)
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(sign)

func _spawn_player() -> void:
    var player := CharacterBody3D.new()
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0, 1.2, 24)
    player.name = "Player"
    add_child(player)

func _spawn_traffic() -> void:
    for i in range(5):
        var car := CharacterBody3D.new()
        car.set_script(CAR_SCRIPT)
        car.set("traffic_mode", true)
        car.position = Vector3(-8.0, 0.0, -90.0 + float(i) * 38.0)
        car.name = "City Traffic"
        add_child(car)
    for i in range(4):
        var car2 := CharacterBody3D.new()
        car2.set_script(CAR_SCRIPT)
        car2.set("traffic_mode", true)
        car2.position = Vector3(-90.0 + float(i) * 42.0, 0.0, 7.0)
        car2.set("direction", Vector3.RIGHT)
        car2.set("cruise_speed", 6.0)
        car2.name = "Cross Traffic"
        add_child(car2)

func _spawn_parked_cars() -> void:
    var positions := [Vector3(3, 0, 22), Vector3(-7, 0, 28), Vector3(8, 0, 34)]
    var colors := [Color(0.12, 0.32, 0.68), Color(0.68, 0.16, 0.08), Color(0.12, 0.48, 0.34)]
    for i in range(positions.size()):
        var car := CharacterBody3D.new()
        car.set_script(CAR_SCRIPT)
        car.position = positions[i]
        car.set("paint_color", colors[i])
        car.name = "Player Vehicle %d" % (i + 1)
        add_child(car)

func _setup_missions() -> void:
    for i in range(mission_points.size()):
        var marker := MeshInstance3D.new()
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.7
        mesh.bottom_radius = 2.2
        mesh.height = 5.0
        marker.mesh = mesh
        marker.position = mission_points[i] + Vector3.UP * 2.5
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(1.0, 0.62, 0.12)
        material.emission_enabled = true
        material.emission = Color(0.9, 0.32, 0.04)
        marker.material_override = material
        add_child(marker)
        mission_markers.append(marker)
        if i > 0:
            marker.visible = false
        var label := Label3D.new()
        label.text = "CHECKPOINT %02d" % (i + 1)
        label.font_size = 36
        label.position = mission_points[i] + Vector3.UP * 7.0
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        add_child(label)

func _show_loading() -> void:
    loading_layer = CanvasLayer.new()
    loading_layer.layer = 10
    add_child(loading_layer)
    var panel := ColorRect.new()
    panel.color = Color(0.018, 0.025, 0.045, 1)
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    loading_layer.add_child(panel)
    var title := Label.new()
    title.text = "SULAYMANIYAH"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 52)
    title.add_theme_color_override("font_color", Color(0.9, 0.78, 0.55))
    title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    title.position = Vector2(-310, -70)
    title.size = Vector2(620, 80)
    panel.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "THE STREETS  •  KURDISTAN, IRAQ"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    subtitle.position = Vector2(-300, 8)
    subtitle.size = Vector2(600, 40)
    subtitle.add_theme_color_override("font_color", Color(0.68, 0.72, 0.78))
    panel.add_child(subtitle)
    var progress := ProgressBar.new()
    progress.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    progress.position = Vector2(-220, 75)
    progress.size = Vector2(440, 8)
    progress.value = 100
    panel.add_child(progress)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 5
    add_child(layer)
    var hud := Label.new()
    hud.text = "SULAYMANIYAH  /  FREE ROAM"
    hud.position = Vector2(28, 24)
    hud.add_theme_font_size_override("font_size", 18)
    hud.add_theme_color_override("font_color", Color(0.95, 0.85, 0.67))
    layer.add_child(hud)
    var controls := Label.new()
    controls.text = "WASD Move/Drive   SHIFT Sprint   E Enter/Exit Car   SPACE Brake/Jump   Mouse Look   ESC Cursor"
    controls.position = Vector2(28, 54)
    controls.add_theme_font_size_override("font_size", 14)
    controls.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))
    layer.add_child(controls)
    mission_label = Label.new()
    mission_label.text = "MISSION 01  •  Reach the gold checkpoint"
    mission_label.position = Vector2(28, 90)
    mission_label.add_theme_font_size_override("font_size", 16)
    mission_label.add_theme_color_override("font_color", Color(0.8, 0.88, 0.78))
    layer.add_child(mission_label)
    var footer := Label.new()
    footer.text = "OPEN WORLD PROTOTYPE  |  Real-scale OSM map loads when data has been generated"
    footer.position = Vector2(28, 680)
    footer.add_theme_font_size_override("font_size", 12)
    footer.add_theme_color_override("font_color", Color(0.65, 0.68, 0.72))
    layer.add_child(footer)
