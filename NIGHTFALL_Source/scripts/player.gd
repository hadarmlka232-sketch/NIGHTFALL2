extends CharacterBody3D

const WALK_SPEED := 4.2
const RUN_SPEED := 6.8
const MOUSE_SENSITIVITY := 0.0022

var health := 100
var is_hidden := false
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

    camera_pivot = Node3D.new()
    camera_pivot.position.y = 0.55
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 82.0
    camera_pivot.add_child(camera)

    flashlight = SpotLight3D.new()
    flashlight.position = Vector3(0.12, -0.08, -0.12)
    flashlight.light_energy = 3.2
    flashlight.spot_range = 19.0
    flashlight.spot_angle = 34.0
    flashlight.shadow_enabled = true
    camera.add_child(flashlight)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_hidden:
        rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
        camera_pivot.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
        camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, -1.45, 1.45)
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_F and not is_hidden:
            flashlight.visible = not flashlight.visible
        elif event.keycode == KEY_E:
            var game := get_parent()
            if game.has_method("try_toggle_vent"):
                game.try_toggle_vent()
        elif event.keycode == KEY_ESCAPE:
            if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
                Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
            else:
                Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    if is_hidden:
        velocity = Vector3.ZERO
        return
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0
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

func take_damage(amount: int) -> void:
    if is_hidden:
        return
    health = max(0, health - amount)
    var game := get_parent()
    if game.has_method("update_health"):
        game.update_health(health)
    if health <= 0:
        if game.has_method("show_status"):
            game.show_status("YOU WERE CAUGHT // RESTART THE GAME")
        set_physics_process(false)
