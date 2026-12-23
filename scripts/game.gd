extends Control

const STARTING_STAMINA := 5
const STARTING_DECK_SIZE := 12
const CARDS_PER_HAND := 3
const MATCH_ROUNDS := 3
const ROUND_REWARD := 5

const CARD_POOL := [
    {"name":"ASH", "power":1, "kind":"normal", "description":"Тиха карта"},
    {"name":"BELL", "power":2, "kind":"normal", "description":"Слабкий сигнал"},
    {"name":"VEIL", "power":3, "kind":"normal", "description":"Прихована сила"},
    {"name":"CANDLE", "power":4, "kind":"normal", "description":"Світло в темряві"},
    {"name":"KEY", "power":5, "kind":"normal", "description":"Відмикає шанс"},
    {"name":"CROWN", "power":6, "kind":"normal", "description":"Важка перевага"},
    {"name":"MIRROR", "power":2, "kind":"mirror", "description":"Отримує +2, якщо суперник сильніший"},
    {"name":"VOID", "power":3, "kind":"void", "description":"Нейтралізує бонус суперника"},
    {"name":"ORACLE", "power":1, "kind":"oracle", "description":"Отримує +2 проти особливої карти"},
    {"name":"JESTER", "power":4, "kind":"jester", "description":"Випадковий бонус або штраф"},
    {"name":"DEBT", "power":5, "kind":"debt", "description":"+3 сили, але -1 витривалість"},
    {"name":"FATE", "power":3, "kind":"fate", "description":"Сила змінюється випадково"}
]

const BG := Color("#090b0e")
const PANEL := Color("#11171c")
const PANEL_LIGHT := Color("#1b252b")
const GOLD := Color("#d5b27a")
const PALE := Color("#e8e0d2")
const MUTED := Color("#89949a")
const RED := Color("#9b514b")
const TEAL := Color("#6f9c91")

var rng := RandomNumberGenerator.new()
var player_hand: Array[Dictionary] = []
var rival_hand: Array[Dictionary] = []
var player_stamina := STARTING_STAMINA
var rival_stamina := STARTING_STAMINA
var score := 0
var round_index := 0
var player_wins := 0
var rival_wins := 0
var eye_used := false
var match_over := false
var busy := false
var selected_index := -1
var planned_rival_card: Dictionary = {}

var status_label: Label
var round_label: Label
var player_stamina_label: Label
var rival_stamina_label: Label
var score_label: Label
var rival_card_label: Label
var player_card_label: Label
var hand_box: HBoxContainer
var log_label: Label
var eye_button: Button
var restart_button: Button
var action_row: HBoxContainer
var card_buttons: Array[Button] = []
var result_panel: PanelContainer
var table_panel: PanelContainer

func _ready() -> void:
    rng.randomize()
    _build_interface()
    _new_match()

