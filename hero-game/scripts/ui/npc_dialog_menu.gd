extends CanvasLayer

const ItemData = preload("res://scripts/data/item_data.gd")
const VocationData = preload("res://scripts/data/vocation_data.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _npc_name: String = ""
var _npc_role: String = ""
var _role_title: String = ""
var _status_msg: String = ""

var _panel: PanelContainer = null
var _title_lbl: Label = null
var _coin_lbl: Label = null
var _content_box: VBoxContainer = null
var _status_lbl: Label = null


func _ready() -> void:
	layer = 27
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func open_for_npc(p_name: String, p_role: String, p_title: String) -> void:
	_npc_name = p_name
	_npc_role = p_role
	_role_title = p_title
	_status_msg = ""
	visible = true
	_set_hero_dialogue_lock(true)
	_rebuild()


func close_menu() -> void:
	visible = false
	_set_hero_dialogue_lock(false)
	SfxPlayer.play(self, "click", 0.03)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.04, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -132.0
	_panel.offset_top = -86.0
	_panel.offset_right = 132.0
	_panel.offset_bottom = 86.0
	UiTheme.apply_to_control(_panel)
	_panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	add_child(_panel)

	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	_panel.add_child(page)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	page.add_child(vbox)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vbox.add_child(top)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 6)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48, 1.0))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title_lbl)

	_coin_lbl = Label.new()
	_coin_lbl.add_theme_font_size_override("font_size", 6)
	_coin_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	top.add_child(_coin_lbl)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(22, 0)
	close_btn.pressed.connect(close_menu)
	top.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_content_box)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 5)
	_status_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72, 1.0))
	vbox.add_child(_status_lbl)


func _rebuild() -> void:
	for ch in _content_box.get_children():
		ch.queue_free()

	var world := get_parent()
	var prog: Node = world.get_node_or_null("ProgressionManager") if world != null else null
	var inv: Node = world.get_node_or_null("InventoryManager") if world != null else null
	var party: Node = world.get_node_or_null("PartyManager") if world != null else null
	var coins_str: String = String(inv.format_coins()) if (inv != null and inv.has_method("format_coins")) else "0G"

	_title_lbl.text = "%s  ·  %s" % [_npc_name.to_upper(), _role_title]
	_coin_lbl.text = coins_str
	_status_lbl.text = _status_msg

	_resize_for_role(_npc_role)
	match _npc_role:
		"firekeeper":
			_build_firekeeper(world, prog)
		"merchant":
			_build_merchant(world, prog, inv)
		"blacksmith":
			_build_blacksmith(prog, inv)
		"guildmaster":
			_build_guildmaster(party, inv)


func _resize_for_role(role: String) -> void:
	if _panel == null:
		return
	var hw: float = 132.0
	var hh: float = 86.0
	match role:
		"firekeeper":
			hw = 118.0
			hh = 84.0
		"blacksmith":
			hw = 166.0
			hh = 112.0
		"guildmaster":
			hw = 132.0
			hh = 88.0
		"merchant":
			hw = 152.0
			hh = 104.0
	_panel.offset_left = -hw
	_panel.offset_right = hw
	_panel.offset_top = -hh
	_panel.offset_bottom = hh


func _make_icon_row(icon_path: String, primary_txt: String, badge_txt: String, btn_txt: String, btn_disabled: bool, on_press: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	if icon_path != "":
		var tex := TextureLoader.load_tex(icon_path)
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.custom_minimum_size = Vector2(18, 18)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(tr)

	var lbl := Label.new()
	lbl.text = primary_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.93, 0.84, 1.0))
	row.add_child(lbl)

	if badge_txt != "":
		var b_lbl := Label.new()
		b_lbl.text = badge_txt
		b_lbl.add_theme_font_size_override("font_size", 5)
		b_lbl.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0, 0.95))
		row.add_child(b_lbl)

	var btn := Button.new()
	btn.text = btn_txt
	btn.disabled = btn_disabled
	btn.custom_minimum_size = Vector2(42 if btn_txt.length() <= 3 else 62, 0)
	btn.pressed.connect(on_press)
	row.add_child(btn)
	return row


func _build_firekeeper(world: Node, prog: Node) -> void:
	if prog == null:
		return
	var lvl: int = int(prog.level)
	var sp: int = int(prog.stat_points)
	var skp: int = int(prog.skill_points)

	var hdr := Label.new()
	hdr.text = "LV %d   |   STAT PTS: %d   |   SKILL PTS: %d" % [lvl, sp, skp]
	hdr.add_theme_font_size_override("font_size", 5)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	_content_box.add_child(hdr)

	var tree_btn := Button.new()
	tree_btn.text = "SKILL TREE (%d PTS)  [K]" % skp
	tree_btn.pressed.connect(func() -> void:
		close_menu()
		var tm: Node = world.get_node_or_null("TomeMenu") if world != null else null
		if tm != null and tm.has_method("open_tab"):
			tm.open_tab(1)
	)
	_content_box.add_child(tree_btn)

	var stats_def := [
		["str", "STR", "ATK"],
		["dex", "DEX", "SPD"],
		["int", "INT", "MP"],
		["vit", "VIT", "HP"],
		["end", "END", "STAM"],
	]
	for sd in stats_def:
		var k: String = sd[0]
		var val: int = int(prog.stats[k])
		var row := _make_icon_row(
			"",
			"%s  %d" % [String(sd[1]), val],
			String(sd[2]),
			"+1" if sp > 0 else "--",
			sp <= 0,
			func() -> void:
				if prog.spend_stat_point(k):
					SfxPlayer.play(self, "quest", 0.04)
					_status_msg = "%s -> %d" % [k.to_upper(), int(prog.stats[k])]
					_rebuild()
		)
		_content_box.add_child(row)


