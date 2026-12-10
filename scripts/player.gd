extends CharacterBody3D

@export var walk_speed := 7.0
@export var sprint_speed := 12.0
@export var acceleration := 18.0
@export var jump_velocity := 5.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var camera: Camera3D
var mouse_captured := false

func _ready() -> void:
    add_to_group("player")
    _build_player()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    mouse_captured = true

func _build_player() -> void:
    var body_mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.8
    body_mesh.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.32, 0.72)
    body_mesh.material_override = mat
    body_mesh.position.y = 0.9
    add_child(body_mesh)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.8
    collision.shape = shape
    collision.position.y = 0.9
    add_child(collision)

    camera_pivot = Node3D.new()
    camera_pivot.name = "CameraPivot"
    camera_pivot.position.y = 1.55
    add_child(camera_pivot)

    # A spring arm keeps the third-person camera behind the character and
    # retracts it when a wall or building gets between the camera and player.
    var spring_arm := SpringArm3D.new()
    spring_arm.name = "CameraSpringArm"
    spring_arm.spring_length = 5.6
    spring_arm.margin = 0.25
    spring_arm.rotation.x = deg_to_rad(10.0)
    camera_pivot.add_child(spring_arm)

    camera = Camera3D.new()
    camera.name = "Camera3D"
    camera.position = Vector3.ZERO
    camera.current = true
    spring_arm.add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        mouse_captured = true
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        mouse_captured = false
    if event is InputEventMouseMotion and mouse_captured:
        rotate_y(-event.relative.x * 0.0025)
        camera_pivot.rotate_x(-event.relative.y * 0.002)
        camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-45), deg_to_rad(45))

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = jump_velocity

    if Input.is_action_just_pressed("interact"):
        var nearest: Node3D
        var nearest_distance := 4.5
        for vehicle in get_tree().get_nodes_in_group("vehicles"):
            if vehicle is Node3D and not vehicle.get("traffic_mode"):
                var distance := global_position.distance_to(vehicle.global_position)
                if distance < nearest_distance:
                    nearest = vehicle
                    nearest_distance = distance
        if nearest != null:
            nearest.call("enter_vehicle", self)
            return

    # Explicit signs: W = -Z (forward), S = +Z (reverse).
    # This avoids accidental reversal from axis ordering or input-vector conventions.
    var move_x := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    var move_z := Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    var local_input := Vector3(move_x, 0.0, move_z).normalized()
    var direction := (global_transform.basis * local_input).normalized()
    var target_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
    if direction.length_squared() > 0.001:
        velocity.x = move_toward(velocity.x, direction.x * target_speed, acceleration * delta)
        velocity.z = move_toward(velocity.z, direction.z * target_speed, acceleration * delta)
    else:
        velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
        velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
    move_and_slide()
