extends CanvasLayer

const ItemData = preload("res://scripts/data/item_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _npc_name: String = ""
var _npc_role: String = ""
var _role_title: String = ""
var _status_msg: String = ""

var _title_lbl: Label = null
var _greeting_lbl: Label = null
var _content_box: VBoxContainer = null
var _status_lbl: Label = null


func _ready() -> void:
	layer = 27
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var is_esc: bool = event.is_action_pressed("ui_cancel")
	if not is_esc and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE):
			is_esc = true
	if is_esc:
		close_menu()
		get_viewport().set_input_as_handled()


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
	bg.color = Color(0.02, 0.03, 0.05, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -220.0
	panel.offset_top = -132.0
	panel.offset_right = 220.0
	panel.offset_bottom = 132.0
	UiTheme.apply_to_control(panel)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)
	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 6)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52, 1.0))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "LEAVE [ESC]"
	close_btn.pressed.connect(close_menu)
	top.add_child(close_btn)

	_greeting_lbl = Label.new()
	_greeting_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_greeting_lbl.add_theme_font_size_override("font_size", 5)
	_greeting_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94, 1.0))
	vbox.add_child(_greeting_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_content_box)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 5)
	_status_lbl.add_theme_color_override("font_color", Color(0.65, 1.0, 0.72, 1.0))
	vbox.add_child(_status_lbl)


func _rebuild() -> void:
	for ch in _content_box.get_children():
		ch.queue_free()

	var world := get_parent()
	var prog: Node = world.get_node_or_null("ProgressionManager") if world != null else null
	var inv: Node = world.get_node_or_null("InventoryManager") if world != null else null
	var party: Node = world.get_node_or_null("PartyManager") if world != null else null
	var coins_str := inv.format_coins() if (inv != null and inv.has_method("format_coins")) else "0C"

	_title_lbl.text = "%s — %s   |   COINS: %s" % [_npc_name.to_upper(), _role_title, coins_str]
	_status_lbl.text = _status_msg

	match _npc_role:
		"firekeeper":
			_build_firekeeper(world, prog)
		"merchant":
			_build_merchant(prog, inv)
		"blacksmith":
			_build_blacksmith(prog, inv)
		"guildmaster":
			_build_guildmaster(party)


func _build_firekeeper(world: Node, prog: Node) -> void:
	_greeting_lbl.text = "\"May the embers steady your soul, traveler. Channel your strength or shape your passive traits.\""
	if prog == null:
		return

	var lvl := int(prog.level)
	var sp := int(prog.stat_points)
	var skp := int(prog.skill_points)
	var hdr := Label.new()
	hdr.text = "LEVEL %d  |  XP %d/%d  |  STAT PTS: %d  |  SKILL PTS: %d" % [lvl, int(prog.xp), int(prog.xp_to_next), sp, skp]
	hdr.add_theme_font_size_override("font_size", 5)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55, 1.0))
	_content_box.add_child(hdr)

	var tree_btn := Button.new()
	tree_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tree_btn.text = "OPEN PASSIVE SKILL TREE (%d PTS AVAILABLE) [K]" % skp
	tree_btn.pressed.connect(func() -> void:
		close_menu()
		var stm: Node = world.get_node_or_null("SkillTreeMenu") if world != null else null
		if stm != null and stm.has_method("open_menu"):
			stm.open_menu()
	)
	_content_box.add_child(tree_btn)

	var stat_defs := [
		["str", "STR — Melee & Heavy Power"],
		["dex", "DEX — Speed & Precision"],
		["int", "INT — Arcane & Mana Pool"],
		["vit", "VIT — Max Health"],
		["end", "END — Stamina & Poise"],
	]
	for sd in stat_defs:
		var k: String = sd[0]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s : %d  %s" % [sd[1], int(prog.stats[k]), ("[+1]" if sp > 0 else "")]
		btn.disabled = sp <= 0
		btn.pressed.connect(func() -> void:
			if prog.spend_stat_point(k):
				SfxPlayer.play(self, "quest", 0.04)
				_status_msg = "Raised %s to %d!" % [k.to_upper(), int(prog.stats[k])]
				_rebuild()
		)
		_content_box.add_child(btn)


func _build_merchant(prog: Node, inv: Node) -> void:
	_greeting_lbl.text = "\"Finest bolts, steel, and field supplies in Haven Hamlet! Coin talks, friend.\""
	if inv == null:
		return
	var stock := [
		["iron_arrow", 30, 20],
		["steel_bolt", 25, 35],
		["battle_axe", 1, 55],
		["vanguard_spear", 1, 80],
		["ember_wand", 1, 75],
		["arbalest_crossbow", 1, 105],
		["shadowstep_hood", 1, 55],
		["emberweave_crown", 1, 60],
	]
	for entry in stock:
		var iid: String = entry[0]
		var qty: int = entry[1]
		var cost: int = entry[2]
		var nm := String(ItemData.get_item(iid).get("name", iid))
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "BUY %s x%d  —  %dC" % [nm.to_upper(), qty, cost]
		btn.pressed.connect(func() -> void:
			var cur_c: int = inv.get_total_coins()
			if cur_c < cost:
				_status_msg = "Need %dC (you have %dC)." % [cost, cur_c]
				SfxPlayer.play(self, "block", 0.04, -4.0)
			else:
				inv.set_total_coins(cur_c - cost)
				inv.add_item(iid, qty)
				SfxPlayer.play(self, "coin", 0.06)
				_status_msg = "Purchased %s x%d!" % [nm, qty]
			_rebuild()
		)
		_content_box.add_child(btn)

	if prog != null:
		for res_entry in [["iron_ore", "IRON ORE", 25], ["ember_shard", "EMBER SHARD", 45]]:
			var rid: String = res_entry[0]
			var rnm: String = res_entry[1]
			var rcost: int = res_entry[2]
			var rbtn := Button.new()
			rbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			rbtn.text = "BUY +1 %s  —  %dC" % [rnm, rcost]
			rbtn.pressed.connect(func() -> void:
				var cur_c: int = inv.get_total_coins()
				if cur_c < rcost:
					_status_msg = "Need %dC." % rcost
				else:
					inv.set_total_coins(cur_c - rcost)
					prog.resources[rid] = int(prog.resources.get(rid, 0)) + 1
					prog.progression_changed.emit()
					SfxPlayer.play(self, "coin", 0.06)
					_status_msg = "Bought +1 %s!" % rnm
				_rebuild()
			)
			_content_box.add_child(rbtn)


