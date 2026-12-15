extends CanvasLayer

const ItemData = preload("res://scripts/data/item_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _inv: Node = null
var _hero: Node = null
var _party: Node = null

var _showing_hero: bool = true
var _active_chest_title: String = ""
var _active_chest_slots: Array[Dictionary] = []
var _has_chest_open: bool = false

# Drag / held cursor item
var _held_item: Dictionary = {}
var _held_source_ref: Dictionary = {} # {container, key_or_idx}

var _root_panel: PanelContainer = null
var _hero_tab_btn: Button = null
var _comp_tab_btn: Button = null
var _equip_grid: VBoxContainer = null
var _stats_label: Label = null
var _bag_grid: GridContainer = null
var _money_grid: HBoxContainer = null
var _ammo_grid: HBoxContainer = null
var _coins_label: Label = null
var _chest_box: VBoxContainer = null
var _chest_title_lbl: Label = null
var _chest_grid: GridContainer = null

var _tooltip_panel: PanelContainer = null
var _tooltip_label: Label = null
var _held_sprite: TextureRect = null
var _held_qty_lbl: Label = null


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	call_deferred("_bind_refs")


func _bind_refs() -> void:
	var world := get_parent()
	if world == null:
		return
	_inv = world.get_node_or_null("InventoryManager")
	_party = world.get_node_or_null("PartyManager")
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_hero = players[0]
	if _inv != null and _inv.has_signal("inventory_changed"):
		_inv.inventory_changed.connect(_on_inventory_changed)
		_sync_hero_and_companion_gear()


func _on_inventory_changed() -> void:
	_sync_hero_and_companion_gear()
	if visible:
		_refresh_all()


func _sync_hero_and_companion_gear() -> void:
	if _inv == null:
		return
	if _hero != null and is_instance_valid(_hero) and _hero.has_method("apply_equipment_from_inventory"):
		_hero.apply_equipment_from_inventory(_inv)
	if _party != null and "active_companions" in _party and not _party.active_companions.is_empty():
		var main_comp: Node = _party.active_companions[0]
		if main_comp != null and is_instance_valid(main_comp) and main_comp.has_method("apply_custom_equipment"):
			main_comp.apply_custom_equipment(_inv)


func open_inventory() -> void:
	_has_chest_open = false
	_active_chest_title = ""
	_active_chest_slots = []
	_open_common()


func open_with_chest(title: String, slots_arr: Array[Dictionary]) -> void:
	_has_chest_open = true
	_active_chest_title = title
	_active_chest_slots = slots_arr
	_open_common()


func _open_common() -> void:
	if _inv == null:
		_bind_refs()
	visible = true
	get_tree().paused = true
	_refresh_all()
	SfxPlayer.play(self, "click", 0.03)


func close_menu() -> void:
	# Return any held item safely to backpack before closing
	if not _held_item.is_empty() and _inv != null:
		_inv.add_item(_held_item["id"], int(_held_item["qty"]))
		_held_item = {}
		_held_source_ref = {}
		_update_held_visual()
	visible = false
	_tooltip_panel.visible = false
	get_tree().paused = false
	SfxPlayer.play(self, "click", 0.03)


func _input(event: InputEvent) -> void:
	var is_inv: bool = event.is_action_pressed("open_inventory")
	var is_esc: bool = event.is_action_pressed("ui_cancel")
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_I or ke.physical_keycode == KEY_I:
				is_inv = true
			elif ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE:
				is_esc = true
	if is_inv:
		if visible:
			close_menu()
		elif not get_tree().paused:
			open_inventory()
		get_viewport().set_input_as_handled()
	elif visible and is_esc:
		close_menu()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	var mp := get_viewport().get_mouse_position()
	if _held_sprite != null and _held_sprite.visible:
		_held_sprite.position = mp + Vector2(6, 6)
	if _tooltip_panel != null and _tooltip_panel.visible:
		var tx := clampf(mp.x + 12.0, 4.0, 636.0 - _tooltip_panel.size.x)
		var ty := clampf(mp.y + 12.0, 4.0, 356.0 - _tooltip_panel.size.y)
		_tooltip_panel.position = Vector2(tx, ty)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.05, 0.68)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	_root_panel = PanelContainer.new()
	_root_panel.set_anchors_preset(Control.PRESET_CENTER)
	_root_panel.offset_left = -296.0
	_root_panel.offset_top = -156.0
	_root_panel.offset_right = 296.0
	_root_panel.offset_bottom = 156.0
	UiTheme.apply_to_control(_root_panel)
	add_child(_root_panel)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 4)
	_root_panel.add_child(main_vbox)

	# Top Header Bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	main_vbox.add_child(top)

	var title := Label.new()
	title.text = "INVENTORY & EQUIPMENT  (LMB: DRAG / SWAP   RMB: QUICK EQUIP   Q: SWAP WEAPON)"
	title.add_theme_font_size_override("font_size", 6)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var sort_bag_btn := Button.new()
	sort_bag_btn.text = "SORT BAG"
	sort_bag_btn.pressed.connect(func() -> void:
		if _inv != null:
			_inv.sort_container(_inv.backpack)
			SfxPlayer.play(self, "click", 0.05)
	)
	top.add_child(sort_bag_btn)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [I]"
	close_btn.pressed.connect(close_menu)
	top.add_child(close_btn)

	# 3-Column Body
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 8)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(cols)

	# === LEFT COLUMN: Equipment (Hero / Aegis toggle) ===
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(150, 0)
	left_col.add_theme_constant_override("separation", 4)
	cols.add_child(left_col)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 3)
	left_col.add_child(tab_row)
	_hero_tab_btn = Button.new()
	_hero_tab_btn.text = "HERO"
	_hero_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_tab_btn.pressed.connect(func() -> void:
		_showing_hero = true
		_refresh_all()
		SfxPlayer.play(self, "click", 0.02)
	)
	tab_row.add_child(_hero_tab_btn)

	_comp_tab_btn = Button.new()
	_comp_tab_btn.text = "AEGIS"
	_comp_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comp_tab_btn.pressed.connect(func() -> void:
		_showing_hero = false
		_refresh_all()
		SfxPlayer.play(self, "click", 0.02)
	)
	tab_row.add_child(_comp_tab_btn)

	_equip_grid = VBoxContainer.new()
	_equip_grid.add_theme_constant_override("separation", 3)
	left_col.add_child(_equip_grid)

	_stats_label = Label.new()
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.add_theme_font_size_override("font_size", 5)
	_stats_label.add_theme_color_override("font_color", Color(0.82, 0.92, 0.96, 1.0))
	left_col.add_child(_stats_label)

	# === CENTER COLUMN: 8x4 Backpack + Money & Ammo ===
	var mid_col := VBoxContainer.new()
	mid_col.add_theme_constant_override("separation", 5)
	cols.add_child(mid_col)

	var bag_lbl := Label.new()
	bag_lbl.text = "BACKPACK (32 SLOTS)"
	bag_lbl.add_theme_font_size_override("font_size", 5)
	bag_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.65, 1.0))
	mid_col.add_child(bag_lbl)

	_bag_grid = GridContainer.new()
	_bag_grid.columns = 8
	_bag_grid.add_theme_constant_override("h_separation", 3)
	_bag_grid.add_theme_constant_override("v_separation", 3)
	mid_col.add_child(_bag_grid)

	# Money & Ammo row (Terraria style)
	var ma_row := HBoxContainer.new()
	ma_row.add_theme_constant_override("separation", 10)
	mid_col.add_child(ma_row)

	var money_col := VBoxContainer.new()
	money_col.add_theme_constant_override("separation", 2)
	ma_row.add_child(money_col)
	_coins_label = Label.new()
	_coins_label.text = "MONEY"
	_coins_label.add_theme_font_size_override("font_size", 5)
	_coins_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0))
	money_col.add_child(_coins_label)
	_money_grid = HBoxContainer.new()
	_money_grid.add_theme_constant_override("separation", 3)
	money_col.add_child(_money_grid)

	var ammo_col := VBoxContainer.new()
	ammo_col.add_theme_constant_override("separation", 2)
	ma_row.add_child(ammo_col)
	var ammo_lbl := Label.new()
	ammo_lbl.text = "AMMO"
	ammo_lbl.add_theme_font_size_override("font_size", 5)
	ammo_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0, 1.0))
	ammo_col.add_child(ammo_lbl)
	_ammo_grid = HBoxContainer.new()
	_ammo_grid.add_theme_constant_override("separation", 3)
	ammo_col.add_child(_ammo_grid)

	# === RIGHT COLUMN: Storage / Dungeon Chest ===
	_chest_box = VBoxContainer.new()
	_chest_box.custom_minimum_size = Vector2(156, 0)
	_chest_box.add_theme_constant_override("separation", 4)
	cols.add_child(_chest_box)

	_chest_title_lbl = Label.new()
	_chest_title_lbl.text = "CHEST"
	_chest_title_lbl.add_theme_font_size_override("font_size", 5)
	_chest_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
	_chest_box.add_child(_chest_title_lbl)

	_chest_grid = GridContainer.new()
	_chest_grid.columns = 5
	_chest_grid.add_theme_constant_override("h_separation", 3)
	_chest_grid.add_theme_constant_override("v_separation", 3)
	_chest_box.add_child(_chest_grid)

	# Terraria Chest Action Buttons
	var btn_row1 := HBoxContainer.new()
	btn_row1.add_theme_constant_override("separation", 3)
	_chest_box.add_child(btn_row1)

	var loot_all_btn := Button.new()
	loot_all_btn.text = "LOOT ALL"
	loot_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loot_all_btn.pressed.connect(func() -> void:
		if _inv != null and _has_chest_open:
			_inv.loot_all_from(_active_chest_slots)
			SfxPlayer.play(self, "coin", 0.06)
	)
	btn_row1.add_child(loot_all_btn)

	var dep_all_btn := Button.new()
	dep_all_btn.text = "DEPOSIT ALL"
	dep_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dep_all_btn.pressed.connect(func() -> void:
		if _inv != null and _has_chest_open:
			_inv.deposit_all_to(_active_chest_slots)
			SfxPlayer.play(self, "click", 0.04)
	)
	btn_row1.add_child(dep_all_btn)

	var btn_row2 := HBoxContainer.new()
	btn_row2.add_theme_constant_override("separation", 3)
	_chest_box.add_child(btn_row2)

	var qstack_btn := Button.new()
	qstack_btn.text = "QUICK STACK"
	qstack_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qstack_btn.pressed.connect(func() -> void:
		if _inv != null and _has_chest_open:
			_inv.quick_stack_to(_active_chest_slots)
			SfxPlayer.play(self, "click", 0.05)
	)
	btn_row2.add_child(qstack_btn)

	var sort_ch_btn := Button.new()
	sort_ch_btn.text = "SORT CHEST"
	sort_ch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sort_ch_btn.pressed.connect(func() -> void:
		if _inv != null and _has_chest_open:
			_inv.sort_container(_active_chest_slots)
			SfxPlayer.play(self, "click", 0.05)
	)
	btn_row2.add_child(sort_ch_btn)

	# Floating Tooltip Panel
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.visible = false
	_tooltip_panel.z_index = 60
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_tooltip_panel)
	_tooltip_label = Label.new()
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label.add_theme_font_size_override("font_size", 5)
	_tooltip_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86, 1.0))
	_tooltip_panel.add_child(_tooltip_label)
	add_child(_tooltip_panel)

	# Floating Held-Item Ghost Icon (for drag-and-drop)
	_held_sprite = TextureRect.new()
	_held_sprite.visible = false
	_held_sprite.custom_minimum_size = Vector2(20, 20)
	_held_sprite.size = Vector2(20, 20)
	_held_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_held_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_held_sprite.z_index = 70
	_held_qty_lbl = Label.new()
	_held_qty_lbl.position = Vector2(10, 10)
	_held_qty_lbl.add_theme_font_size_override("font_size", 5)
	_held_qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_held_sprite.add_child(_held_qty_lbl)
	add_child(_held_sprite)


