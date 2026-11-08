extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/walker.gd")

var player: CharacterBody3D
var walker: CharacterBody3D
var health_label: Label
var objective_label: Label
var status_label: Label
var interact_label: Label
var vent_positions: Array[Vector3] = []
var escaped := false

func _ready() -> void:
    _create_environment()
    _create_house()
    _create_vents()
    _create_player()
    _create_walker()
    _create_hud()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _create_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.005, 0.008, 0.018)
    sky_mat.sky_horizon_color = Color(0.025, 0.03, 0.045)
    sky_mat.ground_bottom_color = Color(0.008, 0.01, 0.015)
    sky_mat.ground_horizon_color = Color(0.02, 0.022, 0.03)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.16, 0.18, 0.24)
    env.ambient_light_energy = 0.16
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world.environment = env
    add_child(world)

    var moonlight := DirectionalLight3D.new()
    moonlight.rotation_degrees = Vector3(-55, -25, 0)
    moonlight.light_color = Color(0.42, 0.48, 0.65)
    moonlight.light_energy = 0.12
    moonlight.shadow_enabled = true
    add_child(moonlight)

func _create_house() -> void:
    _add_box(Vector3(0, -0.25, 0), Vector3(24, 0.5, 28), Color(0.075, 0.08, 0.09), true)
    # Side and rear walls. The rear wall has a doorway in the middle.
    _add_box(Vector3(0, 2, 12), Vector3(24, 4, 0.35), Color(0.035, 0.04, 0.05), true)
    _add_box(Vector3(-12, 2, -1), Vector3(0.35, 4, 26), Color(0.035, 0.04, 0.05), true)
    _add_box(Vector3(12, 2, -1), Vector3(0.35, 4, 26), Color(0.035, 0.04, 0.05), true)
    _add_box(Vector3(-9, 2, -12), Vector3(6, 4, 0.35), Color(0.035, 0.04, 0.05), true)
    _add_box(Vector3(9, 2, -12), Vector3(6, 4, 0.35), Color(0.035, 0.04, 0.05), true)
    _add_box(Vector3(0, 3.65, -12), Vector3(6, 0.7, 0.35), Color(0.035, 0.04, 0.05), true)

    # Interior partitions create narrow sight lines and hiding corners.
    _add_box(Vector3(-5, 1.5, -3), Vector3(0.3, 3, 10), Color(0.045, 0.05, 0.06), true)
    _add_box(Vector3(4, 1.5, 3), Vector3(0.3, 3, 10), Color(0.045, 0.05, 0.06), true)
    _add_box(Vector3(2, 0.55, -5), Vector3(3.2, 1.1, 1.2), Color(0.12, 0.085, 0.06), true)
    _add_box(Vector3(-8, 0.8, 5), Vector3(1.4, 1.6, 1.4), Color(0.08, 0.09, 0.1), true)
    _add_box(Vector3(8, 0.6, -7), Vector3(2, 1.2, 1), Color(0.1, 0.075, 0.06), true)
    _add_box(Vector3(-8, 0.45, -2), Vector3(2.2, 0.9, 0.8), Color(0.07, 0.065, 0.06), true)

    var emergency_light := OmniLight3D.new()
    emergency_light.position = Vector3(0, 2.8, -8)
    emergency_light.light_color = Color(0.8, 0.035, 0.02)
    emergency_light.light_energy = 0.65
    emergency_light.omni_range = 8.0
    add_child(emergency_light)

    var doorway_light := OmniLight3D.new()
    doorway_light.position = Vector3(0, 2.2, -13.2)
    doorway_light.light_color = Color(0.7, 0.08, 0.035)
    doorway_light.light_energy = 0.35
    doorway_light.omni_range = 5.0
    add_child(doorway_light)

