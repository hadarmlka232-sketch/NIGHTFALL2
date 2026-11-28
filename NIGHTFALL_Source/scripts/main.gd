extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/walker.gd")

var player: CharacterBody3D
var walker: CharacterBody3D
var health_label: Label
var objective_label: Label
var status_label: Label
var interact_label: Label
var story_panel: PanelContainer
var story_title: Label
var story_text: Label
var story_hint: Label
var vent_positions: Array[Vector3] = []
var story_lines: Array[Dictionary] = []
var story_index := 0
var story_open := true
var escaped := false
var emergency_light: OmniLight3D
var elapsed := 0.0

func _ready() -> void:
    _create_environment()
    _create_house()
    _create_exterior()
    _create_vents()
    _create_player()
    _create_walker()
    _create_hud()
    _prepare_story()
    _show_story_line()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _create_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.003, 0.006, 0.014)
    sky_mat.sky_horizon_color = Color(0.025, 0.035, 0.055)
    sky_mat.ground_bottom_color = Color(0.004, 0.006, 0.01)
    sky_mat.ground_horizon_color = Color(0.018, 0.022, 0.032)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.19, 0.22, 0.3)
    env.ambient_light_energy = 0.22
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.055, 0.07, 0.095)
    env.fog_density = 0.012
    env.fog_sky_affect = 0.7
    env.glow_enabled = true
    env.glow_intensity = 0.28
    world.environment = env
    add_child(world)

    var moonlight := DirectionalLight3D.new()
    moonlight.rotation_degrees = Vector3(-48, -28, 0)
    moonlight.light_color = Color(0.38, 0.46, 0.64)
    moonlight.light_energy = 0.24
    moonlight.shadow_enabled = true
    moonlight.directional_shadow_max_distance = 55.0
    add_child(moonlight)