func _refresh_all() -> void:
	if _inv == null:
		return

	_hero_tab_btn.add_theme_stylebox_override("normal", UiTheme.get_active_tab_style() if _showing_hero else UiTheme.get_rpg_theme().get_stylebox("normal", "Button"))
	_comp_tab_btn.add_theme_stylebox_override("normal", UiTheme.get_active_tab_style() if not _showing_hero else UiTheme.get_rpg_theme().get_stylebox("normal", "Button"))

	# Equipment slots
	for ch in _equip_grid.get_children():
		ch.queue_free()
	var eq_dict: Dictionary = _inv.hero_equip if _showing_hero else _inv.main_comp_equip
	var slot_labels := [
		["weapon", "WEAPON"],
		["offhand", "OFFHAND"],
		["head", "HEAD"],
		["chest", "CHEST"],
		["legs", "LEGS"],
	]
	for pair in slot_labels:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		_equip_grid.add_child(row)
		var btn := _make_slot_button(eq_dict.get(pair[0], {}), "equip", pair[0])
		row.add_child(btn)
		var nm_lbl := Label.new()
		var item_d: Dictionary = eq_dict.get(pair[0], {})
		nm_lbl.text = "%s: %s" % [pair[1], ItemData.get_item(item_d["id"]).get("name", "EMPTY") if not item_d.is_empty() else "-"]
		nm_lbl.add_theme_font_size_override("font_size", 5)
		nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm_lbl)

	# Armor / Set / Skill stats summary
	var tot: Dictionary = _inv.get_armor_totals(_showing_hero)
	var set_str := "NONE"
	if String(tot["active_set"]) != "":
		set_str = ItemData.get_set_bonus(tot["active_set"]).get("name", tot["active_set"])
	var arm_sk_name := String(ItemData.get_active_skill(tot["armor_skill"]).get("name", "-"))
	_stats_label.text = "ARMOR: %d | RES P:%d%% F:%d%% A:%d%%\nSET: %s\nARMOR SKILL [3]: %s" % [
		int(tot["armor"]), int(tot["res_phys"]), int(tot["res_fire"]), int(tot["res_arcane"]), set_str, arm_sk_name
	]

	# Backpack 32 slots
	for ch in _bag_grid.get_children():
		ch.queue_free()
	for i in range(_inv.backpack.size()):
		_bag_grid.add_child(_make_slot_button(_inv.backpack[i], "bag", i))

	# Money 4 slots
	_coins_label.text = "MONEY (%s)" % _inv.format_coins()
	for ch in _money_grid.get_children():
		ch.queue_free()
	for i in range(_inv.money_slots.size()):
		_money_grid.add_child(_make_slot_button(_inv.money_slots[i], "money", i))

	# Ammo 4 slots
	for ch in _ammo_grid.get_children():
		ch.queue_free()
	for i in range(_inv.ammo_slots.size()):
		_ammo_grid.add_child(_make_slot_button(_inv.ammo_slots[i], "ammo", i))

	# Chest Grid
	_chest_box.visible = _has_chest_open
	if _has_chest_open:
		_chest_title_lbl.text = _active_chest_title
		for ch in _chest_grid.get_children():
			ch.queue_free()
		for i in range(_active_chest_slots.size()):
			_chest_grid.add_child(_make_slot_button(_active_chest_slots[i], "chest", i))


