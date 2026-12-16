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
	get_tree().paused = true
	_rebuild()


func close_menu() -> void:
	visible = false
	get_tree().paused = false
	SfxPlayer.play(self, "click", 0.03)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.04, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -200.0
	panel.offset_top = -124.0
	panel.offset_right = 200.0
	panel.offset_bottom = 124.0
	UiTheme.apply_to_control(panel)
	panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	add_child(panel)

	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	panel.add_child(page)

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
	_content_box.add_theme_constant_override("separation", 4)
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
	var coins_str: String = String(inv.format_coins()) if (inv != null and inv.has_method("format_coins")) else "0C"

	_title_lbl.text = "%s  ·  %s" % [_npc_name.to_upper(), _role_title]
	_coin_lbl.text = coins_str
	_status_lbl.text = _status_msg

	match _npc_role:
		"firekeeper":
			_build_firekeeper(world, prog)
		"merchant":
			_build_merchant(world, prog, inv)
		"blacksmith":
			_build_blacksmith(prog, inv)
		"guildmaster":
			_build_guildmaster(party, inv)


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
	btn.custom_minimum_size = Vector2(74, 0)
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


func _build_merchant(world: Node, prog: Node, inv: Node) -> void:
	if inv == null:
		return
	var stock := [
		["iron_longsword", 1, 55],
		["claymore_greatsword", 1, 95],
		["twin_fang_blades", 1, 80],
		["shadow_daggers", 1, 75],
		["astral_staff", 1, 90],
		["yew_longbow", 1, 80],
		["runed_longsword", 1, 165],
		["runed_greatsword", 1, 195],
		["runed_dual_swords", 1, 180],
		["runed_daggers", 1, 175],
		["runed_staff", 1, 190],
		["runed_longbow", 1, 180],
		["shadowstep_hood", 1, 55],
		["emberweave_crown", 1, 60],
	]
	for entry in stock:
		var iid: String = entry[0]
		var qty: int = entry[1]
		var cost: int = entry[2]
		var cfg: Dictionary = ItemData.get_item(iid)
		var tier: int = int(cfg.get("tier", 1))
		var nm: String = String(cfg.get("name", iid)).to_upper()
		if String(cfg.get("type", "")) == "weapon":
			nm = "[T%d] %s" % [tier, nm]
		var icon_p: String = String(cfg.get("icon", ""))
		var badge: String = ""
		if int(cfg.get("damage", 0)) > 0:
			badge = "%d ATK" % int(cfg.get("damage", 0))
		elif int(cfg.get("armor", 0)) > 0:
			badge = "%d DEF" % int(cfg.get("armor", 0))
		elif qty > 1:
			badge = "x%d" % qty

		var row := _make_icon_row(
			icon_p,
			nm,
			badge,
			"%dC" % cost,
			false,
			func() -> void:
				var cur_c: int = inv.get_total_coins()
				if cur_c < cost:
					_status_msg = "NEED %dC" % cost
					SfxPlayer.play(self, "block", 0.04, -4.0)
				else:
					inv.set_total_coins(cur_c - cost)
					var slot_key: String = String(cfg.get("slot", ""))
					if slot_key in ["weapon", "offhand", "head", "chest", "legs"]:
						_equip_and_drop_old(world, inv, slot_key, iid)
						_status_msg = "EQUIPPED %s" % nm
					else:
						inv.add_item(iid, qty)
						_status_msg = "+%d %s" % [qty, nm]
					SfxPlayer.play(self, "coin", 0.06)
				_rebuild()
		)
		_content_box.add_child(row)

	if prog != null:
		for res_entry in [["iron_ore", "IRON ORE", 25], ["ember_shard", "AETHER SHARD", 45]]:
			var rid: String = res_entry[0]
			var rnm: String = res_entry[1]
			var rcost: int = res_entry[2]
			var rrow := _make_icon_row(
				"",
				rnm,
				"OWN: %d" % int(prog.resources.get(rid, 0)),
				"%dC" % rcost,
				false,
				func() -> void:
					var cur_c: int = inv.get_total_coins()
					if cur_c < rcost:
						_status_msg = "NEED %dC" % rcost
					else:
						inv.set_total_coins(cur_c - rcost)
						prog.resources[rid] = int(prog.resources.get(rid, 0)) + 1
						prog.progression_changed.emit()
						SfxPlayer.play(self, "coin", 0.06)
						_status_msg = "+1 %s" % rnm
					_rebuild()
			)
			_content_box.add_child(rrow)


func _equip_and_drop_old(world: Node, inv: Node, slot_key: String, new_id: String) -> void:
	var old_slot: Dictionary = inv.hero_equip.get(slot_key, {})
	var old_id: String = String(old_slot.get("id", ""))
	inv.hero_equip[slot_key] = {"id": new_id, "qty": 1}
	inv.inventory_changed.emit()
	if old_id != "" and old_id != new_id and world != null:
		var hero := world.get_node_or_null("Hero") as Node2D
		var drop_script := load("res://scripts/world/world_drop.gd")
		if hero != null and drop_script != null:
			var d := Node2D.new()
			d.set_script(drop_script)
			d.drop_kind = "item"
			d.item_id = old_id
			d.qty = 1
			d.global_position = hero.global_position + Vector2(0.0, 14.0)
			world.add_child(d)