func _build_blacksmith(prog: Node, inv: Node) -> void:
	_greeting_lbl.text = "\"Bring me ore and embers and I'll temper your edge to cleave stone itself.\""
	if prog == null or inv == null:
		return
	var ore := int(prog.resources.get("iron_ore", 0))
	var emb := int(prog.resources.get("ember_shard", 0))
	var mat_lbl := Label.new()
	mat_lbl.text = "MATERIALS: IRON ORE: %d   |   EMBER SHARDS: %d" % [ore, emb]
	mat_lbl.add_theme_font_size_override("font_size", 5)
	mat_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45, 1.0))
	_content_box.add_child(mat_lbl)

	var wid: String = inv.get_equipped_weapon_id(true)
	var wname := String(ItemData.get_item(wid).get("name", wid))
	var upg_lvl := int(prog.owned_weapons.get(wid, 0))
	var upg_btn := Button.new()
	upg_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if upg_lvl >= 5:
		upg_btn.text = "TEMPER %s  [MAX +5]" % wname.to_upper()
		upg_btn.disabled = true
	else:
		var ore_c := 1 + upg_lvl
		var emb_c := 1 if upg_lvl >= 2 else 0
		var coin_c := 35 * (upg_lvl + 1)
		upg_btn.text = "TEMPER %s -> +%d  (%dC, %d ORE%s)" % [wname.to_upper(), upg_lvl + 1, coin_c, ore_c, (", %d EMB" % emb_c if emb_c > 0 else "")]
		upg_btn.pressed.connect(func() -> void:
			var cur_c: int = inv.get_total_coins()
			if cur_c < coin_c or int(prog.resources.get("iron_ore", 0)) < ore_c or int(prog.resources.get("ember_shard", 0)) < emb_c:
				_status_msg = "Not enough Coins or Materials!"
				SfxPlayer.play(self, "block", 0.04, -4.0)
			else:
				inv.set_total_coins(cur_c - coin_c)
				prog.resources["iron_ore"] = int(prog.resources.get("iron_ore", 0)) - ore_c
				prog.resources["ember_shard"] = int(prog.resources.get("ember_shard", 0)) - emb_c
				prog.owned_weapons[wid] = upg_lvl + 1
				inv.inventory_changed.emit()
				prog.progression_changed.emit()
				SfxPlayer.play(self, "parry", 0.04)
				_status_msg = "Forged %s +%d!" % [wname, upg_lvl + 1]
			_rebuild()
		)
	_content_box.add_child(upg_btn)


func _build_guildmaster(party: Node) -> void:
	_greeting_lbl.text = "\"The Adventurers' Guild stands ready. Manage your active squad — new heroes unlock as our story unfolds.\""
	if party == null:
		return
	var btn1 := Button.new()
	btn1.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn1.text = "RECRUIT SLOT 1: %s  [CYCLE PRESET]" % party.get_npc_slot_label(0)
	btn1.pressed.connect(func() -> void:
		var lbl: String = party.cycle_npc_slot(0)
		SfxPlayer.play(self, "click", 0.03)
		_status_msg = "Assigned %s to Ally Slot 1." % lbl
		_rebuild()
	)
	_content_box.add_child(btn1)

	var btn2 := Button.new()
	btn2.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn2.text = "RECRUIT SLOT 2: %s  [CYCLE PRESET]" % party.get_npc_slot_label(1)
	btn2.pressed.connect(func() -> void:
		var lbl: String = party.cycle_npc_slot(1)
		SfxPlayer.play(self, "click", 0.03)
		_status_msg = "Assigned %s to Ally Slot 2." % lbl
		_rebuild()
	)
	_content_box.add_child(btn2)

	var story_lbl := Label.new()
	story_lbl.text = "LOCKED GUILD RECRUITS (UNLOCK VIA FUTURE STORY QUESTS):\n• Ser Rowan (Sunblade Paladin) — Complete 'Embers of Haven'\n• Mira (Alchemist Ranger) — Complete 'The Mossbound Oath'"
	story_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_lbl.add_theme_font_size_override("font_size", 5)
	story_lbl.add_theme_color_override("font_color", Color(0.74, 0.72, 0.68, 0.92))
	_content_box.add_child(story_lbl)