func _make_slot_button(slot_data: Dictionary, container_kind: String, slot_key) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(24, 24)
	btn.add_theme_stylebox_override("normal", UiTheme.get_slot_box_style())
	if not slot_data.is_empty():
		var cfg: Dictionary = ItemData.get_item(slot_data["id"])
		var tex := TextureLoader.load_tex(String(cfg.get("icon", "")))
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.offset_left = 3.0
			tr.offset_top = 3.0
			tr.offset_right = -3.0
			tr.offset_bottom = -3.0
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(tr)
		if int(slot_data.get("qty", 1)) > 1:
			var ql := Label.new()
			ql.text = str(int(slot_data["qty"]))
			ql.position = Vector2(2, 13)
			ql.add_theme_font_size_override("font_size", 5)
			ql.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72, 1.0))
			ql.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(ql)

	btn.mouse_entered.connect(func() -> void:
		if not slot_data.is_empty():
			_tooltip_label.text = ItemData.format_tooltip(slot_data["id"], int(slot_data.get("qty", 1)))
			_tooltip_panel.visible = true
			_tooltip_panel.reset_size()
	)
	btn.mouse_exited.connect(func() -> void:
		_tooltip_panel.visible = false
	)
	btn.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				_handle_slot_left_click(container_kind, slot_key)
			elif ev.button_index == MOUSE_BUTTON_RIGHT:
				_handle_slot_right_click(container_kind, slot_key)
	)
	return btn


