extends Control
## Interfaccia mobile di Valfonda, costruita interamente in codice.
## Schermate: Campi, Villaggio, Mappa, Esercito, Eroe, Asta, Missioni (+ Rapporti e Impostazioni).

const D := preload("res://scripts/rules/data.gd")
const F := preload("res://scripts/rules/formulas.gd")
const S := preload("res://scripts/rules/sim.gd")
const I := preload("res://scripts/ui/icons.gd")
const IconViewScript := preload("res://scripts/ui/icon_view.gd")
const VillageView := preload("res://scripts/ui/village_view.gd")
const MapView := preload("res://scripts/ui/map_view.gd")

const BG := Color(0.11, 0.13, 0.11)
const PANEL := Color(0.17, 0.20, 0.16)
const PANEL2 := Color(0.22, 0.26, 0.20)
const GOLD := Color(0.88, 0.71, 0.29)
const TEXT := Color(0.94, 0.91, 0.84)
const MUTED := Color(0.66, 0.65, 0.56)
const RED := Color(0.90, 0.40, 0.32)
const GREEN := Color(0.50, 0.80, 0.40)
const BLUE := Color(0.50, 0.72, 1.0)

const FIELD_NAME := {"wood": "Bosco", "clay": "Cava d'argilla", "iron": "Miniera di ferro", "crop": "Campo di grano"}
const NAV := [["fields", "Campi", "fields"], ["village", "Villaggio", "village"], ["map", "Mappa", "map"], ["army", "Esercito", "army"],
	["hero", "Eroe", "hero"], ["auction", "Asta", "auction"], ["quests", "Missioni", "quest"]]

var _root: VBoxContainer
var _top_labels := {}
var _gold_label: Label
var _power_label: Label
var _reports_btn: Button
var _content: Control
var _nav_buttons := {}
var _screens := {}       # nome -> {"root": Control, "dyn": Container, "scroll": ScrollContainer}
var _current := "fields"
var _village_view: Control
var _map_view: Control
var _live: Array = []
var _popup_live: Array = []
var _live_target: Array = []
var _sig := ""
var _popup: Control
var _popup_title: Label
var _popup_box: VBoxContainer
var _popup_scroll: ScrollContainer
var _popup_builder := Callable()
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _train_amount := {}
var _send_amount := {}
var _send_hero := false
var _sell_price := 0
var _sell_hours := 24
var _confirm_reset := false
var _start_faction := "lame"
var _start_speed := 10.0

# ======================================================================= avvio

func _ready() -> void:
	theme = _make_theme()
	Game.changed.connect(_on_changed)
	Game.toast.connect(_show_toast)
	if Game.has_game():
		_build_game()
	else:
		_build_start()

func _clear_all() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_screens.clear()
	_nav_buttons.clear()
	_top_labels.clear()
	_live.clear()
	_popup_live.clear()
	_sig = ""

func _on_changed() -> void:
	if not Game.has_game():
		if _screens.size() > 0:
			_clear_all()
			_build_start()
		return
	if _screens.is_empty():
		return
	_update_top()
	var sig := _state_sig()
	if sig != _sig:
		_sig = sig
		_rebuild_screen()
		if _popup.visible and _popup_builder.is_valid():
			_rebuild_popup()
	_run_live()

func _process(_d: float) -> void:
	if Game.has_game() and not _screens.is_empty():
		_run_live()

func _run_live() -> void:
	for cb in _live:
		cb.call()
	for cb in _popup_live:
		cb.call()

func _state_sig() -> String:
	var s: Dictionary = Game.state.duplicate()
	s.erase("res")
	s.erase("last_update")
	var h: Dictionary = s.hero.duplicate()
	h.erase("hp")
	s.hero = h
	s.erase("camps")
	return str(hash(JSON.stringify(s)))

# ======================================================================= tema