func _build_merchant(world: Node, _prog: Node, inv: Node) -> void:
	if inv == null:
		return
	var intro := Label.new()
	intro.text = "BASIC STARTER ARMS  —  CHOOSE YOUR CLASS"
	intro.add_theme_font_size_override("font_size", 4)
	intro.add_theme_color_override("font_color", Color(0.86, 0.88, 0.94, 0.92))
	_content_box.add_child(intro)

	# Maren sells ONLY the 3 basic starter weapons: Sword & Shield, Bow, and Staff.
	var stock := [
		["iron_longsword", 15, "KNIGHT · SWORD & SHIELD"],
		["yew_longbow", 15, "ROGUE · BOW"],
		["astral_staff", 15, "MAGE · STAFF"],
	]
	var cur_wid: String = inv.get_equipped_weapon_id(true) if inv.has_method("get_equipped_weapon_id") else ""
	for entry in stock:
		var iid: String = String(entry[0])
		var cost: int = int(entry[1])
		var role_tag: String = String(entry[2])
		var cfg: Dictionary = ItemData.get_item(iid)
		var nm: String = String(cfg.get("name", iid)).to_upper()
		var icon_p: String = String(cfg.get("icon", ""))
		var already: bool = (cur_wid == iid)
		var row := _make_icon_row(
			icon_p,
			nm,
			role_tag,
			"EQUIPPED" if already else "%dG" % cost,
			already,
			func() -> void:
				var cur_c: int = inv.get_total_coins()
				if cur_c < cost:
					_status_msg = "NEED %dG" % cost
					SfxPlayer.play(self, "block", 0.04, -4.0)
				else:
					inv.set_total_coins(cur_c - cost)
					_equip_and_drop_old(world, inv, "weapon", iid)
					if iid == "iron_longsword":
						inv.hero_equip["offhand"] = {"id": "iron_kite_shield", "qty": 1}
						inv.inventory_changed.emit()
					else:
						inv.enforce_two_handed_rule(true)
					var h: Node = world.get_node_or_null("Hero") if world != null else null
					if h != null and h.has_method("apply_equipment_from_inventory"):
						h.apply_equipment_from_inventory(inv)
					_status_msg = "EQUIPPED %s" % nm
					SfxPlayer.play(self, "coin", 0.06)
				_rebuild()
		)
		_content_box.add_child(row)


func _equip_and_drop_old(world: Node, inv: Node, slot_key: String, new_id: String) -> void:
	var old_slot: Dictionary = inv.hero_equip.get(slot_key, {})
	var old_id: String = String(old_slot.get("id", ""))
	inv.hero_equip[slot_key] = {"id": new_id, "qty": 1}
	inv.inventory_changed.emit()
	if old_id != "" and old_id != new_id and world != null:
		var hero := world.get_node_or_null("Hero") as Node2D
		var drop_script := load("res://scripts/world/world_drop.gd")
		if hero != null and drop_script != null:
			var d = drop_script.new()
			d.set("drop_kind", "item")
			d.set("item_id", old_id)
			d.set("qty", 1)
			d.global_position = hero.global_position + Vector2(0.0, 14.0)
			world.add_child(d)