func _get_slot(container_kind: String, slot_key) -> Dictionary:
	match container_kind:
		"bag":
			return _inv.backpack[int(slot_key)]
		"money":
			return _inv.money_slots[int(slot_key)]
		"ammo":
			return _inv.ammo_slots[int(slot_key)]
		"chest":
			return _active_chest_slots[int(slot_key)]
		"equip":
			var eq: Dictionary = _inv.hero_equip if _showing_hero else _inv.main_comp_equip
			return eq.get(String(slot_key), {})
	return {}


func _set_slot(container_kind: String, slot_key, val: Dictionary) -> void:
	match container_kind:
		"bag":
			_inv.backpack[int(slot_key)] = val
		"money":
			_inv.money_slots[int(slot_key)] = val
		"ammo":
			_inv.ammo_slots[int(slot_key)] = val
		"chest":
			_active_chest_slots[int(slot_key)] = val
		"equip":
			var eq: Dictionary = _inv.hero_equip if _showing_hero else _inv.main_comp_equip
			eq[String(slot_key)] = val


func _can_place_in(container_kind: String, slot_key, item: Dictionary) -> bool:
	if item.is_empty():
		return true
	var cfg: Dictionary = ItemData.get_item(item["id"])
	if container_kind == "equip":
		return String(cfg.get("slot", "")) == String(slot_key)
	if container_kind == "money":
		return String(cfg.get("type", "")) == "money"
	if container_kind == "ammo":
		return String(cfg.get("type", "")) == "ammo"
	return true