func _build_interface() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var background := ColorRect.new()
    background.color = BG
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    var back_glow := ColorRect.new()
    back_glow.color = Color("#171c20")
    back_glow.anchor_left = 0.08
    back_glow.anchor_top = 0.0
    back_glow.anchor_right = 0.92
    back_glow.anchor_bottom = 1.0
    add_child(back_glow)

    var top_line := ColorRect.new()
    top_line.color = Color("#806746")
    top_line.anchor_left = 0.08
    top_line.anchor_right = 0.92
    top_line.offset_top = 2
    top_line.offset_bottom = 3
    top_line.custom_minimum_size.y = 1
    add_child(top_line)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 42)
    margin.add_theme_constant_override("margin_right", 42)
    margin.add_theme_constant_override("margin_top", 22)
    margin.add_theme_constant_override("margin_bottom", 20)
    add_child(margin)

    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 13)
    margin.add_child(root)

    var header := HBoxContainer.new()
    header.custom_minimum_size.y = 42
    root.add_child(header)

    var title_column := VBoxContainer.new()
    title_column.add_theme_constant_override("separation", 0)
    title_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title_column)
    var title := _label("LAST CHANCE", 25, PALE)
    title.add_theme_font_size_override("font_size", 25)
    title_column.add_child(title)
    var subtitle := _label("ZERO CHANCE  /  PRIVATE TABLE", 9, GOLD)
    subtitle.add_theme_color_override("font_color", GOLD)
    title_column.add_child(subtitle)

    round_label = _label("ROUND 01 / 03", 13, GOLD)
    round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    round_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(round_label)

    var stats := HBoxContainer.new()
    stats.add_theme_constant_override("separation", 10)
    stats.custom_minimum_size.y = 56
    root.add_child(stats)
    stats.add_child(_make_stat_panel("YOU", "5", "STAMINA", true))
    stats.add_child(_make_stat_panel("OPPONENT", "5", "STAMINA", false))
    stats.add_child(_make_score_panel())

    table_panel = PanelContainer.new()
    table_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    table_panel.add_theme_stylebox_override("panel", _style(PANEL, "#38434a", 18, 1))
    root.add_child(table_panel)

    var table := VBoxContainer.new()
    table.add_theme_constant_override("separation", 8)
    table_panel.add_child(table)

    var rival_header := HBoxContainer.new()
    rival_header.alignment = BoxContainer.ALIGNMENT_CENTER
    table.add_child(rival_header)
    var rival_name := _label("THE OTHER SIDE", 12, Color("#c4a78d"))
    rival_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rival_header.add_child(rival_name)

    var rival_stage := CenterContainer.new()
    rival_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
    table.add_child(rival_stage)
    var rival_visual := VBoxContainer.new()
    rival_visual.alignment = BoxContainer.ALIGNMENT_CENTER
    rival_visual.add_theme_constant_override("separation", 3)
    rival_stage.add_child(rival_visual)
    var sigil := _label("◈", 48, Color("#79685a"))
    sigil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rival_visual.add_child(sigil)
    rival_card_label = _label("A presence watches from the dark", 13, MUTED)
    rival_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rival_visual.add_child(rival_card_label)

    var divider_row := HBoxContainer.new()
    divider_row.add_theme_constant_override("separation", 10)
    table.add_child(divider_row)
    var left_rule := ColorRect.new()
    left_rule.color = Color("#4b4035")
    left_rule.custom_minimum_size = Vector2(0, 1)
    left_rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    divider_row.add_child(left_rule)
    var middle_mark := _label("CHOOSE YOUR CARD", 10, GOLD)
    middle_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    divider_row.add_child(middle_mark)
    var right_rule := ColorRect.new()
    right_rule.color = Color("#4b4035")
    right_rule.custom_minimum_size = Vector2(0, 1)
    right_rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    divider_row.add_child(right_rule)

    player_card_label = _label("YOUR HAND", 11, MUTED)
    player_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    table.add_child(player_card_label)

    var hand_center := CenterContainer.new()
    hand_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
    table.add_child(hand_center)
    hand_box = HBoxContainer.new()
    hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
    hand_box.add_theme_constant_override("separation", 16)
    hand_center.add_child(hand_box)

    status_label = _label("Choose one card.", 14, PALE)
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    root.add_child(status_label)

    log_label = _label("The room is quiet. The table is waiting.", 10, MUTED)
    log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    root.add_child(log_label)

    action_row = HBoxContainer.new()
    action_row.alignment = BoxContainer.ALIGNMENT_CENTER
    action_row.add_theme_constant_override("separation", 12)
    root.add_child(action_row)

    eye_button = Button.new()
    eye_button.text = "EYE OF TRUTH"
    eye_button.custom_minimum_size = Vector2(176, 42)
    eye_button.pressed.connect(_use_eye)
    _style_button(eye_button, false)
    action_row.add_child(eye_button)

    restart_button = Button.new()
    restart_button.text = "RESTART MATCH"
    restart_button.custom_minimum_size = Vector2(176, 42)
    restart_button.pressed.connect(_new_match)
    _style_button(restart_button, true)
    action_row.add_child(restart_button)

func _make_stat_panel(caption: String, value: String, suffix: String, is_player: bool) -> Control:
    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.add_theme_stylebox_override("panel", _style("#131a1f", "#303b40", 9, 1))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    panel.add_child(row)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 0)
    row.add_child(col)
    var top := _label(caption, 9, MUTED)
    col.add_child(top)
    var value_label := _label(value, 20, PALE if is_player else Color("#c5a18e"))
    col.add_child(value_label)
    if is_player:
        player_stamina_label = value_label
    else:
        rival_stamina_label = value_label
    var small := _label(suffix, 8, GOLD)
    small.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    row.add_child(small)
    return panel

func _make_score_panel() -> Control:
    var panel := PanelContainer.new()
    panel.custom_minimum_size.x = 150
    panel.add_theme_stylebox_override("panel", _style("#211c17", "#6b583e", 9, 1))
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 8)
    panel.add_child(row)
    var label_col := VBoxContainer.new()
    label_col.add_theme_constant_override("separation", 0)
    row.add_child(label_col)
    label_col.add_child(_label("TABLE SCORE", 9, MUTED))
    score_label = _label("000", 20, GOLD)
    label_col.add_child(score_label)
    return panel

