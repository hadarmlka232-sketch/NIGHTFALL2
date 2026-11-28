extends CharacterBody3D

const WALK_SPEED := 4.2
const RUN_SPEED := 6.8
const JUMP_VELOCITY := 4.2
const MOUSE_SENSITIVITY := 0.0022

var health := 100
var is_hidden := false
var third_person := false
var camera_pivot: Node3D
var camera: Camera3D
var flashlight: SpotLight3D
var body_collision: CollisionShape3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
    body_collision = CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.34
    capsule.height = 1.8
    body_collision.shape = capsule
    add_child(body_collision)

    var body_mesh := MeshInstance3D.new()
    var body_capsule := CapsuleMesh.new()
    body_capsule.radius = 0.32
    body_capsule.height = 1.72
    body_mesh.mesh = body_capsule
    body_mesh.position.y = -0.04
    var body_mat := StandardMaterial3D.new()
    body_mat.albedo_color = Color(0.12, 0.14, 0.17)
    body_mat.roughness = 0.92
    body_mesh.material_override = body_mat
    add_child(body_mesh)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.19
    head_mesh.height = 0.38
    head.mesh = head_mesh
    head.position = Vector3(0, 0.78, 0)
    head.material_override = body_mat
    add_child(head)

    camera_pivot = Node3D.new()
    camera_pivot.position.y = 0.58
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 78.0
    camera_pivot.add_child(camera)

    flashlight = SpotLight3D.new()
    flashlight.position = Vector3(0.12, -0.08, -0.12)
    flashlight.light_energy = 3.8
    flashlight.spot_range = 24.0
    flashlight.spot_angle = 31.0
    flashlight.shadow_enabled = true
    camera.add_child(flashlight)
    _apply_camera_mode()

func _apply_camera_mode() -> void:
    if not is_instance_valid(camera):
        return
    third_person = not third_person if false else third_person
    if third_person:
        camera.position = Vector3(0.55, 0.18, 4.2)
        camera.fov = 72.0
        body_collision.disabled = false
        for child in get_children():
            if child is MeshInstance3D:
                child.visible = true
    else:
        camera.position = Vector3.ZERO
        camera.fov = 78.0
        for child in get_children():
            if child is MeshInstance3D:
                child.visible = false

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_hidden:
        rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
        camera_pivot.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
        camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, -1.35, 1.35)
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_F and not is_hidden:
            flashlight.visible = not flashlight.visible
        elif event.keycode == KEY_V and not is_hidden:
            third_person = not third_person
            _apply_camera_mode()
        elif event.keycode == KEY_E:
            var game := get_parent()
            if game.has_method("try_toggle_vent"):
                game.try_toggle_vent()
        elif event.keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    var game := get_parent()
    if is_hidden or (game.has_method("is_story_open") and game.is_story_open()):
        velocity = Vector3.ZERO
        return
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0
        if Input.is_key_pressed(KEY_SPACE):
            velocity.y = JUMP_VELOCITY
    var input_vector := Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    )
    var direction := (transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
    var current_speed := RUN_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
    if direction.length() > 0.0:
        velocity.x = direction.x * current_speed
        velocity.z = direction.z * current_speed
    else:
        velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED)
        velocity.z = move_toward(velocity.z, 0.0, WALK_SPEED)
    move_and_slide()

func enter_vent() -> void:
    is_hidden = true
    visible = false
    body_collision.disabled = true
    collision_layer = 0
    collision_mask = 0
    flashlight.visible = false
    velocity = Vector3.ZERO

func exit_vent() -> void:
    is_hidden = false
    visible = true
    body_collision.disabled = false
    collision_layer = 1
    collision_mask = 1
    global_position.y = 1.0
    _apply_camera_mode()

func take_damage(amount: int) -> void:
    if is_hidden:
        return
    health = maxi(0, health - amount)
    var game := get_parent()
    if game.has_method("update_health"):
        game.update_health(health)
    if health <= 0:
        if game.has_method("show_status"):
            game.show_status("YOU WERE TAKEN  //  RESTART THE GAME")
        set_physics_process(false)
