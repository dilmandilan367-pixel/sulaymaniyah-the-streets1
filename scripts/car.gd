extends CharacterBody3D

@export var cruise_speed := 8.0
var direction := Vector3.FORWARD
var route_limit := 115.0
var start_position := Vector3.ZERO

func _ready() -> void:
    start_position = global_position
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.0, 0.8, 4.0)
    body.mesh = mesh
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.72, 0.12, 0.08)
    paint.metallic = 0.35
    paint.roughness = 0.28
    body.material_override = paint
    body.position.y = 0.65
    add_child(body)
    var col := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.0, 1.2, 4.0)
    col.shape = shape
    col.position.y = 0.65
    add_child(col)

func _physics_process(_delta: float) -> void:
    velocity = direction * cruise_speed
    move_and_slide()
    if global_position.distance_to(start_position) > route_limit:
        global_position = start_position
