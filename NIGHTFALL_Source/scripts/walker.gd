extends CharacterBody3D

var target: Node3D
var move_speed := 2.25
var attack_range := 1.35
var attack_timer := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.46
    capsule.height = 2.0
    collision.shape = capsule
    add_child(collision)

    var body_mesh := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.46
    mesh.height = 2.0
    body_mesh.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.19, 0.25, 0.18)
    material.roughness = 1.0
    body_mesh.material_override = material
    add_child(body_mesh)

    var eye_light := OmniLight3D.new()
    eye_light.position = Vector3(0, 0.55, -0.34)
    eye_light.light_color = Color(1.0, 0.015, 0.005)
    eye_light.light_energy = 0.8
    eye_light.omni_range = 2.0
    add_child(eye_light)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(target):
        return
    attack_timer = max(0.0, attack_timer - delta)
    if target.get("is_hidden") == true:
        velocity.x = move_toward(velocity.x, 0.0, move_speed)
        velocity.z = move_toward(velocity.z, 0.0, move_speed)
    else:
        var offset := target.global_position - global_position
        offset.y = 0.0
        if offset.length() > attack_range:
            var direction := offset.normalized()
            velocity.x = direction.x * move_speed
            velocity.z = direction.z * move_speed
            look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
        else:
            velocity.x = 0.0
            velocity.z = 0.0
            if attack_timer <= 0.0:
                if target.has_method("take_damage"):
                    target.take_damage(10)
                attack_timer = 1.1
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0
    move_and_slide()
