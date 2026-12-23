extends Control

const STARTING_STAMINA := 5
const STARTING_DECK_SIZE := 12
const CARDS_PER_HAND := 3
const MATCH_ROUNDS := 3
const ROUND_STAKE := 5

const CARD_POOL := [
    {"name":"ASH", "power":1, "kind":"normal", "description":"Тиха карта"},
    {"name":"BELL", "power":2, "kind":"normal", "description":"Слабкий сигнал"},
    {"name":"VEIL", "power":3, "kind":"normal", "description":"Прихована сила"},
    {"name":"CANDLE", "power":4, "kind":"normal", "description":"Світло в темряві"},
    {"name":"KEY", "power":5, "kind":"normal", "description":"Відмикає шанс"},
    {"name":"CROWN", "power":6, "kind":"normal", "description":"Важка перевага"},
    {"name":"MIRROR", "power":2, "kind":"mirror", "description":"Отримує +2, якщо суперник сильніший"},
    {"name":"VOID", "power":3, "kind":"void", "description":"Нейтралізує бонус суперника"},
    {"name":"ORACLE", "power":1, "kind":"oracle", "description":"Отримує +2 сили проти особливої карти"},
    {"name":"JESTER", "power":4, "kind":"jester", "description":"Випадковий бонус або штраф"},
    {"name":"DEBT", "power":5, "kind":"debt", "description":"Отримує +3 сили, але коштує 1 витривалість"},
    {"name":"FATE", "power":3, "kind":"fate", "description":"Мінлива сила"}
]

var rng := RandomNumberGenerator.new()
var player_hand: Array[Dictionary] = []
var rival_hand: Array[Dictionary] = []
var player_stamina := STARTING_STAMINA
var rival_stamina := STARTING_STAMINA
var tokens := 20
var round_index := 0
var player_wins := 0
var rival_wins := 0
var eye_used := false
var match_over := false
var busy := false
var status_label: Label
var round_label: Label
var stamina_label: Label
var token_label: Label
var rival_card_label: Label
var player_card_label: Label
var hand_box: HBoxContainer
var log_label: Label
var eye_button: Button
var restart_button: Button
var selected_index := -1
var planned_rival_card: Dictionary = {}
var action_row: HBoxContainer

func _ready() -> void:
    rng.randomize()
    _build_interface()
    _new_match()