func _sb(col: Color, radius := 14, border := Color(0, 0, 0, 0), bw := 0, pad := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.7
	sb.content_margin_bottom = pad * 0.7
	return sb

func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 25
	t.set_color("font_color", "Label", TEXT)
	for v in ["Button", "PrimaryButton", "DangerButton", "FlatButton", "NavButton", "NavActive", "TileButton"]:
		if v != "Button":
			t.set_type_variation(v, "Button")
	var btn := {"Button": PANEL2, "PrimaryButton": Color(0.62, 0.47, 0.16), "DangerButton": Color(0.55, 0.22, 0.18),
		"FlatButton": Color(0, 0, 0, 0), "NavButton": Color(0, 0, 0, 0), "NavActive": Color(0.30, 0.34, 0.24), "TileButton": PANEL2}
	for v in btn:
		var c: Color = btn[v]
		var border := GOLD if v == "TileButton" else Color(0, 0, 0, 0)
		t.set_stylebox("normal", v, _sb(c, 12, Color(0, 0, 0, 0), 0, 14))
		t.set_stylebox("hover", v, _sb(c.lightened(0.08) if c.a > 0 else Color(1, 1, 1, 0.05), 12, Color(0, 0, 0, 0), 0, 14))
		t.set_stylebox("pressed", v, _sb(c.darkened(0.2) if c.a > 0 else Color(1, 1, 1, 0.1), 12, border, 2 if v == "TileButton" else 0, 14))
		t.set_stylebox("disabled", v, _sb(Color(0.2, 0.2, 0.19, 0.8) if c.a > 0 else Color(0, 0, 0, 0), 12, Color(0, 0, 0, 0), 0, 14))
		t.set_stylebox("focus", v, StyleBoxEmpty.new())
		t.set_color("font_color", v, TEXT)
		t.set_color("font_hover_color", v, TEXT)
		t.set_color("font_pressed_color", v, GOLD)
		t.set_color("font_disabled_color", v, Color(0.55, 0.55, 0.5))
	t.set_type_variation("Card", "PanelContainer")
	t.set_stylebox("panel", "Card", _sb(PANEL, 16, Color(0.30, 0.34, 0.26), 1, 18))
	t.set_type_variation("CardDark", "PanelContainer")
	t.set_stylebox("panel", "CardDark", _sb(Color(0.13, 0.15, 0.12), 12, Color(0, 0, 0, 0), 0, 12))
	t.set_type_variation("TopBar", "PanelContainer")
	t.set_stylebox("panel", "TopBar", _sb(Color(0.08, 0.09, 0.08), 0, Color(0, 0, 0, 0), 0, 10))
	t.set_type_variation("Chip", "PanelContainer")
	t.set_stylebox("panel", "Chip", _sb(Color(0.16, 0.18, 0.15), 10, Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("panel", "PanelContainer", _sb(PANEL, 18, GOLD.darkened(0.4), 2, 18))
	t.set_stylebox("normal", "LineEdit", _sb(Color(0.08, 0.09, 0.08), 10, GOLD.darkened(0.3), 1, 14))
	t.set_stylebox("focus", "LineEdit", _sb(Color(0.08, 0.09, 0.08), 10, GOLD, 2, 14))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_stylebox("background", "ProgressBar", _sb(Color(0.08, 0.09, 0.08), 6, Color(0, 0, 0, 0), 0, 0))
	t.set_stylebox("fill", "ProgressBar", _sb(GOLD, 6, Color(0, 0, 0, 0), 0, 0))
	t.set_constant("separation", "VBoxContainer", 12)
	t.set_constant("separation", "HBoxContainer", 10)
	t.set_icon("checked", "CheckBox", _check_tex(true))
	t.set_icon("unchecked", "CheckBox", _check_tex(false))
	t.set_color("font_color", "CheckBox", TEXT)
	t.set_color("font_pressed_color", "CheckBox", GOLD)
	t.set_color("font_hover_color", "CheckBox", TEXT)
	t.set_color("font_hover_pressed_color", "CheckBox", GOLD)
	for st in ["normal", "pressed", "hover", "hover_pressed", "focus"]:
		t.set_stylebox(st, "CheckBox", _sb(Color(0, 0, 0, 0), 8, Color(0, 0, 0, 0), 0, 8))
	var vs := _sb(Color(1, 1, 1, 0.15), 4, Color(0, 0, 0, 0), 0, 0)
	t.set_stylebox("grabber", "VScrollBar", vs)
	t.set_stylebox("grabber_highlight", "VScrollBar", vs)
	t.set_stylebox("grabber_pressed", "VScrollBar", vs)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	return t

func _check_tex(on: bool) -> ImageTexture:
	var img := Image.create(36, 36, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 36:
		for x in 36:
			var edge := x < 3 or y < 3 or x > 32 or y > 32
			if edge:
				img.set_pixel(x, y, GOLD)
			elif on and x > 8 and x < 28 and y > 8 and y < 28:
				img.set_pixel(x, y, GOLD)
	return ImageTexture.create_from_image(img)

# ======================================================================= aiutanti UI

func L(text: String, size := 25, col := TEXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 100
	return l

func B(text: String, cb: Callable, variation := "PrimaryButton", min_h := 64) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size.y = min_h
	b.pressed.connect(cb)
	return b

func icon(kind: String, size := 32.0) -> Control:
	return IconViewScript.new(kind, size)

func card(parent: Control, variation := "Card") -> VBoxContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variation
	parent.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	return v

func hrow(parent: Control, sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	parent.add_child(h)
	return h

func spacer(parent: Control) -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c

func live(cb: Callable) -> void:
	_live_target.append(cb)
	cb.call()

func cost_view(parent: Control, cost: Dictionary, size := 22) -> HBoxContainer:
	var h := hrow(parent, 6)
	for r in D.RES:
		if not cost.has(r) or int(cost[r]) == 0:
			continue
		h.add_child(icon(r, size + 6))
		var l := L(F.fmt_num(cost[r]), size)
		h.add_child(l)
		var need := float(cost[r])
		live(func(): l.add_theme_color_override("font_color", TEXT if float(Game.state.res[r]) >= need else RED))
		var gap := Control.new()
		gap.custom_minimum_size.x = 6
		h.add_child(gap)
	return h

func countdown(parent: Control, end_t: float, prefix := "", size := 22, col := GOLD) -> Label:
	var l := L("", size, col)
	parent.add_child(l)
	live(func(): l.text = prefix + F.fmt_time(end_t - Game.now()))
	return l

func pbar(parent: Control, value: float, max_v: float, col := GOLD, h := 14) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = max(max_v, 0.0001)
	p.value = value
	p.custom_minimum_size.y = h
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := _sb(col, 6, Color(0, 0, 0, 0), 0, 0)
	p.add_theme_stylebox_override("fill", sb)
	parent.add_child(p)
	return p

func _clear(c: Node) -> void:
	# Nascondi e libera a fine frame: il pulsante appena toccato può essere tra i figli.
	for ch in c.get_children():
		if ch is CanvasItem:
			ch.visible = false
		ch.queue_free()

# ======================================================================= schermata iniziale

func _build_start() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 32)
	m.add_theme_constant_override("margin_top", 60)
	m.add_theme_constant_override("margin_bottom", 40)
	sc.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	m.add_child(v)
	var logo := hrow(v, 16)
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	logo.add_child(icon("b_council", 96))
	var tv := VBoxContainer.new()
	logo.add_child(tv)
	tv.add_child(L("VALFONDA", 58, GOLD))
	tv.add_child(L("Un villaggio. Un eroe. Mille anni.", 22, MUTED))
	v.add_child(L("Fonda il tuo villaggio nella valle. Coltiva 18 campi senza limiti di livello, addestra truppe, guida l'eroe contro le bestie magiche delle oasi e scambia i bottini alla Casa d'Aste.", 23, TEXT, true))
	var c1 := card(v)
	c1.add_child(L("Nome del villaggio", 22, MUTED))
	var name_edit := LineEdit.new()
	name_edit.text = "Borgo di Valfonda"
	name_edit.max_length = 24
	name_edit.custom_minimum_size.y = 64
	c1.add_child(name_edit)
	var c2 := card(v)
	c2.add_child(L("Scegli la tua gente", 22, MUTED))
	var fac_box := VBoxContainer.new()
	c2.add_child(fac_box)
	_fill_factions(fac_box)
	var c3 := card(v)
	c3.add_child(L("Velocità del mondo (prototipo)", 22, MUTED))
	var sp_row := hrow(c3)
	var sp_btns := {}
	for sp in [[1.0, "Normale x1"], [10.0, "Prova x10"], [100.0, "Test x100"]]:
		var spv: float = sp[0]
		var b := B(sp[1], func():
			_start_speed = spv
			for k in sp_btns:
				sp_btns[k].theme_type_variation = "PrimaryButton" if k == _start_speed else "Button", "Button")
		b.theme_type_variation = "PrimaryButton" if spv == _start_speed else "Button"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp_btns[spv] = b
		sp_row.add_child(b)
	c3.add_child(L("x10 consigliato per provare il gioco in pochi minuti: produzione e tempi 10 volte più rapidi.", 19, MUTED, true))
	var go := B("Fonda il villaggio", func():
		var nm := name_edit.text.strip_edges()
		if nm == "":
			nm = "Borgo di Valfonda"
		_start_game.call_deferred(nm), "PrimaryButton", 84)
	go.add_theme_font_size_override("font_size", 30)
	v.add_child(go)
	v.add_child(L("Prototipo offline: le partite sono salvate su questo dispositivo.", 18, MUTED, true))

func _start_game(nm: String) -> void:
	_clear_all()
	Game.new_game(_start_faction, nm, _start_speed)
	_build_game()

func _fill_factions(fac_box: VBoxContainer) -> void:
	_clear(fac_box)
	for f in ["lame", "custodi", "carovane"]:
		var fd: Dictionary = D.FACTIONS[f]
		var sel: bool = f == _start_faction
		var b := Button.new()
		b.theme_type_variation = "PrimaryButton" if sel else "TileButton"
		b.custom_minimum_size.y = 116
		var bv := VBoxContainer.new()
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.offset_left = 18
		bv.offset_top = 10
		bv.offset_right = -18
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_theme_constant_override("separation", 2)
		var t1 := L("%s · %s" % [fd.name, fd.style], 25, TEXT if sel else GOLD)
		t1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t2 := L(fd.desc, 20, TEXT, true)
		t2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(t1)
		bv.add_child(t2)
		b.add_child(bv)
		b.pressed.connect(func():
			_start_faction = f
			_fill_factions(fac_box))
		fac_box.add_child(b)

# ======================================================================= struttura di gioco

func _build_game() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_root = VBoxContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_theme_constant_override("separation", 0)
	add_child(_root)
	_build_top()
	_content = Control.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.clip_contents = true
	_root.add_child(_content)
	_build_nav()
	_build_screens()
	_build_popup()
	_build_toast()
	_show_screen(_current)
	_on_changed()

func _build_top() -> void:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "TopBar"
	_root.add_child(bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	bar.add_child(v)
	var r1 := hrow(v, 8)
	var nm := L(str(Game.state.name), 25, GOLD)
	nm.clip_text = true
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(nm)
	_power_label = L("", 17, MUTED)
	r1.add_child(_power_label)
	var gchip := PanelContainer.new()
	gchip.theme_type_variation = "Chip"
	r1.add_child(gchip)
	var gh := HBoxContainer.new()
	gchip.add_child(gh)
	gh.add_child(icon("gold", 30))
	_gold_label = L("0", 24, GOLD)
	gh.add_child(_gold_label)
	_reports_btn = B("Rapporti", func(): _open_popup("Rapporti", _popup_reports), "Button", 52)
	_reports_btn.add_theme_font_size_override("font_size", 19)
	r1.add_child(_reports_btn)
	var set_b := Button.new()
	set_b.theme_type_variation = "Button"
	set_b.custom_minimum_size = Vector2(56, 52)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(icon("settings", 32))
	set_b.add_child(cc)
	set_b.pressed.connect(func(): _open_popup("Impostazioni", _popup_settings))
	r1.add_child(set_b)
	var r2 := hrow(v, 6)
	for r in D.RES:
		var chip := PanelContainer.new()
		chip.theme_type_variation = "Chip"
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r2.add_child(chip)
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 4)
		chip.add_child(ch)
		ch.add_child(icon(r, 34))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", -4)
		ch.add_child(cv)
		var a := L("0", 21)
		var rt := L("", 16, MUTED)
		cv.add_child(a)
		cv.add_child(rt)
		var full := pbar(cv, 0, 1, GOLD, 5)
		_top_labels[r] = {"amount": a, "rate": rt, "bar": full}

func _update_top() -> void:
	var s: Dictionary = Game.state
	var rt := S.rates(s)
	var cp := S.caps(s)
	for r in D.RES:
		var e: Dictionary = _top_labels[r]
		var amt := float(s.res[r])
		e.amount.text = F.fmt_num(amt)
		var rate: float = rt[r]
		e.rate.text = ("+" if rate >= 0 else "") + F.fmt_num(rate) + "/h"
		e.rate.add_theme_color_override("font_color", MUTED if rate >= 0 else RED)
		e.bar.max_value = cp[r]
		e.bar.value = amt
		e.amount.add_theme_color_override("font_color", RED if amt >= cp[r] - 0.5 else TEXT)
	_gold_label.text = str(int(s.gold))
	_power_label.text = "Potenza %s" % F.fmt_num(S.power(s))
	var unread := 0
	for rep in s.reports:
		if not rep.read:
			unread += 1
	_reports_btn.text = "Rapporti" + (" (%d)" % unread if unread > 0 else "")
	_reports_btn.theme_type_variation = "PrimaryButton" if unread > 0 else "Button"

func _build_nav() -> void:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "TopBar"
	_root.add_child(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	bar.add_child(h)
	for n in NAV:
		var id: String = n[0]
		var b := Button.new()
		b.theme_type_variation = "NavButton"
		b.custom_minimum_size = Vector2(0, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := icon(n[2], 44)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l := L(n[1], 17, TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		b.add_child(v)
		b.pressed.connect(func(): _show_screen(id))
		h.add_child(b)
		_nav_buttons[id] = b

func _make_scroll_screen(id: String) -> void:
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 16)
	sc.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	m.add_child(v)
	_screens[id] = {"root": sc, "dyn": v, "scroll": sc}

func _build_screens() -> void:
	# Campi: coda cantieri + vista del villaggio esterno
	var fv := VBoxContainer.new()
	fv.set_anchors_preset(Control.PRESET_FULL_RECT)
	fv.add_theme_constant_override("separation", 0)
	_content.add_child(fv)
	var fm := MarginContainer.new()
	for k in ["left", "right", "top"]:
		fm.add_theme_constant_override("margin_" + k, 12)
	fv.add_child(fm)
	var fdyn := VBoxContainer.new()
	fm.add_child(fdyn)
	_village_view = VillageView.new()
	_village_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_village_view.field_pressed.connect(func(i): _open_popup("Campo", _popup_field.bind(i)))
	_village_view.center_pressed.connect(func(): _show_screen("village"))
	fv.add_child(_village_view)
	_screens["fields"] = {"root": fv, "dyn": fdyn, "scroll": null}
	# Mappa
	var mv := VBoxContainer.new()
	mv.set_anchors_preset(Control.PRESET_FULL_RECT)
	mv.add_theme_constant_override("separation", 0)
	_content.add_child(mv)
	_map_view = MapView.new()
	_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_view.tile_pressed.connect(func(c):
		_send_amount = {}
		_send_hero = false
		_open_popup("Mappa", _popup_tile.bind(c)))
	mv.add_child(_map_view)
	var mm := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		mm.add_theme_constant_override("margin_" + k, 10)
	mv.add_child(mm)
	var mdyn := VBoxContainer.new()
	mm.add_child(mdyn)
	_screens["map"] = {"root": mv, "dyn": mdyn, "scroll": null}
	for id in ["village", "army", "hero", "auction", "quests"]:
		_make_scroll_screen(id)

func _show_screen(id: String) -> void:
	_current = id
	for k in _screens:
		_screens[k].root.visible = k == id
	for k in _nav_buttons:
		_nav_buttons[k].theme_type_variation = "NavActive" if k == id else "NavButton"
	_rebuild_screen()

func _rebuild_screen() -> void:
	if not _screens.has(_current):
		return
	var e: Dictionary = _screens[_current]
	var keep := 0
	if e.scroll != null:
		keep = e.scroll.scroll_vertical
	_clear(e.dyn)
	_live.clear()
	_live_target = _live
	match _current:
		"fields": _screen_fields(e.dyn)
		"village": _screen_village(e.dyn)
		"map": _screen_map(e.dyn)
		"army": _screen_army(e.dyn)
		"hero": _screen_hero(e.dyn)
		"auction": _screen_auction(e.dyn)
		"quests": _screen_quests(e.dyn)
	if e.scroll != null and keep > 0:
		_restore_scroll(e.scroll, keep)

func _restore_scroll(sc: ScrollContainer, v: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = v

# ======================================================================= popup e toast

func _build_popup() -> void:
	_popup = Control.new()
	_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.visible = false
	add_child(_popup)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_popup())
	_popup.add_child(dim)
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.offset_left = 18
	p.offset_right = -18
	p.offset_top = 150
	p.offset_bottom = -40
	_popup.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	var head := hrow(v)
	_popup_title = L("", 30, GOLD)
	_popup_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popup_title.clip_text = true
	head.add_child(_popup_title)
	var x := B("Chiudi", _close_popup, "Button", 56)
	head.add_child(x)
	_popup_scroll = ScrollContainer.new()
	_popup_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_popup_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_popup_scroll)
	_popup_box = VBoxContainer.new()
	_popup_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popup_box.add_theme_constant_override("separation", 14)
	_popup_scroll.add_child(_popup_box)

func _open_popup(title: String, builder: Callable) -> void:
	_popup_title.text = title
	_popup_builder = builder
	_popup.visible = true
	_popup_scroll.scroll_vertical = 0
	_rebuild_popup()

func _rebuild_popup() -> void:
	var keep := _popup_scroll.scroll_vertical
	_clear(_popup_box)
	_popup_live.clear()
	_live_target = _popup_live
	_popup_builder.call(_popup_box)
	_live_target = _live
	if keep > 0:
		_restore_scroll(_popup_scroll, keep)

func _close_popup() -> void:
	_popup.visible = false
	_popup_builder = Callable()
	_clear(_popup_box)
	_popup_live.clear()
	if is_instance_valid(_map_view):
		_map_view.selected = Vector2i(999, 999)

func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.theme_type_variation = "Chip"
	_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_top = 150
	_toast.offset_left = 40
	_toast.offset_right = -40
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	add_child(_toast)
	_toast_label = L("", 23, TEXT, true)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_label)

func _show_toast(text: String, ok: bool) -> void:
	if _toast == null or text == "":
		return
	_toast_label.text = text
	_toast.add_theme_stylebox_override("panel", _sb(Color(0.16, 0.30, 0.16, 0.96) if ok else Color(0.40, 0.14, 0.12, 0.96), 12, Color(0, 0, 0, 0), 0, 16))
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.4)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)

# ======================================================================= cantieri

func _target_name(q: Dictionary) -> String:
	if q.kind == "field":
		return FIELD_NAME[Game.state.fields[int(q.target)].type]
	return D.BUILDINGS[q.target]["name"]

func _queue_strip(parent: Control) -> void:
	var s: Dictionary = Game.state
	var now := Game.now()
	var c := card(parent, "CardDark")
	var h := hrow(c)
	h.add_child(icon("clock", 30))
	h.add_child(L("Cantieri %d/%d" % [s.queue.size(), S.queue_slots(s, now)], 22, MUTED))
	if s.queue.is_empty():
		h.add_child(L("· tocca un campo o un edificio", 20, MUTED))
		return
	for i in s.queue.size():
		var q: Dictionary = s.queue[i]
		var r := hrow(c, 8)
		var nl := L("%s » liv. %d" % [_target_name(q), int(q.level)], 22)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.clip_text = true
		r.add_child(nl)
		countdown(r, float(q.end), "", 22)
		var qi: int = i
		if not q.sped:
			var sb := B("", func(): Game.cmd("speedup", [qi]), "PrimaryButton", 50)
			sb.add_theme_font_size_override("font_size", 19)
			live(func(): sb.text = "½ tempo: %d Gold" % S.speedup_cost(Game.state.queue[qi], Game.now()) if qi < Game.state.queue.size() else "")
			r.add_child(sb)
		var cb := B("Annulla", func(): Game.cmd("cancel_build", [qi]), "DangerButton", 50)
		cb.add_theme_font_size_override("font_size", 19)
		r.add_child(cb)

func _upgrade_button(parent: Control, kind: String, target, cost: Dictionary, label: String) -> void:
	var b := B(label, func():
		var r := Game.cmd("upgrade", [kind, target])
		if r.ok:
			_close_popup(), "PrimaryButton", 72)
	parent.add_child(b)
	var why := L("", 20, RED, true)
	parent.add_child(why)
	live(func():
		var s: Dictionary = Game.state
		var reason := ""
		if s.queue.size() >= S.queue_slots(s, Game.now()):
			reason = "Cantiere occupato: attendi la fine o accelera."
		elif kind == "building" and not S.requirements_met(s, target):
			reason = "Requisiti non soddisfatti."
		elif not S.can_afford(s, cost):
			reason = "Risorse insufficienti."
			var cp := S.caps(s)
			for r in cost:
				if float(cost[r]) > cp[r]:
					reason = "Costo oltre la capienza: potenzia Magazzino o Granaio."
		b.disabled = reason != ""
		why.text = reason)

# ======================================================================= schermata Campi

func _screen_fields(dyn: Control) -> void:
	_queue_strip(dyn)

func _popup_field(box: VBoxContainer, i: int) -> void:
	var s: Dictionary = Game.state
	var f: Dictionary = s.fields[i]
	var lvl := int(f.level)
	var nxt := S.pending_level(s, "field", i) + 1
	_popup_title.text = "%s · liv. %d" % [FIELD_NAME[f.type], lvl]
	var top := hrow(box, 16)
	top.add_child(icon(f.type, 96))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tv)
	var k := S.speed(s) * (1.0 + S.oasis_bonus(s, f.type))
	tv.add_child(L("Produzione: %s/h" % F.fmt_num(F.field_production(lvl) * k), 25))
	tv.add_child(L("Al livello %d: %s/h" % [nxt, F.fmt_num(F.field_production(nxt) * k)], 25, GREEN))
	if f.type == "crop":
		tv.add_child(L("Il grano mantiene le truppe: è il limite naturale dell'esercito.", 19, MUTED, true))
	var c := card(box)
	c.add_child(L("Costo del livello %d" % nxt, 21, MUTED))
	var cost := F.field_cost(f.type, nxt)
	cost_view(c, cost)
	var dur := F.build_time(nxt, S.blevel(s, "council")) / S.speed(s)
	c.add_child(L("Durata: %s  (Sala del Consiglio liv. %d: -%d%%)" % [F.fmt_time(dur), S.blevel(s, "council"), int(100 - 100 / (1 + 0.03 * S.blevel(s, "council")))], 21))
	var payback := 0.0
	var gain := (F.field_production(nxt) - F.field_production(nxt - 1)) * k
	var tot := 0.0
	for r in cost:
		tot += cost[r]
	if gain > 0:
		payback = tot / gain
	c.add_child(L("Si ripaga in circa %s di produzione." % F.fmt_time(payback * 3600.0), 19, MUTED))
	_upgrade_button(box, "field", i, cost, "Potenzia al livello %d" % nxt)
	box.add_child(L("Nessun livello massimo: costi e tempi crescono con una curva polinomiale (L^1,9 e L^1,8).", 18, MUTED, true))

# ======================================================================= schermata Villaggio

func _screen_village(dyn: Control) -> void:
	_queue_strip(dyn)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	dyn.add_child(grid)
	var s: Dictionary = Game.state
	for id in D.BUILDING_ORDER:
		var lvl := S.blevel(s, id)
		var b := Button.new()
		b.theme_type_variation = "TileButton"
		b.custom_minimum_size = Vector2(0, 200)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 4)
		var ic := icon("b_" + id, 92)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if lvl == 0:
			ic.modulate = Color(1, 1, 1, 0.4)
		v.add_child(ic)
		var nl := L(D.BUILDINGS[id]["name"], 19, TEXT, true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(nl)
		var building := false
		for q in s.queue:
			if q.kind == "building" and q.target == id:
				building = true
		var st := "In costruzione" if building else ("Liv. %d" % lvl if lvl > 0 else ("Da costruire" if S.requirements_met(s, id) else "Bloccato"))
		var ll := L(st, 19, GOLD if lvl > 0 or building else MUTED)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ll.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(ll)
		b.add_child(v)
		b.pressed.connect(func():
			_train_amount = {}
			_open_popup("Edificio", _popup_building.bind(id)))
		grid.add_child(b)

func _building_effect(id: String, lvl: int) -> String:
	var s: Dictionary = Game.state
	match id:
		"council": return "Cantieri -%d%%" % int(100 - 100 / (1 + 0.03 * lvl))
		"store", "granary": return "Capienza %s" % F.fmt_num(F.storage_capacity(lvl))
		"cellar": return "Protegge %s per risorsa" % F.fmt_num(F.cellar_protection(lvl))
		"wall": return "Difesa +%d%%" % int(round(F.wall_bonus(lvl, S.faction(s).wall) * 100))
		"forge": return "Attacco e difesa truppe +%d%%" % int(F.forge_bonus(lvl) * 100)
		"barracks", "stable", "workshop": return "Addestramento -%d%%" % int(100 - 100 / (1 + 0.1 * max(lvl - 1, 0)))
		"hero": return "Oasi conquistabili: %d" % (0 if lvl <= 0 else min(D.MAX_OASES, 1 + lvl / 5))
		"auction": return "Compravendita in Gold" if lvl > 0 else "Chiusa"
		"embassy": return "Alleanze con il server online"
	return ""

func _popup_building(box: VBoxContainer, id: String) -> void:
	var s: Dictionary = Game.state
	var bd: Dictionary = D.BUILDINGS[id]
	var lvl := S.blevel(s, id)
	var nxt := S.pending_level(s, "building", id) + 1
	_popup_title.text = "%s · liv. %d" % [bd.name, lvl]
	var top := hrow(box, 16)
	top.add_child(icon("b_" + id, 110))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tv)
	tv.add_child(L(bd.desc, 22, TEXT, true))
	if lvl > 0:
		tv.add_child(L("Ora: " + _building_effect(id, lvl), 22, GOLD, true))
	tv.add_child(L("Livello %d: %s" % [nxt, _building_effect(id, nxt)], 22, GREEN, true))
	if not S.requirements_met(s, id):
		var rc := card(box)
		rc.add_child(L("Requisiti", 21, MUTED))
		for k in bd.req:
			var ok := S.blevel(s, k) >= int(bd.req[k])
			rc.add_child(L("%s %s livello %d" % ["[sì]" if ok else "[no]", D.BUILDINGS[k]["name"], int(bd.req[k])], 22, GREEN if ok else RED))
	var c := card(box)
	c.add_child(L("Costo del livello %d" % nxt, 21, MUTED))
	var cost := F.building_cost(id, nxt)
	cost_view(c, cost)
	c.add_child(L("Durata: %s" % F.fmt_time(F.building_time(id, nxt, S.blevel(s, "council")) / S.speed(s)), 21))
	_upgrade_button(box, "building", id, cost, ("Costruisci" if lvl == 0 and nxt == 1 else "Potenzia al livello %d" % nxt))
	if lvl > 0 and id in ["barracks", "stable", "workshop"]:
		_training_section(box, id)
	if id == "hero":
		box.add_child(B("Vai all'eroe", func():
			_close_popup()
			_show_screen("hero"), "Button"))
	if id == "auction" and lvl > 0:
		box.add_child(B("Apri la Casa d'Aste", func():
			_close_popup()
			_show_screen("auction"), "Button"))
	if id == "embassy":
		box.add_child(L("Alleanze, chat e rinforzi richiedono il server di gioco (fase successiva del piano di produzione).", 20, MUTED, true))

func _training_section(box: VBoxContainer, bid: String) -> void:
	var s: Dictionary = Game.state
	box.add_child(L("Addestramento", 28, GOLD))
	if s.training.has(bid) and s.training[bid].size() > 0:
		var qc := card(box, "CardDark")
		for bt in s.training[bid]:
			var r := hrow(qc)
			r.add_child(icon(bt.unit, 34))
			var tl := L("%d %s" % [int(bt.left), D.UNITS[bt.unit]["name"]], 22)
			tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(tl)
		var endt := S.training_end(s, bid)
		countdown(qc, endt, "Fine addestramento tra ", 21)
	for u in D.UNIT_ORDER:
		if D.UNITS[u]["building"] != bid:
			continue
		var ud: Dictionary = D.UNITS[u]
		var c := card(box)
		var h := hrow(c, 14)
		h.add_child(icon(u, 70))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(L("%s  (al villaggio: %d)" % [ud.name, int(s.units[u])], 24, GOLD))
		v.add_child(L("Att %d · Dif %d · Vel %d · Carico %d · Grano %d/h" % [int(S.unit_att(s, u)), int(S.unit_def(s, u)), int(ud.speed), int(ud.carry), int(ud.upkeep)], 19, MUTED, true))
		var uc := F.unit_cost(u, S.faction(s).cost)
		cost_view(c, uc, 20)
		c.add_child(L("Tempo per unità: %s" % F.fmt_time(F.training_time(u, S.blevel(s, bid)) / S.speed(s)), 19, MUTED))
		if not _train_amount.has(u):
			_train_amount[u] = 1
		var r := hrow(c, 6)
		var amt := L("", 26)
		amt.custom_minimum_size.x = 70
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var upd := func(): amt.text = str(_train_amount[u])
		for step in [-10, -1, 1, 10]:
			var st: int = step
			var sb := B(("%+d" % st), func():
				_train_amount[u] = max(1, int(_train_amount[u]) + st)
				upd.call(), "Button", 56)
			sb.custom_minimum_size.x = 64
			if st == 1:
				r.add_child(amt)
			r.add_child(sb)
		var mx := B("Max", func():
			_train_amount[u] = max(1, S.max_trainable(Game.state, u))
			upd.call(), "Button", 56)
		r.add_child(mx)
		upd.call()
		var tb := B("Addestra", func(): Game.cmd("train", [u, int(_train_amount[u])]), "PrimaryButton", 64)
		c.add_child(tb)
		live(func(): tb.disabled = S.max_trainable(Game.state, u) < int(_train_amount[u]))

# ======================================================================= schermata Mappa

func _screen_map(dyn: Control) -> void:
	var s: Dictionary = Game.state
	var r := hrow(dyn, 10)
	var info := L("Oasi blu: bestie (punti rossi = livello). Viola: druidi. Tende rosse: predoni. Bordo oro: oasi tua.", 18, MUTED, true)
	r.add_child(info)
	r.add_child(B("Centra", func(): _map_view.center(), "Button", 56))
	var now := Game.now()
	if float(s.protection_until) > now:
		countdown(dyn, float(s.protection_until), "Protezione principianti: ", 19, GREEN)
	var inc := 0
	for m in s.marches:
		if m.dir == "incoming":
			inc += 1
	if inc > 0:
		dyn.add_child(L("ATTENZIONE: %d attacchi di predoni in arrivo! Vedi Esercito." % inc, 21, RED))

func _beast_rows(box: Control, beasts: Dictionary) -> float:
	var d := 0.0
	for k in beasts:
		var n := int(beasts[k])
		var st: Dictionary = D.DRUID if k == "druid" else D.BEASTS[int(k)]
		box.add_child(L("%d × %s  (att %d · dif %d)" % [n, st.name, int(st.att), int(st.def)], 22, TEXT if n > 0 else MUTED))
		d += n * float(st.def)
	return d

func _popup_tile(box: VBoxContainer, cell: Vector2i) -> void:
	var s: Dictionary = Game.state
	var now := Game.now()
	var dist := F.distance(Vector2i.ZERO, cell)
	if cell == Vector2i.ZERO:
		_popup_title.text = str(s.name)
		box.add_child(L("Il tuo villaggio (0|0). Gente: %s." % S.faction(s).name, 23, TEXT, true))
		box.add_child(L("Potenza %s · Truppe al villaggio: %d" % [F.fmt_num(S.power(s)), S._sum(s.units)], 22))
		return
	var tg := S.target_at(s, cell)
	if tg.is_empty():
		_popup_title.text = "Prato (%d|%d)" % [cell.x, cell.y]
		box.add_child(L("Nessun bersaglio. Distanza %.1f caselle." % dist, 22, MUTED, true))
		box.add_child(L("Nella versione online qui sorgeranno i villaggi degli altri giocatori del server.", 20, MUTED, true))
		return
	var def_est := 0.0
	if tg.kind == "oasis":
		var o: Dictionary = s.oases[tg.i]
		_popup_title.text = ("Cerchio dei druidi" if o.druid else "Oasi di %s" % D.RES_NAME[o.res]) + " (%d|%d)" % [cell.x, cell.y]
		var c := card(box)
		c.add_child(L("Livello %d · distanza %.1f" % [int(o.level), dist], 22, MUTED))
		if o.owner:
			c.add_child(L("Oasi tua: +%d%% %s" % [int(float(o.pct) * 100), D.RES_NAME[o.res]], 24, GOLD))
		else:
			c.add_child(L("Conquistala con l'eroe: +%d%% %s (oasi tue: %d/%d)" % [int(float(o.pct) * 100), D.RES_NAME[o.res], S.owned_oases(s), S.oases_allowed(s)], 21, GREEN, true))
		c.add_child(L("Guardiani", 21, MUTED))
		def_est = _beast_rows(c, o.beasts)
		if float(o.regen_at) > now:
			countdown(c, float(o.regen_at), "Le bestie tornano tra ", 21)
		if o.druid:
			c.add_child(L("Probabilità oggetto: 50%. Rarità: raro 40%, epico 45%, leggendario 15%.", 19, MUTED, true))
		else:
			c.add_child(L("Probabilità oggetto: %d%%. Rarità: comune 70%%, raro 23%%, epico 7%%." % int((0.05 + 0.03 * int(o.level)) * 100), 19, MUTED, true))
	else:
		var cv := S.camp_view(s, tg.i, now)
		_popup_title.text = "%s (%d|%d)" % [cv.name, cell.x, cell.y]
		var c := card(box)
		c.add_child(L("Accampamento di predoni · livello %d · distanza %.1f" % [int(cv.level), dist], 21, MUTED, true))
		c.add_child(L("Predoni stimati: %d (att 30 · dif 30)" % int(cv.troops), 22))
		c.add_child(L("Palizzata: +%d%% · Bottino disponibile: ~%s" % [int(F.wall_bonus(int(cv.wall)) * 100), F.fmt_num(cv.loot)], 22))
		c.add_child(L("Attaccare i predoni termina la protezione principianti. I predoni si riprendono col tempo.", 19, MUTED, true))
		def_est = (float(int(cv.troops)) * 30.0 + 10.0 * int(cv.level)) * (1.0 + F.wall_bonus(int(cv.wall)))
	_send_form(box, cell, def_est)

func _send_form(box: VBoxContainer, cell: Vector2i, def_est: float) -> void:
	var s: Dictionary = Game.state
	box.add_child(L("Invia truppe", 28, GOLD))
	if S.evading(s, Game.now()):
		box.add_child(L("Le truppe sono in evasione e non possono attaccare.", 22, RED, true))
		return
	var c := card(box)
	var any := false
	for u in D.UNIT_ORDER:
		var have := int(s.units[u])
		if have <= 0:
			continue
		any = true
		if not _send_amount.has(u):
			_send_amount[u] = 0
		var r := hrow(c, 6)
		r.add_child(icon(u, 40))
		var nl := L("%s (%d)" % [D.UNITS[u]["name"], have], 21)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(nl)
		var amt := L(str(_send_amount[u]), 24, GOLD)
		amt.custom_minimum_size.x = 56
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for step in [-5, -1]:
			var st: int = step
			var sb := B("%+d" % st, func():
				_send_amount[u] = clampi(int(_send_amount[u]) + st, 0, have)
				amt.text = str(_send_amount[u]), "Button", 52)
			r.add_child(sb)
		r.add_child(amt)
		for step in [1, 5]:
			var st: int = step
			r.add_child(B("%+d" % st, func():
				_send_amount[u] = clampi(int(_send_amount[u]) + st, 0, have)
				amt.text = str(_send_amount[u]), "Button", 52))
		r.add_child(B("Tutti", func():
			_send_amount[u] = have
			amt.text = str(have), "Button", 52))
	if not any:
		c.add_child(L("Nessuna truppa al villaggio. Costruisci la Caserma e addestra lancieri.", 21, MUTED, true))
	var hero_ok := S.hero_available(s) and float(s.hero.hp) >= 20.0
	if hero_ok:
		var cb := CheckBox.new()
		cb.text = "Invia l'eroe (att %d · dif %d · salute %d%%)" % [S.hero_att(s), S.hero_def(s), int(s.hero.hp)]
		cb.button_pressed = _send_hero
		cb.add_theme_font_size_override("font_size", 22)
		cb.toggled.connect(func(on): _send_hero = on)
		c.add_child(cb)
	else:
		c.add_child(L("Eroe non disponibile (in marcia, ferito o salute sotto il 20%).", 20, MUTED, true))
	var est := L("", 21, TEXT, true)
	box.add_child(est)
	live(func():
		var st: Dictionary = Game.state
		var units := {}
		var a := 0.0
		for u in _send_amount:
			var n := mini(int(_send_amount[u]), int(st.units.get(u, 0)))
			if n > 0:
				units[u] = n
				a += n * S.unit_att(st, u)
		var hero: bool = _send_hero and hero_ok
		if hero:
			a += S.hero_att(st)
		if units.is_empty() and not hero:
			est.text = "Scegli le truppe da inviare. Difesa stimata del bersaglio: %s" % F.fmt_num(def_est)
			est.add_theme_color_override("font_color", MUTED)
			return
		var tt := S.travel_time(st, cell, units, hero)
		var res := preload("res://scripts/rules/combat.gd").resolve(a, def_est, "attack")
		est.text = "Attacco %s contro difesa %s · viaggio %s · carico %s\nPrevisione attacco: %s, perdite ~%d%%" % [F.fmt_num(a), F.fmt_num(def_est), F.fmt_time(tt), F.fmt_num(S._carry(st, units)), "vittoria" if res.attacker_wins else "sconfitta", int(res.att_loss * 100)]
		est.add_theme_color_override("font_color", GREEN if res.attacker_wins else RED))
	var br := hrow(box)
	for mode in [["attack", "Attacco"], ["raid", "Razzia"]]:
		var md: String = mode[0]
		var b := B(mode[1], func():
			var units := {}
			for u in _send_amount:
				if int(_send_amount[u]) > 0:
					units[u] = int(_send_amount[u])
			var r := Game.cmd("send_march", [cell, units, _send_hero and hero_ok, md])
			if r.ok:
				_close_popup(), "PrimaryButton" if md == "attack" else "Button", 72)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		br.add_child(b)
	box.add_child(L("Attacco: chi perde perde tutto, il vincitore perde (forza perdente / forza vincitore)^1,5. Serve per conquistare oasi. Razzia: entrambi perdono in proporzione, nessuno viene annientato.", 18, MUTED, true))

# ======================================================================= schermata Esercito

func _march_title(m: Dictionary) -> String:
	var s: Dictionary = Game.state
	var tg := S.target_at(s, Vector2i(int(m.x), int(m.y)))
	var name := "(%d|%d)" % [int(m.x), int(m.y)]
	if not tg.is_empty():
		if tg.kind == "camp":
			name = "%s %s" % [s.camps[tg.i].name, name]
		else:
			name = ("Cerchio dei druidi " if s.oases[tg.i].druid else "Oasi ") + name
	match m.dir:
		"out": return ("Attacco verso " if m.mode == "attack" else "Razzia verso ") + name
		"back": return "Ritorno da " + name
		_: return "PREDONI IN ARRIVO da " + name

func _screen_army(dyn: Control) -> void:
	var s: Dictionary = Game.state
	var now := Game.now()
	var c := card(dyn)
	c.add_child(L("Truppe al villaggio", 28, GOLD))
	var any := false
	for u in D.UNIT_ORDER:
		var n := int(s.units[u])
		if n <= 0:
			continue
		any = true
		var r := hrow(c)
		r.add_child(icon(u, 44))
		var l := L("%d × %s" % [n, D.UNITS[u]["name"]], 24)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		r.add_child(L("att %d · dif %d" % [int(n * S.unit_att(s, u)), int(n * S.unit_def(s, u))], 20, MUTED))
	if not any:
		c.add_child(L("Nessuna truppa. Costruisci la Caserma (Sala del Consiglio liv. 3) e addestra.", 21, MUTED, true))
	c.add_child(L("Mantenimento: %s grano/h (eroe compreso)" % F.fmt_num(S.upkeep(s) * S.speed(s)), 20, MUTED))
	if S.evading(s, now):
		c.add_child(L("Le truppe sono in evasione: non attaccano e non difendono.", 21, BLUE, true))
	# marce
	var mc := card(dyn)
	mc.add_child(L("Marce", 28, GOLD))
	if s.marches.is_empty():
		mc.add_child(L("Nessuna marcia. Tocca un'oasi o un accampamento sulla Mappa.", 21, MUTED, true))
	for m in s.marches:
		var inc: bool = m.dir == "incoming"
		var r := hrow(mc)
		var l := L(_march_title(m), 21, RED if inc else TEXT, true)
		r.add_child(l)
		countdown(r, float(m.arrive), "", 22, RED if inc else GOLD)
		var det := ""
		if inc:
			det = "%d predoni" % int(m.raiders)
		else:
			det = S._units_text(m.units) + (" + eroe" if m.hero else "")
			if m.dir == "back" and not m.loot.is_empty():
				det += " · bottino " + S._res_text(m.loot)
		mc.add_child(L(det, 19, MUTED, true))
	# evasione
	var ec := card(dyn)
	ec.add_child(L("Evasione delle truppe", 28, GOLD))
	ec.add_child(L("Le truppe (e l'eroe) lasciano il villaggio: non possono attaccare né difendere, ma non subiscono perdite. Il villaggio resta saccheggiabile oltre la capienza della Cantina Nascosta.", 19, MUTED, true))
	if S.evading(s, now):
		countdown(ec, float(s.evasion.until), "Evasione %d ore in corso · rientro tra " % int(s.evasion.hours), 23, BLUE)
		ec.add_child(B("Annulla evasione (la ricarica parte comunque)", func(): Game.cmd("cancel_evasion"), "DangerButton"))
	else:
		for hours in [12, 24, 48]:
			var hh: int = hours
			var row := card(ec, "CardDark")
			var top := hrow(row)
			var tl := L("%d ore" % hh, 26, GOLD)
			top.add_child(tl)
			var cost_txt := ""
			if hh == 12:
				cost_txt = "Gratuita, 1 volta al giorno"
			elif hh == 24:
				cost_txt = "%s grano (24h di mantenimento)" % F.fmt_num(S.evasion_crop_cost(s, 24))
			else:
				cost_txt = "%s grano + 30 Gold · max 2 a settimana" % F.fmt_num(S.evasion_crop_cost(s, 48))
			var cl := L(cost_txt, 19, TEXT, true)
			top.add_child(cl)
			row.add_child(L("Ricarica dopo il rientro: %d ore" % int(D.EVASION[hh]["cooldown_h"]), 18, MUTED))
			var st := S.evasion_status(s, hh, now)
			if not st.ok:
				var cd := float(s.evasion.cd[str(hh)])
				if cd > now:
					countdown(row, cd, "In ricarica: ", 20, RED)
				else:
					row.add_child(L(st.why, 20, RED))
			else:
				var br := hrow(row)
				var b := B("Evadi %d ore" % hh, func(): Game.cmd("start_evasion", [hh, false]), "PrimaryButton", 60)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				br.add_child(b)
				if hh == 48 and S.scroll_index(s) >= 0:
					var b2 := B("Usa Pergamena", func(): Game.cmd("start_evasion", [48, true]), "Button", 60)
					br.add_child(b2)
	# protezione
	var pc := card(dyn, "CardDark")
	if float(s.protection_until) > now:
		countdown(pc, float(s.protection_until), "Protezione principianti: nessun attacco per ", 21, GREEN)
		pc.add_child(L("Finisce prima se attacchi un accampamento di predoni.", 18, MUTED, true))
	else:
		pc.add_child(L("Protezione principianti terminata: i predoni possono razziare il villaggio. Palizzata, Scudieri e Cantina Nascosta sono le tue difese.", 19, MUTED, true))

# ======================================================================= schermata Eroe

func _item_row(parent: Control, it: Dictionary) -> HBoxContainer:
	var r := hrow(parent, 10)
	var ic := icon(it.slot, 48)
	r.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	v.add_child(L(it.name, 23, D.RARITY_COLOR[it.rarity], true))
	var bonus := ""
	match it.slot:
		"weapon": bonus = "+%d attacco" % int(it.bonus)
		"armor": bonus = "+%d difesa" % int(it.bonus)
		"mount": bonus = "+%d%% velocità dell'eroe" % int(D.RARITY_SPEED[it.rarity] * 100)
		"scroll": bonus = "Evasione di 48 ore senza Gold"
	v.add_child(L("%s · %s · %s" % [D.SLOT_NAME[it.slot], it.rarity, bonus], 18, MUTED, true))
	return r

func _screen_hero(dyn: Control) -> void:
	var s: Dictionary = Game.state
	var h: Dictionary = s.hero
	var now := Game.now()
	var c := card(dyn)
	var top := hrow(c, 16)
	top.add_child(icon("hero", 120))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(v)
	v.add_child(L("Eroe di %s" % s.name, 26, GOLD, true))
	v.add_child(L("Livello %d" % int(h.level), 30))
	var need := F.hero_xp_needed(int(h.level))
	v.add_child(L("Esperienza %d / %d" % [int(h.xp), need], 19, MUTED))
	pbar(v, int(h.xp), need, BLUE, 12)
	var hp_l := L("", 19, MUTED)
	v.add_child(hp_l)
	var hp_b := pbar(v, 0, 100, GREEN, 12)
	live(func():
		hp_l.text = "Salute %d%%" % int(Game.state.hero.hp)
		hp_b.value = float(Game.state.hero.hp))
	var stats := hrow(c, 20)
	stats.add_child(L("Attacco %d" % S.hero_att(s), 24))
	stats.add_child(L("Difesa %d" % S.hero_def(s), 24))
	stats.add_child(L("Velocità +%d%%" % int(S.hero_speed_bonus(s) * 100), 24))
	var status := "Al villaggio"
	if float(h.recover_at) > 0.0:
		status = "Caduto in battaglia, in guarigione"
	elif not h.home:
		status = "In marcia"
	elif S.evading(s, now):
		status = "In evasione con le truppe"
	c.add_child(L("Stato: " + status, 21, MUTED))
	if float(h.recover_at) > 0.0:
		countdown(c, float(h.recover_at), "Torna tra ", 21)
	c.add_child(L("+20 attacco e difesa per livello. L'esperienza si guadagna sconfiggendo bestie e predoni.", 18, MUTED, true))
	# equipaggiamento
	var ec := card(dyn)
	ec.add_child(L("Equipaggiamento", 28, GOLD))
	for slot in ["weapon", "armor", "mount"]:
		var it := S.item_by_id(s, int(h.eq[slot]))
		if it.is_empty():
			var r := hrow(ec)
			r.add_child(icon(slot, 48))
			r.add_child(L("%s: vuoto" % D.SLOT_NAME[slot], 22, MUTED))
		else:
			var r := _item_row(ec, it)
			var sl: String = slot
			r.add_child(B("Togli", func():
				S.unequip(Game.state, sl)
				Game.save_game()
				Game.changed.emit(), "Button", 52))
	# inventario
	var ic := card(dyn)
	ic.add_child(L("Inventario", 28, GOLD))
	var n := 0
	for it in s.items:
		if S.is_equipped(s, int(it.id)):
			continue
		n += 1
		var r := _item_row(ic, it)
		var iid := int(it.id)
		var listed := S._listed(s, iid)
		if listed:
			r.add_child(L("All'asta", 20, GOLD))
		elif it.slot != "scroll":
			r.add_child(B("Usa", func():
				var res := S.equip(Game.state, iid)
				Game.toast.emit(res.msg, res.ok)
				Game.save_game()
				Game.changed.emit(), "PrimaryButton", 52))
			r.add_child(B("Vendi", func():
				var band: Array = D.PRICE_BAND[it.rarity]
				_sell_price = int(lerpf(band[0], band[1], 0.3))
				_sell_hours = 24
				_open_popup("Vendi all'asta", _popup_sell.bind(iid)), "Button", 52))
	if n == 0:
		ic.add_child(L("Vuoto. Gli oggetti si trovano nelle oasi (soprattutto quelle dei druidi) o si comprano alla Casa d'Aste.", 20, MUTED, true))
	var pc := card(dyn, "CardDark")
	pc.add_child(L("Regola di equilibrio: l'oggetto migliore vale al massimo il 50% dell'attacco di un eroe di livello 30. Utili all'inizio, mai decisivi in seguito.", 18, MUTED, true))

func _popup_sell(box: VBoxContainer, iid: int) -> void:
	var s: Dictionary = Game.state
	var it := S.item_by_id(s, iid)
	if it.is_empty():
		box.add_child(L("Oggetto non più disponibile.", 22, MUTED))
		return
	_item_row(box, it)
	var band: Array = D.PRICE_BAND[it.rarity]
	box.add_child(L("Fascia di prezzo per la rarità %s: %d-%d Gold" % [it.rarity, int(band[0]), int(band[1])], 21, MUTED, true))
	var r := hrow(box, 6)
	var pl := L("", 30, GOLD)
	pl.custom_minimum_size.x = 120
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var upd := func(): pl.text = "%d" % _sell_price
	for st in [-10, -1]:
		var stv: int = st
		r.add_child(B("%+d" % stv, func():
			_sell_price = clampi(_sell_price + stv, int(band[0]), int(band[1]))
			upd.call(), "Button", 56))
	r.add_child(pl)
	r.add_child(icon("gold", 34))
	for st in [1, 10]:
		var stv: int = st
		r.add_child(B("%+d" % stv, func():
			_sell_price = clampi(_sell_price + stv, int(band[0]), int(band[1]))
			upd.call(), "Button", 56))
	upd.call()
	box.add_child(L("Durata", 21, MUTED))
	var dr := hrow(box)
	for hrs in D.AUCTION_DURATIONS_H:
		var hv: int = hrs
		var b := B("%d ore" % hv, func():
			_sell_hours = hv
			_rebuild_popup(), "PrimaryButton" if hv == _sell_hours else "Button", 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dr.add_child(b)
	var fee := L("", 20, MUTED, true)
	box.add_child(fee)
	live(func(): fee.text = "Se venduto a %d Gold incassi %d: il 10%% di commissione viene bruciato per frenare l'inflazione. Massimo 5 vendite al giorno." % [_sell_price, _sell_price - int(ceil(_sell_price * 0.1))])
	box.add_child(B("Metti all'asta", func():
		var res := Game.cmd("sell", [iid, _sell_price, _sell_hours])
		if res.ok:
			_close_popup(), "PrimaryButton", 72))

# ======================================================================= schermata Asta

func _screen_auction(dyn: Control) -> void:
	var s: Dictionary = Game.state
	if S.blevel(s, "auction") <= 0:
		var c := card(dyn)
		c.add_child(icon("b_auction", 110))
		c.add_child(L("Casa d'Aste non costruita", 28, GOLD))
		c.add_child(L("Qui si comprano e vendono gli oggetti dell'eroe in Gold. Richiede Sala del Consiglio liv. 2.", 22, TEXT, true))
		c.add_child(B("Vai all'edificio", func(): _open_popup("Edificio", _popup_building.bind("auction")), "PrimaryButton"))
		return
	var head := card(dyn, "CardDark")
	head.add_child(L("Offerta minima +5% sull'ultima. Il Gold offerto resta in deposito e torna indietro se vieni superato. Commissione del 10% bruciata a ogni vendita.", 19, MUTED, true))
	var c := card(dyn)
	c.add_child(L("Oggetti in vendita", 28, GOLD))
	var mine := []
	for l in s.auction.listings:
		if l.seller == "player":
			mine.append(l)
			continue
		var box := card(c, "CardDark")
		var r := _item_row(box, l.item)
		var r2 := hrow(box)
		var who := "Nessuna offerta"
		var col := MUTED
		if l.bidder == "player":
			who = "Miglior offerente: TU"
			col = GREEN
		elif l.bidder == "npc":
			who = "Altro offerente"
			col = RED
		var pr := L("%d Gold · %s" % [int(l.price), who], 21, col)
		pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r2.add_child(pr)
		countdown(r2, float(l.ends), "", 21)
		if l.bidder != "player":
			var lid := int(l.id)
			var mb := S.min_bid(l)
			var b := B("Offri %d Gold" % mb, func(): Game.cmd("bid", [lid, mb]), "PrimaryButton", 60)
			box.add_child(b)
			live(func(): b.disabled = int(Game.state.gold) < mb)
	var mc := card(dyn)
	mc.add_child(L("I tuoi oggetti in vendita", 28, GOLD))
	if mine.is_empty():
		mc.add_child(L("Nessuno. Vendi oggetti dall'inventario dell'Eroe.", 21, MUTED, true))
	for l in mine:
		var box := card(mc, "CardDark")
		_item_row(box, l.item)
		var r2 := hrow(box)
		var pl := L("Prezzo base %d Gold · esito alla chiusura" % int(l.price), 20, MUTED)
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r2.add_child(pl)
		countdown(r2, float(l.ends), "", 21)
	var bc := card(dyn, "CardDark")
	bc.add_child(L("Fasce di prezzo", 22, MUTED))
	for rr in D.RARITIES:
		var band: Array = D.PRICE_BAND[rr]
		bc.add_child(L("%s: %d-%d Gold (bonus +%d)" % [rr, int(band[0]), int(band[1]), int(D.RARITY_BONUS[rr])], 20, D.RARITY_COLOR[rr]))

# ======================================================================= schermata Missioni

func _reward_text(res: Dictionary, gold: int) -> String:
	var parts := []
	for r in D.RES:
		if res.has(r):
			parts.append("%s %s" % [D.RES_NAME[r], F.fmt_num(res[r])])
	if gold > 0:
		parts.append("%d Gold" % gold)
	return ", ".join(parts)

func _screen_quests(dyn: Control) -> void:
	var s: Dictionary = Game.state
	var gq := S.guide_quest(s)
	var c := card(dyn)
	c.add_child(L("Missioni guida %d/%d" % [min(int(s.guide) + 1, D.GUIDE_QUESTS.size()), D.GUIDE_QUESTS.size()], 28, GOLD))
	if gq.is_empty():
		c.add_child(L("Hai completato tutte le missioni guida. Ora la valle è tua!", 22, GREEN, true))
	else:
		c.add_child(L(gq.text, 25, TEXT, true))
		var rt := _reward_text(gq.reward, int(gq.gold))
		if gq.has("item"):
			rt += ", Pergamena di fuga"
		c.add_child(L("Ricompensa: " + rt, 19, MUTED, true))
		var done := S.guide_done(s)
		var b := B("Ritira la ricompensa" if done else "In corso…", func(): Game.cmd("claim_guide"), "PrimaryButton", 64)
		b.disabled = not done
		c.add_child(b)
		live(func(): b.disabled = not S.guide_done(Game.state))
	var dc := card(dyn)
	dc.add_child(L("Missioni giornaliere", 28, GOLD))
	dc.add_child(L("Brevi, da 5 minuti. Ricompensa pari a una piccola quota della produzione giornaliera.", 18, MUTED, true))
	for i in s.daily.list.size():
		var e: Dictionary = s.daily.list[i]
		var q := S.daily_def(e.id)
		var box := card(dc, "CardDark")
		box.add_child(L(q.text % int(q.n), 23, MUTED if e.claimed else TEXT, true))
		var prog := mini(S.daily_progress(s, i), int(q.n))
		var r := hrow(box)
		pbar(r, prog, int(q.n), GREEN if prog >= int(q.n) else GOLD, 16)
		r.add_child(L("%d/%d" % [prog, int(q.n)], 20, MUTED))
		box.add_child(L("Ricompensa: " + _reward_text(S.daily_reward(s, i), int(q.gold)), 18, MUTED, true))
		if e.claimed:
			box.add_child(L("Ritirata", 21, GREEN))
		elif prog >= int(q.n):
			var di: int = i
			box.add_child(B("Ritira", func(): Game.cmd("claim_daily", [di]), "PrimaryButton", 60))
	var gc := card(dyn)
	gc.add_child(L("Gold", 28, GOLD))
	gc.add_child(L("Il Gold compra tempo e comodità, mai potenza esclusiva. Si guadagna anche giocando (missioni, vendite all'asta).", 19, MUTED, true))
	var shown := 0
	for g in s.gold_log:
		if shown >= 8:
			break
		shown += 1
		var r := hrow(gc)
		var rl := L(g.reason, 20, TEXT)
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.clip_text = true
		r.add_child(rl)
		r.add_child(L(("%+d" % int(g.amount)), 21, GREEN if int(g.amount) > 0 else RED))

# ======================================================================= Rapporti e Impostazioni

func _popup_reports(box: VBoxContainer) -> void:
	var s: Dictionary = Game.state
	var now := Game.now()
	if s.reports.is_empty():
		box.add_child(L("Nessun rapporto.", 22, MUTED))
	for rep in s.reports:
		var c := card(box, "CardDark")
		var title: String = rep.title
		var col := TEXT
		if title.begins_with("Vittoria") or title.begins_with("Difesa riuscita") or title.begins_with("Oggetto venduto") or title.begins_with("Asta vinta"):
			col = GREEN
		elif title.begins_with("Sconfitta") or title.begins_with("Villaggio razziato") or title.begins_with("Predoni"):
			col = RED
		var h := hrow(c)
		var tl := L(title, 23, col, true)
		h.add_child(tl)
		h.add_child(L(F.fmt_time(now - float(rep.t)) + " fa", 17, MUTED))
		c.add_child(L(rep.text, 19, TEXT if not rep.read else MUTED, true))
	var changed := false
	for rep in s.reports:
		if not rep.read:
			rep.read = true
			changed = true
	if changed:
		Game.save_game()
		_update_top.call_deferred()

func _popup_settings(box: VBoxContainer) -> void:
	var s: Dictionary = Game.state
	var c := card(box)
	c.add_child(L("Partita", 26, GOLD))
	c.add_child(L("Villaggio: %s · Gente: %s" % [s.name, S.faction(s).name], 21, TEXT, true))
	c.add_child(L("Velocità del mondo: x%d" % int(S.speed(s)), 21))
	var c2 := card(box)
	c2.add_child(L("Strumenti del prototipo", 26, GOLD))
	c2.add_child(L("Servono a provare il gioco senza aspettare: nella versione online non esisteranno.", 18, MUTED, true))
	var r := hrow(c2)
	for hrs in [1, 8, 24]:
		var hv: int = hrs
		var b := B("+%d ore" % hv, func():
			Game.skip(hv)
			Game.toast.emit("Avanti di %d ore." % hv, true), "Button", 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(b)
	var subs := float(s.extra_queue_until) > Game.now()
	if subs:
		countdown(c2, float(s.extra_queue_until), "Seconda coda di costruzione attiva per ", 20, GREEN)
	c2.add_child(B("Abbonamento demo: seconda coda per 30 giorni", func():
		S.set_subscription(Game.state, Game.now(), 30)
		Game.save_game()
		Game.toast.emit("Seconda coda di costruzione attiva.", true)
		Game.changed.emit(), "Button", 60))
	c2.add_child(B("Acquisto demo: +100 Gold", func():
		S._gold(Game.state, 100, "Acquisto demo", Game.now())
		Game.save_game()
		Game.toast.emit("+100 Gold (demo, nessun pagamento).", true)
		Game.changed.emit(), "Button", 60))
	var c3 := card(box)
	c3.add_child(L("Nuova partita", 26, GOLD))
	var rb := B("Conferma: cancella il villaggio" if _confirm_reset else "Ricomincia da capo", func():
		if _confirm_reset:
			_confirm_reset = false
			_close_popup()
			Game.reset()
		else:
			_confirm_reset = true
			_rebuild_popup(), "DangerButton", 60)
	c3.add_child(rb)
	box.add_child(L("Valfonda · prototipo 0.1 (Godot 4). Le regole girano sul dispositivo; nella versione online gireranno sul server autoritativo con gli stessi calcoli.", 17, MUTED, true))