func _build_blacksmith(prog: Node, inv: Node) -> void:
	if prog == null or inv == null:
		return
	var ore: int = int(prog.resources.get("iron_ore", 0))
	var emb: int = int(prog.resources.get("ember_shard", 0))

	var mat_lbl := Label.new()
	mat_lbl.text = "ORE: %d   |   AETHER: %d" % [ore, emb]
	mat_lbl.add_theme_font_size_override("font_size", 5)
	mat_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45, 1.0))
	_content_box.add_child(mat_lbl)

	var wid: String = inv.get_equipped_weapon_id(true)
	var wcfg: Dictionary = ItemData.get_item(wid)
	var wtier: int = int(wcfg.get("tier", 1))
	var wname: String = String(wcfg.get("name", wid)).to_upper()
	var upg_lvl: int = int(prog.owned_weapons.get(wid, 0))
	var is_max: bool = upg_lvl >= 5
	var ore_c: int = 1 + upg_lvl
	var emb_c: int = 1 if upg_lvl >= 2 else 0
	var coin_c: int = 35 * (upg_lvl + 1)
	var cost_txt: String = "MAX" if is_max else "%dC %dO%s" % [coin_c, ore_c, (" %dA" % emb_c if emb_c > 0 else "")]

	var row := _make_icon_row(
		String(wcfg.get("icon", "")),
		"[T%d] %s +%d" % [wtier, wname, upg_lvl],
		"" if is_max else "FORGE +%d" % (upg_lvl + 1),
		cost_txt,
		is_max,
		func() -> void:
			var cur_c: int = inv.get_total_coins()
			if cur_c < coin_c or int(prog.resources.get("iron_ore", 0)) < ore_c or int(prog.resources.get("ember_shard", 0)) < emb_c:
				_status_msg = "NEED MATS / COINS"
				SfxPlayer.play(self, "block", 0.04, -4.0)
			else:
				inv.set_total_coins(cur_c - coin_c)
				prog.resources["iron_ore"] = int(prog.resources.get("iron_ore", 0)) - ore_c
				prog.resources["ember_shard"] = int(prog.resources.get("ember_shard", 0)) - emb_c
				prog.owned_weapons[wid] = upg_lvl + 1
				inv.inventory_changed.emit()
				prog.progression_changed.emit()
				SfxPlayer.play(self, "parry", 0.04)
				_status_msg = "FORGED +%d" % (upg_lvl + 1)
			_rebuild()
	)
	_content_box.add_child(row)

	# Weapon Tier Ascension (T1 IRON -> T2 RUNED -> T3 MYTHIC)
	var next_id: String = ItemData.get_next_tier_id(wid)
	if next_id != "":
		var ncfg: Dictionary = ItemData.get_item(next_id)
		var ntier: int = int(ncfg.get("tier", wtier + 1))
		var nname: String = String(ncfg.get("name", next_id)).to_upper()
		var asc_coins: int = 120 if ntier == 2 else 240
		var asc_ore: int = 3 if ntier == 2 else 5
		var asc_emb: int = 2 if ntier == 2 else 4
		var asc_row := _make_icon_row(
			String(ncfg.get("icon", "")),
			"ASCEND -> [T%d] %s" % [ntier, nname],
			"%d ATK" % int(ncfg.get("damage", 0)),
			"%dC %dO %dA" % [asc_coins, asc_ore, asc_emb],
			false,
			func() -> void:
				var cur_c: int = inv.get_total_coins()
				if cur_c < asc_coins or int(prog.resources.get("iron_ore", 0)) < asc_ore or int(prog.resources.get("ember_shard", 0)) < asc_emb:
					_status_msg = "NEED %dC %dO %dA" % [asc_coins, asc_ore, asc_emb]
					SfxPlayer.play(self, "block", 0.04, -4.0)
				else:
					inv.set_total_coins(cur_c - asc_coins)
					prog.resources["iron_ore"] = int(prog.resources.get("iron_ore", 0)) - asc_ore
					prog.resources["ember_shard"] = int(prog.resources.get("ember_shard", 0)) - asc_emb
					inv.hero_equip["weapon"] = {"id": next_id, "qty": 1}
					prog.owned_weapons[next_id] = maxi(int(prog.owned_weapons.get(next_id, 0)), 0)
					inv.inventory_changed.emit()
					prog.progression_changed.emit()
					SfxPlayer.play(self, "quest", 0.04)
					_status_msg = "ASCENDED TO %s!" % nname
				_rebuild()
		)
		_content_box.add_child(asc_row)
	else:
		var max_lbl := Label.new()
		max_lbl.text = "MYTHIC TIER III — MAX ASCENSION REACHED"
		max_lbl.add_theme_font_size_override("font_size", 5)
		max_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.30, 1.0))
		_content_box.add_child(max_lbl)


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
			"ACTIVE" if is_active else "HIRE %dC" % fee,
			is_active,
			func() -> void:
				var cur_c: int = inv.get_total_coins() if (inv != null and inv.has_method("get_total_coins")) else 999
				if cur_c < fee:
					_status_msg = "NEED %dC" % fee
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