func _label(value: String, size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    return label

func _style(fill: String, border: String, radius: int, border_width: int = 1) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = Color(fill)
    box.border_color = Color(border)
    box.set_border_width_all(border_width)
    box.set_corner_radius_all(radius)
    box.content_margin_left = 14
    box.content_margin_right = 14
    box.content_margin_top = 9
    box.content_margin_bottom = 9
    return box

func _style_button(button: Button, secondary: bool) -> void:
    button.add_theme_font_size_override("font_size", 11)
    button.add_theme_color_override("font_color", PALE)
    button.add_theme_color_override("font_hover_color", Color("#fff4df"))
    var fill := "#1b2529" if secondary else "#59452f"
    var border := "#52615e" if secondary else "#b08a55"
    button.add_theme_stylebox_override("normal", _style(fill, border, 8, 1))
    button.add_theme_stylebox_override("hover", _style("#2c393b" if secondary else "#755b39", "#d0b078", 8, 1))
    button.add_theme_stylebox_override("pressed", _style("#101719", "#d0b078", 8, 1))
    button.add_theme_stylebox_override("disabled", _style("#171c1e", "#343b3c", 8, 1))

func _new_match() -> void:
    for child in action_row.get_children():
        if child != eye_button and child != restart_button:
            child.queue_free()
    player_stamina = STARTING_STAMINA
    rival_stamina = STARTING_STAMINA
    score = 0
    round_index = 0
    player_wins = 0
    rival_wins = 0
    eye_used = false
    match_over = false
    busy = false
    log_label.text = "A new match begins. Round victory: +%d score." % ROUND_REWARD
    _start_round()

func _start_round() -> void:
    if round_index >= MATCH_ROUNDS:
        _finish_match()
        return
    round_index += 1
    selected_index = -1
    player_hand.clear()
    rival_hand.clear()
    var deck: Array[Dictionary] = []
    if CARD_POOL.size() != STARTING_DECK_SIZE:
        push_error("CARD_POOL must contain exactly STARTING_DECK_SIZE cards.")
        return
    for card in CARD_POOL:
        deck.append(card.duplicate(true))
    deck.shuffle()
    for i in range(CARDS_PER_HAND):
        player_hand.append(deck.pop_back())
        rival_hand.append(deck.pop_back())
    planned_rival_card = _ai_choose_card()
    _refresh_ui()
    status_label.text = "Choose one of your three cards."
    rival_card_label.text = "A presence watches from the dark"
    player_card_label.text = "YOUR HAND"
    _animate_table()

func _animate_table() -> void:
    table_panel.modulate.a = 0.72
    var tween := create_tween()
    tween.tween_property(table_panel, "modulate:a", 1.0, 0.24)

func _refresh_ui() -> void:
    round_label.text = "ROUND %02d / %02d" % [round_index, MATCH_ROUNDS]
    player_stamina_label.text = str(player_stamina)
    rival_stamina_label.text = str(rival_stamina)
    score_label.text = "%03d" % score
    eye_button.disabled = eye_used or match_over or busy
    for child in hand_box.get_children():
        child.queue_free()
    card_buttons.clear()
    for i in range(player_hand.size()):
        var card: Dictionary = player_hand[i]
        var b := Button.new()
        b.custom_minimum_size = Vector2(190, 154)
        b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        b.text = "%s\n\n%d\n%s\n\n%s" % [card.name, card.power, _kind_short(card.kind), card.description]
        b.alignment = HORIZONTAL_ALIGNMENT_CENTER
        b.add_theme_font_size_override("font_size", 12)
        b.add_theme_color_override("font_color", PALE)
        b.add_theme_color_override("font_hover_color", Color("#fff4df"))
        var border := "#b08a55" if selected_index == i else "#56605c"
        var fill := "#3a3025" if selected_index == i else "#20292c"
        b.add_theme_stylebox_override("normal", _style(fill, border, 11, 2 if selected_index == i else 1))
        b.add_theme_stylebox_override("hover", _style("#3b3d34", "#c5a36d", 11, 2))
        b.add_theme_stylebox_override("pressed", _style("#493b2b", "#d7b87d", 11, 2))
        b.add_theme_stylebox_override("disabled", _style("#171d20", "#30393b", 11, 1))
        b.pressed.connect(_choose_card.bind(i))
        b.disabled = busy or match_over
        hand_box.add_child(b)
        card_buttons.append(b)

func _kind_short(kind: String) -> String:
    match kind:
        "mirror": return "MIRROR"
        "void": return "VOID"
        "oracle": return "ORACLE"
        "jester": return "JESTER"
        "debt": return "DEBT"
        "fate": return "FATE"
        _: return "STANDARD"

func _choose_card(index: int) -> void:
    if busy or match_over or index < 0 or index >= player_hand.size():
        return
    busy = true
    selected_index = index
    var player_card: Dictionary = player_hand[index]
    var rival_card: Dictionary = planned_rival_card.duplicate(true)
    var p_power := int(player_card.power)
    var r_power := int(rival_card.power)

    if player_card.kind == "mirror" and r_power > p_power:
        p_power += 2
    if rival_card.kind == "mirror" and p_power > r_power:
        r_power += 2
    if player_card.kind == "void":
        r_power = int(rival_card.power)
    if rival_card.kind == "void":
        p_power = int(player_card.power)
    if player_card.kind == "oracle" and rival_card.kind != "normal":
        p_power += 2
    if rival_card.kind == "oracle" and player_card.kind != "normal":
        r_power += 2
    if player_card.kind == "jester":
        p_power += rng.randi_range(-1, 2)
    if rival_card.kind == "jester":
        r_power += rng.randi_range(-1, 2)
    if player_card.kind == "fate":
        p_power = rng.randi_range(1, 6)
    if rival_card.kind == "fate":
        r_power = rng.randi_range(1, 6)
    if player_card.kind == "debt":
        p_power += 3
        player_stamina = max(0, player_stamina - 1)
    if rival_card.kind == "debt":
        r_power += 3
        rival_stamina = max(0, rival_stamina - 1)

    rival_card_label.text = "REVEALED  /  %s  ·  POWER %d" % [rival_card.name, r_power]
    player_card_label.text = "YOUR PLAY  /  %s  ·  POWER %d" % [player_card.name, p_power]
    var result := ""
    if p_power > r_power:
        player_wins += 1
        rival_stamina = max(0, rival_stamina - 1)
        score += ROUND_REWARD
        result = "You win this round. +%d score." % ROUND_REWARD
    elif r_power > p_power:
        rival_wins += 1
        player_stamina = max(0, player_stamina - 1)
        result = "The opponent wins this round."
    else:
        result = "Draw. Neither side gains an advantage."

    log_label.text = "%s  /  %s against %s" % [result, player_card.name, rival_card.name]
    status_label.text = "THE ROUND IS DECIDED"
    _refresh_ui()
    if player_stamina <= 0 or rival_stamina <= 0 or round_index >= MATCH_ROUNDS:
        _finish_match()
    else:
        var next_button := Button.new()
        next_button.text = "CONTINUE  →"
        next_button.custom_minimum_size = Vector2(176, 42)
        _style_button(next_button, false)
        next_button.pressed.connect(func():
            next_button.queue_free()
            busy = false
            _start_round()
        )
        action_row.add_child(next_button)

func _ai_choose_card() -> Dictionary:
    var best: Dictionary = rival_hand[0]
    var best_score := -999.0
    for card in rival_hand:
        var candidate_score := float(card.power) + rng.randf_range(-1.2, 1.2)
        if card.kind == "mirror":
            candidate_score += 0.8
        if card.kind == "oracle":
            candidate_score -= 0.2
        if candidate_score > best_score:
            best_score = candidate_score
            best = card
    return best

func _use_eye() -> void:
    if eye_used or match_over or busy:
        return
    eye_used = true
    status_label.text = "THE EYE REVEALS A TRACE"
    rival_card_label.text = "SIGNAL: %s  /  BASE POWER %d" % [planned_rival_card.name, planned_rival_card.power]
    log_label.text = "The vision is incomplete. It does not promise victory."
    _refresh_ui()

func _finish_match() -> void:
    match_over = true
    busy = false
    for child in hand_box.get_children():
        if child is Button:
            child.disabled = true
    if player_stamina > rival_stamina:
        status_label.text = "VICTORY  /  THE ROOM REMEMBERS"
        score += 10
    elif rival_stamina > player_stamina:
        status_label.text = "DEFEAT  /  THE TABLE FALLS SILENT"
    else:
        status_label.text = "DRAW  /  NO ONE CLAIMS THE TABLE"
    log_label.text = "FINAL SCORE  /  YOU %d  —  OPPONENT %d" % [player_wins, rival_wins]
    _refresh_ui()
    if player_stamina < rival_stamina:
        await get_tree().create_timer(3.0).timeout
        if match_over and player_stamina < rival_stamina:
            _new_match()
