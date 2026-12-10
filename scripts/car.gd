extends CharacterBody3D

@export var max_speed := 34.0
@export var acceleration := 22.0
@export var braking := 38.0
@export var steering_speed := 1.8
@export var cruise_speed := 8.0
var direction := Vector3.FORWARD
var speed := 0.0
var driver: CharacterBody3D
var camera: Camera3D
var traffic_mode := false
var paint_color := Color(0.12, 0.32, 0.62)

func _ready() -> void:
    add_to_group("vehicles")
    _build_vehicle()

func _build_vehicle() -> void:
    var paint := StandardMaterial3D.new()
    paint.albedo_color = paint_color
    paint.metallic = 0.48
    paint.roughness = 0.26
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.045, 0.09, 0.13)
    glass.metallic = 0.25
    glass.roughness = 0.12
    var body := MeshInstance3D.new()
    var body_mesh := BoxMesh.new()
    body_mesh.size = Vector3(2.05, 0.62, 4.25)
    body.mesh = body_mesh
    body.material_override = paint
    body.position.y = 0.72
    add_child(body)
    var cabin := MeshInstance3D.new()
    var cabin_mesh := BoxMesh.new()
    cabin_mesh.size = Vector3(1.65, 0.7, 2.0)
    cabin.mesh = cabin_mesh
    cabin.material_override = glass
    cabin.position = Vector3(0, 1.3, -0.18)
    add_child(cabin)
    for side in [-1.0, 1.0]:
        for axle in [-1.35, 1.35]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.38
            wheel_mesh.bottom_radius = 0.38
            wheel_mesh.height = 0.22
            wheel.mesh = wheel_mesh
            wheel.rotation_degrees.z = 90
            wheel.position = Vector3(side * 1.02, 0.42, axle)
            wheel.material_override = StandardMaterial3D.new()
            wheel.material_override.albedo_color = Color(0.025, 0.03, 0.035)
            add_child(wheel)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.05, 1.35, 4.25)
    collision.shape = shape
    collision.position.y = 0.8
    add_child(collision)
    camera = Camera3D.new()
    camera.position = Vector3(0, 3.6, 8.5)
    camera.rotation_degrees = Vector3(12, 0, 0)
    camera.current = false
    add_child(camera)

func enter_vehicle(player: CharacterBody3D) -> void:
    if traffic_mode or driver != null:
        return
    driver = player
    driver.hide()
    driver.set_physics_process(false)
    driver.set_process_unhandled_input(false)
    camera.current = true

func exit_vehicle() -> void:
    if driver == null:
        return
    var old_driver := driver
    driver = null
    old_driver.global_position = global_position + global_transform.basis.x * 2.8 + Vector3.UP * 0.2
    old_driver.show()
    old_driver.set_physics_process(true)
    old_driver.set_process_unhandled_input(true)
    old_driver.get_node_or_null("CameraPivot/Camera3D")
    var player_camera := old_driver.find_child("Camera3D", true, false)
    if player_camera is Camera3D:
        player_camera.current = true
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if driver != null and event is InputEventKey and event.pressed and event.keycode == KEY_E:
        exit_vehicle()

func _physics_process(delta: float) -> void:
    if traffic_mode:
        velocity = direction.normalized() * cruise_speed
        move_and_slide()
        return
    if driver == null:
        speed = move_toward(speed, 0.0, braking * delta)
        return
    var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
    var steer := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    if abs(throttle) > 0.01:
        speed = move_toward(speed, throttle * max_speed, acceleration * delta)
    else:
        speed = move_toward(speed, 0.0, braking * 0.35 * delta)
    if Input.is_action_pressed("brake"):
        speed = move_toward(speed, 0.0, braking * delta)
    if abs(speed) > 0.5:
        rotate_y(-steer * steering_speed * delta * sign(speed))
    var forward := -global_transform.basis.z
    velocity.x = forward.x * speed
    velocity.z = forward.z * speed
    velocity.y -= 18.0 * delta
    move_and_slide()