func _build_blacksmith(prog: Node, inv: Node) -> void:
	if prog == null or inv == null:
		return
	var ore: int = int(prog.resources.get("iron_ore", 0))
	var emb: int = int(prog.resources.get("ember_shard", 0))

	var intro_lbl := Label.new()
	intro_lbl.text = "UNLOCK WEAPON BLUEPRINTS TO SPAWN IN DUNGEON RUNS"
	intro_lbl.add_theme_font_size_override("font_size", 4)
	intro_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94, 0.92))
	_content_box.add_child(intro_lbl)

	var mat_lbl := Label.new()
	mat_lbl.text = "ORE: %d   |   AETHER: %d" % [ore, emb]
	mat_lbl.add_theme_font_size_override("font_size", 5)
	mat_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45, 1.0))
	_content_box.add_child(mat_lbl)

	# Blueprints unlock weapons into the dungeon chest & enemy drop pool (no direct equip at start)
	var blueprint_catalog := [
		["claymore_greatsword", 1, 75, 2, 0],
		["shadow_daggers", 1, 70, 2, 0],
		["arcane_tome", 1, 75, 1, 1],
		["runed_longsword", 2, 160, 4, 2],
		["runed_greatsword", 2, 185, 4, 2],
		["runed_daggers", 2, 165, 4, 2],
		["runed_longbow", 2, 175, 4, 2],
		["runed_staff", 2, 180, 3, 3],
		["runed_tome", 2, 180, 3, 3],
		["mythic_longsword", 3, 340, 7, 5],
		["mythic_greatsword", 3, 380, 8, 5],
		["mythic_daggers", 3, 355, 7, 5],
		["mythic_longbow", 3, 360, 7, 5],
		["mythic_staff", 3, 370, 6, 6],
		["mythic_tome", 3, 370, 6, 6],
	]

	for entry in blueprint_catalog:
		var wid: String = String(entry[0])
		var wtier: int = int(entry[1])
		var c_cost: int = int(entry[2])
		var o_cost: int = int(entry[3])
		var a_cost: int = int(entry[4])
		var wcfg: Dictionary = ItemData.get_item(wid)
		var wname: String = String(wcfg.get("name", wid)).to_upper()
		var unlocked: bool = prog.is_blueprint_unlocked(wid) if prog.has_method("is_blueprint_unlocked") else false
		var cost_txt: String = "IN POOL" if unlocked else "%dG %dO%s" % [c_cost, o_cost, (" %dA" % a_cost if a_cost > 0 else "")]
		var row := _make_icon_row(
			String(wcfg.get("icon", "")),
			"[T%d] %s" % [wtier, wname],
			"UNLOCKED" if unlocked else "%d ATK" % int(wcfg.get("damage", 0)),
			cost_txt,
			unlocked,
			func() -> void:
				var cur_c: int = inv.get_total_coins()
				if cur_c < c_cost or int(prog.resources.get("iron_ore", 0)) < o_cost or int(prog.resources.get("ember_shard", 0)) < a_cost:
					_status_msg = "NEED %dG %dO%s" % [c_cost, o_cost, (" %dA" % a_cost if a_cost > 0 else "")]
					SfxPlayer.play(self, "block", 0.04, -4.0)
				else:
					inv.set_total_coins(cur_c - c_cost)
					prog.resources["iron_ore"] = int(prog.resources.get("iron_ore", 0)) - o_cost
					prog.resources["ember_shard"] = int(prog.resources.get("ember_shard", 0)) - a_cost
					if prog.has_method("unlock_blueprint"):
						prog.unlock_blueprint(wid)
					SfxPlayer.play(self, "quest", 0.04)
					_status_msg = "%s NOW SPAWNS IN RUNS!" % wname
				_rebuild()
		)
		_content_box.add_child(row)


func _build_guildmaster(party: Node, inv: Node) -> void:
	if party == null:
		return
	var cur_idx: int = int(party.hired_adventurer_idx) if "hired_adventurer_idx" in party else -1

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	_content_box.add_child(hdr_row)

	var st_lbl := Label.new()
	st_lbl.text = "DUO ALLY: %s" % (party.get_hired_label() if party.has_method("get_hired_label") else "SOLO")
	st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_lbl.add_theme_font_size_override("font_size", 5)
	st_lbl.add_theme_color_override("font_color", Color(0.62, 0.96, 0.84, 1.0))
	hdr_row.add_child(st_lbl)

	if cur_idx >= 0:
		var dis_btn := Button.new()
		dis_btn.text = "GO SOLO"
		dis_btn.pressed.connect(func() -> void:
			party.dismiss_adventurer()
			SfxPlayer.play(self, "click", 0.03)
			_status_msg = "PARTY: SOLO"
			_rebuild()
		)
		hdr_row.add_child(dis_btn)

	for i in range(VocationData.NPC_ROSTER.size()):
		var npc: Dictionary = VocationData.NPC_ROSTER[i]
		var voc_cfg: Dictionary = VocationData.get_vocation(String(npc["vocation"]))
		var nm: String = String(npc["name"]).to_upper()
		var role: String = String(npc.get("role", voc_cfg["label"]))
		var fee: int = int(npc.get("cost", 35))
		var is_active: bool = (i == cur_idx)
		var row := _make_icon_row(
			String(voc_cfg.get("texture", "")),
			nm,
			role,
			"ACTIVE" if is_active else "HIRE %dG" % fee,
			is_active,
			func() -> void:
				var cur_c: int = inv.get_total_coins() if (inv != null and inv.has_method("get_total_coins")) else 999
				if cur_c < fee:
					_status_msg = "NEED %dG" % fee
					SfxPlayer.play(self, "block", 0.04, -4.0)
				else:
					if inv != null and inv.has_method("set_total_coins"):
						inv.set_total_coins(cur_c - fee)
					party.hire_adventurer(i)
					SfxPlayer.play(self, "quest", 0.04)
					_status_msg = "HIRED %s" % nm
				_rebuild()
		)
		_content_box.add_child(row)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_menu()
		get_viewport().set_input_as_handled()


func _set_hero_dialogue_lock(locked: bool) -> void:
	var world := get_parent()
	if world == null:
		return
	var hero := world.get_node_or_null("Hero")
	if hero != null and "in_dialogue" in hero:
		hero.set("in_dialogue", locked)