func _build_interface() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg := ColorRect.new()
    bg.color = Color("#100d0d")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var glow := ColorRect.new()
    glow.color = Color("#241715")
    glow.anchor_left = 0.06
    glow.anchor_top = 0.08
    glow.anchor_right = 0.94
    glow.anchor_bottom = 0.94
    add_child(glow)

    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.offset_left = 28
    root.offset_top = 20
    root.offset_right = -28
    root.offset_bottom = -20
    root.add_theme_constant_override("separation", 12)
    root.add_theme_constant_override("margin_left", 28)
    root.add_theme_constant_override("margin_right", 28)
    root.add_theme_constant_override("margin_top", 20)
    root.add_theme_constant_override("margin_bottom", 20)
    add_child(root)

    var header := HBoxContainer.new()
    root.add_child(header)
    var title := _label("LAST CHANCE", 28, Color("#e7c9a0"))
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    round_label = _label("РАУНД 1 / 3", 18, Color("#c18b68"))
    header.add_child(round_label)

    var info := HBoxContainer.new()
    root.add_child(info)
    stamina_label = _label("", 17, Color("#e5d9c8"))
    stamina_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    info.add_child(stamina_label)
    token_label = _label("", 17, Color("#d8b66d"))
    info.add_child(token_label)

    var table := PanelContainer.new()
    table.size_flags_vertical = Control.SIZE_EXPAND_FILL
    table.add_theme_stylebox_override("panel", _panel_style("#201817", "#6d4637", 18))
    root.add_child(table)
    var table_col := VBoxContainer.new()
    table_col.add_theme_constant_override("separation", 10)
    table.add_child(table_col)

    var rival_name := _label("НЕВІДОМИЙ СУПЕРНИК", 16, Color("#bd8c75"))
    rival_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    table_col.add_child(rival_name)
    rival_card_label = _label("▰   Його карта ще прихована   ▰", 23, Color("#c7b4a1"))
    rival_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rival_card_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
    table_col.add_child(rival_card_label)

    var divider := HSeparator.new()
    table_col.add_child(divider)
    player_card_label = _label("ОБЕРИ КАРТУ", 20, Color("#e4c9a7"))
    player_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    table_col.add_child(player_card_label)
    hand_box = HBoxContainer.new()
    hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
    hand_box.add_theme_constant_override("separation", 14)
    table_col.add_child(hand_box)

    status_label = _label("Твій хід.", 16, Color("#d8c8b7"))
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    root.add_child(status_label)
    log_label = _label("У цьому казино кожен вибір має наслідки.", 13, Color("#947f70"))
    log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    root.add_child(log_label)

    action_row = HBoxContainer.new()
    action_row.alignment = BoxContainer.ALIGNMENT_CENTER
    action_row.add_theme_constant_override("separation", 12)
    root.add_child(action_row)
    eye_button = Button.new()
    eye_button.text = "ОКО ПРАВДИ"
    eye_button.custom_minimum_size = Vector2(180, 48)
    eye_button.pressed.connect(_use_eye)
    action_row.add_child(eye_button)
    restart_button = Button.new()
    restart_button.text = "НОВИЙ МАТЧ"
    restart_button.custom_minimum_size = Vector2(180, 48)
    restart_button.pressed.connect(_new_match)
    action_row.add_child(restart_button)

    _style_button(eye_button)
    _style_button(restart_button)