func _create_vents() -> void:
    vent_positions = [Vector3(-8.5, 0.0, 7.0), Vector3(8.0, 0.0, -5.0)]
    for vent_pos in vent_positions:
        _add_box(vent_pos + Vector3(0, 0.35, 0), Vector3(1.8, 0.7, 1.2), Color(0.045, 0.055, 0.065), false)
        var grate := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(1.5, 0.035, 0.95)
        grate.mesh = mesh
        grate.position = vent_pos + Vector3(0, 0.72, 0)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.22, 0.25, 0.28)
        mat.metallic = 0.75
        mat.roughness = 0.4
        grate.material_override = mat
        add_child(grate)

func _add_box(pos: Vector3, size: Vector3, color: Color, solid: bool) -> void:
    var parent: Node3D
    if solid:
        var body := StaticBody3D.new()
        parent = body
        add_child(body)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        collision.shape = shape
        body.add_child(collision)
    else:
        var node := Node3D.new()
        parent = node
        add_child(node)
    parent.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.95
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)

func _create_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0, 1, 7)
    add_child(player)

func _create_walker() -> void:
    walker = CharacterBody3D.new()
    walker.name = "The_Walker"
    walker.set_script(ENEMY_SCRIPT)
    walker.target = player
    walker.position = Vector3(0, 1, -7)
    add_child(walker)

func _create_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(18, 18)
    panel.custom_minimum_size = Vector2(380, 128)
    layer.add_child(panel)
    var column := VBoxContainer.new()
    panel.add_child(column)
    health_label = Label.new()
    health_label.text = "HEALTH: 100"
    column.add_child(health_label)
    objective_label = Label.new()
    objective_label.text = "OBJECTIVE: Escape the house"
    column.add_child(objective_label)
    var controls := Label.new()
    controls.text = "WASD Move | Mouse Look | Shift Run | F Flashlight | E Hide/Exit | Esc Mouse"
    controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(controls)
    status_label = Label.new()
    status_label.position = Vector2(20, 155)
    status_label.add_theme_font_size_override("font_size", 23)
    status_label.text = "NIGHTFALL // SURVIVE"
    layer.add_child(status_label)
    interact_label = Label.new()
    interact_label.anchor_left = 0.5
    interact_label.anchor_top = 0.78
    interact_label.anchor_right = 0.5
    interact_label.anchor_bottom = 0.78
    interact_label.offset_left = -180
    interact_label.offset_right = 180
    interact_label.offset_top = 0
    interact_label.offset_bottom = 35
    interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    interact_label.add_theme_font_size_override("font_size", 20)
    interact_label.text = ""
    layer.add_child(interact_label)

func update_health(value: int) -> void:
    if is_instance_valid(health_label):
        health_label.text = "HEALTH: %d" % value

func show_status(value: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = value

func try_toggle_vent() -> void:
    if not is_instance_valid(player) or escaped:
        return
    if player.is_hidden:
        player.exit_vent()
        if is_instance_valid(walker):
            walker.target = player
        show_status("STAY QUIET. FIND THE EXIT.")
        return
    var nearest := INF
    for vent_pos in vent_positions:
        var distance := player.global_position.distance_to(vent_pos)
        if distance < nearest:
            nearest = distance
    if nearest <= 2.4:
        player.enter_vent()
        show_status("HIDDEN. THE WALKER CAN'T SEE YOU.")

func _process(_delta: float) -> void:
    if not is_instance_valid(player) or escaped:
        return
    if player.is_hidden:
        interact_label.text = "PRESS E TO LEAVE THE VENT"
    else:
        var near_vent := false
        for vent_pos in vent_positions:
            if player.global_position.distance_to(vent_pos) <= 2.4:
                near_vent = true
                break
        interact_label.text = "PRESS E TO HIDE" if near_vent else ""
    if player.global_position.z < -12.8 and abs(player.global_position.x) < 2.6:
        escaped = true
        objective_label.text = "OBJECTIVE: House escaped"
        show_status("YOU ESCAPED... BUT THEY ARE STILL OUT THERE.")
        player.set_physics_process(false)
        if is_instance_valid(walker):
            walker.set_physics_process(false)