func _handle_slot_left_click(container_kind: String, slot_key) -> void:
	var cur := _get_slot(container_kind, slot_key)
	if _held_item.is_empty():
		if cur.is_empty():
			return
		_held_item = cur.duplicate()
		_set_slot(container_kind, slot_key, {})
		SfxPlayer.play(self, "hover", 0.06)
	else:
		if not _can_place_in(container_kind, slot_key, _held_item):
			SfxPlayer.play(self, "block", 0.04, -4.0)
			return
		# Stack if same stackable item
		if not cur.is_empty() and cur["id"] == _held_item["id"] and ItemData.is_stackable(cur["id"]):
			var max_s := int(ItemData.get_item(cur["id"]).get("max_stack", 99))
			var total := int(cur["qty"]) + int(_held_item["qty"])
			if total <= max_s:
				cur["qty"] = total
				_set_slot(container_kind, slot_key, cur)
				_held_item = {}
			else:
				cur["qty"] = max_s
				_set_slot(container_kind, slot_key, cur)
				_held_item["qty"] = total - max_s
		else:
			var prev := cur.duplicate()
			_set_slot(container_kind, slot_key, _held_item.duplicate())
			_held_item = prev
		SfxPlayer.play(self, "click", 0.04)
	_update_held_visual()
	_inv.inventory_changed.emit()


func _handle_slot_right_click(container_kind: String, slot_key) -> void:
	var cur := _get_slot(container_kind, slot_key)
	if cur.is_empty():
		return
	if container_kind == "bag":
		if _inv.equip_from_backpack(int(slot_key), _showing_hero):
			SfxPlayer.play(self, "click", 0.04)
		elif _has_chest_open:
			if _inv._insert_into_array(_active_chest_slots, cur["id"], int(cur["qty"])):
				_inv.backpack[int(slot_key)] = {}
				_inv.inventory_changed.emit()
				SfxPlayer.play(self, "click", 0.04)
	elif container_kind == "chest":
		if _inv.add_item(cur["id"], int(cur["qty"])):
			_active_chest_slots[int(slot_key)] = {}
			_inv.inventory_changed.emit()
			SfxPlayer.play(self, "coin", 0.06)
	elif container_kind == "equip":
		if _inv.add_item(cur["id"], int(cur["qty"])):
			_set_slot("equip", slot_key, {})
			_inv.inventory_changed.emit()
			SfxPlayer.play(self, "click", 0.04)


func _update_held_visual() -> void:
	if _held_item.is_empty():
		_held_sprite.visible = false
		return
	var cfg: Dictionary = ItemData.get_item(_held_item["id"])
	_held_sprite.texture = TextureLoader.load_tex(String(cfg.get("icon", "")))
	_held_qty_lbl.text = str(int(_held_item["qty"])) if int(_held_item.get("qty", 1)) > 1 else ""
	_held_sprite.visible = true