func _label(text_value: String, size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = text_value
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    return label

func _panel_style(fill: String, border: String, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(fill)
    style.border_color = Color(border)
    style.set_border_width_all(2)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 14
    style.content_margin_bottom = 14
    return style

func _style_button(button: Button) -> void:
    button.add_theme_font_size_override("font_size", 15)
    button.add_theme_color_override("font_color", Color("#f0dfc8"))
    button.add_theme_stylebox_override("normal", _panel_style("#493026", "#a06a4e", 10))
    button.add_theme_stylebox_override("hover", _panel_style("#68432f", "#d19a68", 10))
    button.add_theme_stylebox_override("pressed", _panel_style("#30201c", "#d19a68", 10))
    button.add_theme_stylebox_override("disabled", _panel_style("#28201d", "#55443c", 10))

func _new_match() -> void:
    for child in action_row.get_children():
        if child != eye_button and child != restart_button:
            child.queue_free()
    player_stamina = STARTING_STAMINA
    rival_stamina = STARTING_STAMINA
    tokens = 20
    round_index = 0
    player_wins = 0
    rival_wins = 0
    eye_used = false
    match_over = false
    busy = false
    log_label.text = "Матч розпочато. Ставка раунду: %d жетонів." % ROUND_STAKE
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
    status_label.text = "Обери одну з трьох карт. Суперник уже думає."
    rival_card_label.text = "▰   Карта суперника прихована   ▰"
    player_card_label.text = "ОБЕРИ КАРТУ"

func _refresh_ui() -> void:
    round_label.text = "РАУНД %d / %d" % [round_index, MATCH_ROUNDS]
    stamina_label.text = "ТВОЯ ВИТРИВАЛІСТЬ  %d     СУПЕРНИК  %d" % [player_stamina, rival_stamina]
    token_label.text = "ЖЕТОНИ  %d" % tokens
    eye_button.disabled = eye_used or match_over
    for child in hand_box.get_children():
        child.queue_free()
    for i in range(player_hand.size()):
        var card: Dictionary = player_hand[i]
        var b := Button.new()
        b.custom_minimum_size = Vector2(155, 112)
        b.text = "%s\n\nСИЛА  %d\n%s" % [card.name, card.power, _kind_short(card.kind)]
        b.add_theme_font_size_override("font_size", 16)
        b.add_theme_color_override("font_color", Color("#f2dfc4"))
        b.add_theme_stylebox_override("normal", _panel_style("#342522", "#98674d", 12))
        b.add_theme_stylebox_override("hover", _panel_style("#51372d", "#d0a078", 12))
        b.pressed.connect(_choose_card.bind(i))
        b.disabled = busy or match_over
        hand_box.add_child(b)

func _kind_short(kind: String) -> String:
    match kind:
        "mirror": return "ДЗЕРКАЛО"
        "void": return "ПУСТОТА"
        "oracle": return "ПРОРОЦТВО"
        "jester": return "БЛАЗЕНЬ"
        "debt": return "БОРГ"
        "fate": return "ДОЛЯ"
        _: return "ЗВИЧАЙНА"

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

    rival_card_label.text = "СУПЕРНИК: %s  ·  СИЛА %d" % [rival_card.name, r_power]
    player_card_label.text = "ТВОЯ КАРТА: %s  ·  СИЛА %d" % [player_card.name, p_power]
    var result := ""
    if p_power > r_power:
        player_wins += 1
        rival_stamina = max(0, rival_stamina - 1)
        tokens += ROUND_STAKE
        result = "Ти виграв раунд. +%d жетонів." % ROUND_STAKE
    elif r_power > p_power:
        rival_wins += 1
        player_stamina = max(0, player_stamina - 1)
        tokens = max(0, tokens - ROUND_STAKE)
        result = "Суперник виграв раунд. Втрачено %d жетонів." % ROUND_STAKE
    else:
        result = "Нічия. Ніхто не отримує переваги."
    log_label.text = "%s  |  %s проти %s" % [result, player_card.name, rival_card.name]
    status_label.text = "Раунд завершено."
    _refresh_ui()
    if player_stamina <= 0 or rival_stamina <= 0 or round_index >= MATCH_ROUNDS:
        _finish_match()
    else:
        var next_button := Button.new()
        next_button.text = "НАСТУПНИЙ РАУНД"
        next_button.custom_minimum_size = Vector2(220, 48)
        _style_button(next_button)
        next_button.pressed.connect(func():
            next_button.queue_free()
            busy = false
            _start_round()
        )
        action_row.add_child(next_button)

func _ai_choose_card() -> Dictionary:
    var best: Dictionary = rival_hand[0]
    var best_score := -999
    for card in rival_hand:
        var score := int(card.power) + rng.randf_range(-1.2, 1.2)
        if card.kind == "mirror":
            score += 0.8
        if card.kind == "oracle":
            score -= 0.2
        if score > best_score:
            best_score = score
            best = card
    return best

func _use_eye() -> void:
    if eye_used or match_over or busy:
        return
    eye_used = true
    var predicted: Dictionary = planned_rival_card
    status_label.text = "ОКО ПРАВДИ: помічено карту %s із базовою силою %d." % [predicted.name, predicted.power]
    log_label.text = "Підказка не гарантує перемогу."
    _refresh_ui()

func _finish_match() -> void:
    match_over = true
    busy = false
    for child in hand_box.get_children():
        if child is Button:
            child.disabled = true
    if player_stamina > rival_stamina:
        status_label.text = "ТИ ПЕРЕМІГ. Казино запам'ятало твій вибір."
        tokens += 10
    elif rival_stamina > player_stamina:
        status_label.text = "ТИ ПРОГРАВ. Новий матч почнеться за 3 секунди."
        tokens = max(0, tokens - ROUND_STAKE)
    else:
        status_label.text = "НІЧИЯ. Казино не віддає перевагу нікому."
    log_label.text = "Результат: %d перемог проти %d." % [player_wins, rival_wins]
    _refresh_ui()
    if player_stamina < rival_stamina:
        await get_tree().create_timer(3.0).timeout
        if match_over and player_stamina < rival_stamina:
            _new_match()
