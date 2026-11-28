extends CharacterBody3D

var target: Node3D
var move_speed := 2.15
var attack_range := 1.45
var attack_timer := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _mat(color: Color, roughness := 0.95) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    return material

func _ready() -> void:
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.44
    capsule.height = 2.05
    collision.shape = capsule
    add_child(collision)

    var skin := _mat(Color(0.12, 0.17, 0.13))
    var dark := _mat(Color(0.035, 0.045, 0.04))
    var body := MeshInstance3D.new()
    var torso := CapsuleMesh.new()
    torso.radius = 0.42
    torso.height = 1.25
    body.mesh = torso
    body.position.y = 0.05
    body.material_override = skin
    add_child(body)

    var head := MeshInstance3D.new()
    var skull := SphereMesh.new()
    skull.radius = 0.27
    skull.height = 0.48
    head.mesh = skull
    head.position = Vector3(0, 0.82, -0.04)
    head.material_override = skin
    add_child(head)

    for side in [-1.0, 1.0]:
        var arm := MeshInstance3D.new()
        var limb := CapsuleMesh.new()
        limb.radius = 0.13
        limb.height = 0.95
        arm.mesh = limb
        arm.position = Vector3(side * 0.49, 0.02, -0.04)
        arm.rotation.z = side * -0.22
        arm.material_override = skin
        add_child(arm)

        var eye := MeshInstance3D.new()
        var eye_mesh := SphereMesh.new()
        eye_mesh.radius = 0.055
        eye_mesh.height = 0.11
        eye.mesh = eye_mesh
        eye.position = Vector3(side * 0.115, 0.87, -0.285)
        var eye_mat := _mat(Color(0.85, 0.015, 0.006), 0.2)
        eye_mat.emission_enabled = true
        eye_mat.emission = Color(0.9, 0.008, 0.002)
        eye_mat.emission_energy_multiplier = 2.0
        eye.material_override = eye_mat
        add_child(eye)

    var eye_light := OmniLight3D.new()
    eye_light.position = Vector3(0, 0.78, -0.35)
    eye_light.light_color = Color(1.0, 0.015, 0.005)
    eye_light.light_energy = 0.45
    eye_light.omni_range = 2.2
    add_child(eye_light)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(target):
        return
    attack_timer = maxf(0.0, attack_timer - delta)
    if target.get("is_hidden") == true:
        velocity.x = move_toward(velocity.x, 0.0, move_speed)
        velocity.z = move_toward(velocity.z, 0.0, move_speed)
    else:
        var offset: Vector3 = target.global_position - global_position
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