func _mat(color: Color, roughness := 0.88, metallic := 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    return material

func _add_box(pos: Vector3, size: Vector3, color: Color, solid := true, roughness := 0.9, metallic := 0.0) -> MeshInstance3D:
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
        parent = Node3D.new()
        add_child(parent)
    parent.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.material_override = _mat(color, roughness, metallic)
    parent.add_child(mesh_instance)
    return mesh_instance

func _add_light(pos: Vector3, color: Color, energy: float, radius: float) -> OmniLight3D:
    var light := OmniLight3D.new()
    light.position = pos
    light.light_color = color
    light.light_energy = energy
    light.omni_range = radius
    light.shadow_enabled = true
    add_child(light)
    return light

func _create_house() -> void:
    # Main shell, dark plaster walls, worn timber trim and ceiling beams.
    _add_box(Vector3(0, -0.25, 0), Vector3(24, 0.5, 28), Color(0.105, 0.095, 0.08), true)
    _add_box(Vector3(0, 4.1, 0), Vector3(24, 0.25, 28), Color(0.045, 0.045, 0.05), true)
    _add_box(Vector3(0, 2, 12), Vector3(24, 4, 0.35), Color(0.07, 0.075, 0.085), true)
    _add_box(Vector3(-12, 2, -1), Vector3(0.35, 4, 26), Color(0.065, 0.07, 0.08), true)
    _add_box(Vector3(12, 2, -1), Vector3(0.35, 4, 26), Color(0.065, 0.07, 0.08), true)
    _add_box(Vector3(-9, 2, -12), Vector3(6, 4, 0.35), Color(0.065, 0.07, 0.08), true)
    _add_box(Vector3(9, 2, -12), Vector3(6, 4, 0.35), Color(0.065, 0.07, 0.08), true)
    _add_box(Vector3(0, 3.65, -12), Vector3(6, 0.7, 0.35), Color(0.065, 0.07, 0.08), true)

    # Floorboards and skirting create a more lived-in interior.
    for i in range(15):
        _add_box(Vector3(-11.1 + float(i) * 1.58, 0.012, 0), Vector3(1.52, 0.025, 27.3), Color(0.13, 0.105, 0.075), false, 0.98)
    for x in [-11.6, 11.6]:
        _add_box(Vector3(x, 0.18, -1), Vector3(0.12, 0.28, 25.5), Color(0.16, 0.12, 0.085), false)
    for z in [-11.7, 11.7]:
        _add_box(Vector3(0, 0.18, z), Vector3(23.2, 0.28, 0.12), Color(0.16, 0.12, 0.085), false)

    # Interior walls and door frames.
    _add_box(Vector3(-5, 1.5, -3), Vector3(0.3, 3, 10), Color(0.09, 0.085, 0.08), true)
    _add_box(Vector3(4, 1.5, 3), Vector3(0.3, 3, 10), Color(0.085, 0.08, 0.075), true)
    _add_box(Vector3(-1.9, 1.45, -7.8), Vector3(6.2, 2.9, 0.22), Color(0.07, 0.065, 0.06), true)
    _add_box(Vector3(-1.9, 2.95, -7.8), Vector3(2.4, 0.18, 0.28), Color(0.18, 0.12, 0.075), false)

    # Kitchen counter, cabinets, sink and refrigerator.
    _add_box(Vector3(8.8, 0.9, -8.6), Vector3(5.2, 1.5, 1.25), Color(0.16, 0.13, 0.1), true)
    _add_box(Vector3(8.8, 1.72, -8.6), Vector3(5.35, 0.12, 1.35), Color(0.25, 0.24, 0.21), false, 0.32)
    for i in range(4):
        _add_box(Vector3(6.7 + float(i) * 1.35, 0.9, -7.94), Vector3(1.1, 1.25, 0.045), Color(0.105, 0.085, 0.07), false)
        _add_box(Vector3(6.7 + float(i) * 1.35, 0.95, -7.88), Vector3(0.08, 0.32, 0.06), Color(0.42, 0.36, 0.25), false, 0.3, 0.65)
    _add_box(Vector3(10.5, 1.7, -10.1), Vector3(1.25, 2.9, 1.2), Color(0.27, 0.29, 0.3), true, 0.4, 0.25)
    _add_box(Vector3(10.5, 1.72, -9.48), Vector3(0.035, 2.5, 0.035), Color(0.55, 0.58, 0.6), false, 0.25, 0.8)

    # Dining table and chairs.
    _add_box(Vector3(0.5, 1.05, -1.5), Vector3(3.4, 0.18, 1.8), Color(0.2, 0.14, 0.085), true)
    for x in [-0.9, 1.9]:
        for z in [-2.15, -0.85]:
            _add_box(Vector3(x, 0.5, z), Vector3(0.13, 1.0, 0.13), Color(0.12, 0.085, 0.055), true)
    for x in [-1.2, 2.2]:
        _add_box(Vector3(x, 0.55, -3.2), Vector3(0.8, 1.1, 0.8), Color(0.13, 0.1, 0.075), true)
        _add_box(Vector3(x, 1.15, -3.55), Vector3(0.8, 1.2, 0.12), Color(0.13, 0.1, 0.075), true)

    # Sofa, coffee table and scattered furniture in the living room.
    _add_box(Vector3(-8.2, 0.65, 1.2), Vector3(3.8, 1.15, 1.45), Color(0.12, 0.095, 0.085), true)
    _add_box(Vector3(-8.2, 1.28, 1.75), Vector3(3.8, 1.15, 0.3), Color(0.15, 0.12, 0.1), true)
    _add_box(Vector3(-8.2, 1.12, 0.55), Vector3(3.8, 0.18, 1.3), Color(0.17, 0.13, 0.11), false)
    _add_box(Vector3(-7.8, 0.5, -1.4), Vector3(2.5, 0.18, 1.2), Color(0.2, 0.15, 0.1), true)
    for x in [-8.8, -6.8]:
        for z in [-1.8, -1.0]:
            _add_box(Vector3(x, 0.24, z), Vector3(0.1, 0.5, 0.1), Color(0.1, 0.07, 0.045), true)

    # Family photograph: a warm framed keepsake on the wall.
    _add_box(Vector3(-11.72, 2.35, -5.0), Vector3(0.08, 1.25, 1.65), Color(0.24, 0.17, 0.1), false, 0.55)
    _add_box(Vector3(-11.66, 2.35, -5.0), Vector3(0.025, 1.03, 1.42), Color(0.32, 0.27, 0.21), false, 0.8)
    _add_box(Vector3(-11.63, 2.35, -5.0), Vector3(0.018, 0.82, 1.18), Color(0.18, 0.23, 0.25), false, 0.7)

    # Windows with cold glass and damaged wooden frames.
    for z in [-8.0, 3.0]:
        _add_box(Vector3(-11.77, 2.25, z), Vector3(0.06, 1.6, 2.6), Color(0.035, 0.07, 0.11), false, 0.18, 0.25)
        _add_box(Vector3(-11.7, 2.25, z), Vector3(0.13, 0.08, 2.8), Color(0.18, 0.13, 0.085), false)
        _add_box(Vector3(-11.7, 2.25, z), Vector3(0.13, 1.7, 0.08), Color(0.18, 0.13, 0.085), false)
        _add_box(Vector3(-11.69, 2.25, z), Vector3(0.14, 1.65, 0.06), Color(0.18, 0.13, 0.085), false)
    # Debris and overturned objects.
    _add_box(Vector3(6.4, 0.18, 4.0), Vector3(1.4, 0.35, 0.75), Color(0.11, 0.09, 0.07), true)
    _add_box(Vector3(7.2, 0.3, 3.6), Vector3(0.8, 0.55, 0.12), Color(0.16, 0.13, 0.1), false)
    _add_box(Vector3(-2.2, 0.14, 5.1), Vector3(0.9, 0.25, 0.5), Color(0.08, 0.085, 0.09), true)

    # Red emergency lighting and a single weak warm lamp.
    emergency_light = _add_light(Vector3(0, 2.8, -8), Color(0.9, 0.025, 0.012), 0.9, 10.0)
    var lamp := _add_light(Vector3(-8.0, 2.6, 1.0), Color(1.0, 0.48, 0.2), 0.45, 5.5)
    lamp.shadow_enabled = false
    _add_box(Vector3(-8.0, 3.75, 1.0), Vector3(0.5, 0.12, 0.5), Color(0.28, 0.22, 0.13), false, 0.35, 0.5)

func _create_exterior() -> void:
    _add_box(Vector3(0, -0.55, -23), Vector3(70, 0.5, 32), Color(0.045, 0.052, 0.06), true)
    _add_box(Vector3(0, -0.27, -30), Vector3(70, 0.08, 8), Color(0.075, 0.08, 0.085), false, 0.98)
    for x in [-22, -15, 15, 22]:
        _add_box(Vector3(x, 2.4, -27), Vector3(0.5, 4.8, 0.5), Color(0.045, 0.055, 0.05), true)
        _add_box(Vector3(x, 5.0, -27), Vector3(1.0, 0.25, 1.0), Color(0.065, 0.075, 0.07), false)
    # A wrecked car silhouette beyond the front yard.
    _add_box(Vector3(7.5, 0.65, -25), Vector3(5.2, 1.15, 2.35), Color(0.055, 0.07, 0.075), true, 0.45, 0.35)
    _add_box(Vector3(7.5, 1.55, -25), Vector3(2.8, 0.85, 1.9), Color(0.045, 0.06, 0.07), false, 0.25, 0.45)
    for x in [5.6, 9.4]:
        for z in [-26.0, -24.0]:
            var wheel := MeshInstance3D.new()
            var cylinder := CylinderMesh.new()
            cylinder.top_radius = 0.48
            cylinder.bottom_radius = 0.48
            cylinder.height = 0.28
            wheel.mesh = cylinder
            wheel.position = Vector3(x, 0.48, z)
            wheel.rotation_degrees.z = 90
            wheel.material_override = _mat(Color(0.012, 0.014, 0.016), 0.98)
            add_child(wheel)
    _add_light(Vector3(0, 4.5, -20), Color(0.35, 0.42, 0.58), 0.35, 16.0)

func _create_vents() -> void:
    vent_positions = [Vector3(-8.5, 0.0, 7.0), Vector3(8.0, 0.0, -5.0)]
    for vent_pos in vent_positions:
        _add_box(vent_pos + Vector3(0, 0.35, 0), Vector3(1.8, 0.7, 1.2), Color(0.035, 0.045, 0.055), false, 0.45, 0.6)
        for i in range(7):
            _add_box(vent_pos + Vector3(-0.62 + float(i) * 0.2, 0.74, 0), Vector3(0.045, 0.035, 0.95), Color(0.28, 0.31, 0.34), false, 0.3, 0.75)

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
    panel.custom_minimum_size = Vector2(400, 116)
    layer.add_child(panel)
    var column := VBoxContainer.new()
    panel.add_child(column)
    health_label = Label.new()
    health_label.text = "VITAL SIGNS  //  100%"
    column.add_child(health_label)
    objective_label = Label.new()
    objective_label.text = "MISSION: Find a way out"
    column.add_child(objective_label)
    var controls := Label.new()
    controls.text = "WASD Move  |  Mouse Look  |  Shift Run  |  V Camera  |  F Flashlight  |  E Hide  |  Space Next"
    controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(controls)
    status_label = Label.new()
    status_label.position = Vector2(22, 150)
    status_label.add_theme_font_size_override("font_size", 21)
    status_label.text = "BLACKWOOD CITY  //  02:17 AM"
    layer.add_child(status_label)
    interact_label = Label.new()
    interact_label.anchor_left = 0.5
    interact_label.anchor_top = 0.79
    interact_label.anchor_right = 0.5
    interact_label.anchor_bottom = 0.79
    interact_label.offset_left = -230
    interact_label.offset_right = 230
    interact_label.offset_bottom = 34
    interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    interact_label.add_theme_font_size_override("font_size", 20)
    layer.add_child(interact_label)

    story_panel = PanelContainer.new()
    story_panel.anchor_left = 0.5
    story_panel.anchor_top = 0.64
    story_panel.anchor_right = 0.5
    story_panel.anchor_bottom = 0.64
    story_panel.offset_left = -370
    story_panel.offset_top = 0
    story_panel.offset_right = 370
    story_panel.offset_bottom = 185
    layer.add_child(story_panel)
    var story_column := VBoxContainer.new()
    story_panel.add_child(story_column)
    story_title = Label.new()
    story_title.add_theme_font_size_override("font_size", 23)
    story_column.add_child(story_title)
    story_text = Label.new()
    story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    story_text.custom_minimum_size = Vector2(700, 95)
    story_text.add_theme_font_size_override("font_size", 17)
    story_column.add_child(story_text)
    story_hint = Label.new()
    story_hint.text = "SPACE / ENTER  —  CONTINUE"
    story_column.add_child(story_hint)

func _prepare_story() -> void:
    story_lines = [
        {"title": "NIGHTFALL  //  BLACKWOOD CITY", "text": "02:17 AM. The power has been gone for three days. The streets are silent, and the emergency broadcasts have stopped."},
        {"title": "HOME", "text": "You are a father. Your wife and two young children were taken before you could reach them. Their rooms are empty. You can still hear something moving inside the house."},
        {"title": "THE CHANGE", "text": "The creatures do not simply kill people. They take them. The few survivors say the missing return as something else."},
        {"title": "RUN", "text": "A heavy impact shakes the front door. Your flashlight is the only light left. Find a ventilation shaft, hide from the creature, and get outside."}
    ]

func _show_story_line() -> void:
    if story_index >= story_lines.size():
        story_open = false
        story_panel.visible = false
        if is_instance_valid(player):
            player.set_physics_process(true)
        objective_label.text = "MISSION: Find a ventilation shaft and escape"
        show_status("SOMETHING IS INSIDE THE HOUSE.")
        return
    var line: Dictionary = story_lines[story_index]
    story_title.text = str(line["title"])
    story_text.text = str(line["text"])
    story_panel.visible = true
    story_open = true
    if is_instance_valid(player):
        player.set_physics_process(false)

func _unhandled_input(event: InputEvent) -> void:
    if story_open and event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
            story_index += 1
            _show_story_line()
            get_viewport().set_input_as_handled()

func is_story_open() -> bool:
    return story_open

func update_health(value: int) -> void:
    if is_instance_valid(health_label):
        health_label.text = "VITAL SIGNS  //  %d%%" % value

func show_status(value: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = value

func try_toggle_vent() -> void:
    if story_open or not is_instance_valid(player) or escaped:
        return
    if player.is_hidden:
        player.exit_vent()
        if is_instance_valid(walker):
            walker.target = player
        show_status("KEEP MOVING. DO NOT LOOK BACK.")
        return
    var nearest := INF
    for vent_pos in vent_positions:
        nearest = minf(nearest, player.global_position.distance_to(vent_pos))
    if nearest <= 2.4:
        player.enter_vent()
        show_status("HIDDEN. HOLD YOUR BREATH.")
    else:
        show_status("FIND A VENTILATION SHAFT.")

func _process(delta: float) -> void:
    elapsed += delta
    if is_instance_valid(emergency_light):
        emergency_light.light_energy = 0.65 + absf(sin(elapsed * 8.0)) * 0.42
    if not is_instance_valid(player) or escaped or story_open:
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
    if player.global_position.z < -12.8 and absf(player.global_position.x) < 2.6:
        escaped = true
        objective_label.text = "MISSION COMPLETE: You escaped the house"
        show_status("CHAPTER 1  //  THE CITY HAS FALLEN")
        player.set_physics_process(false)
        if is_instance_valid(walker):
            walker.set_physics_process(false)
        story_lines = [
            {"title": "OUTSIDE", "text": "Cold rain hits your face. Blackwood City is gone. In the distance, a military siren cuts through the darkness — then suddenly stops."},
            {"title": "A VOICE ON THE RADIO", "text": "A broken radio crackles nearby: '...if anyone can hear this, head for the old hospital. Do not trust the infected. There may be a way to bring them back.'"},
            {"title": "YOUR PROMISE", "text": "You look back at the dark house. You will find your family. No matter what is waiting in the city."}
        ]
        story_index = 0
        _show_story_line()
