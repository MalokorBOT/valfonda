class_name Sim
## Simulazione autoritativa a valutazione "pigra".
## Ogni cantiere, addestramento, marcia e asta è salvato come orario di inizio e fine;
## lo stato si ricalcola quando viene letto (advance). Nessun conto alla rovescia vive nel client.
## Lo stesso codice potrà girare sul server: lo stato è un Dictionary serializzabile in JSON.

const D := preload("res://scripts/rules/data.gd")
const F := preload("res://scripts/rules/formulas.gd")
const C := preload("res://scripts/rules/combat.gd")

const MAP_R := 10
const HOUR := 3600.0

# ---------------------------------------------------------------- creazione

static func new_state(faction: String, village_name: String, now: float, seed_value: int, speed := 1.0) -> Dictionary:
	var s := {
		"version": 1, "seed": seed_value, "rng_n": 0, "next_id": 1,
		"created": now, "last_update": now, "speed": speed,
		"faction": faction, "name": village_name,
		"res": {"wood": D.START_RES, "clay": D.START_RES, "iron": D.START_RES, "crop": D.START_RES},
		"gold": D.START_GOLD,
		"fields": [], "buildings": {}, "queue": [], "extra_queue_until": 0.0,
		"units": {}, "training": {}, "marches": [],
		"hero": {"level": 1, "xp": 0, "hp": 100.0, "home": true, "recover_at": 0.0, "eq": {"weapon": -1, "armor": -1, "mount": -1}},
		"items": [], "oases": [], "camps": [],
		"protection_until": now + D.BEGINNER_PROTECTION_H * HOUR / speed,
		"next_raid": 0.0,
		"evasion": {"until": 0.0, "hours": 0, "cd": {"12": 0.0, "24": 0.0, "48": 0.0}, "uses48": []},
		"reports": [], "guide": 0,
		"daily": {"day": -1, "list": []},
		"stats": {"built": 0, "trained": 0, "oasis_wins": 0, "camp_wins": 0, "bids": 0, "loot": 0},
		"auction": {"listings": [], "sales_day": -1, "sales": 0},
		"gold_log": [],
	}
	for t in D.FIELD_LAYOUT:
		s.fields.append({"type": t, "level": 0})
	for b in D.BUILDING_ORDER:
		s.buildings[b] = D.BUILDINGS[b]["start"]
	for u in D.UNIT_ORDER:
		s.units[u] = 0
	_gen_map(s)
	s.next_raid = s.protection_until + _randf(s, 10.0, 20.0) * HOUR / speed
	_gold(s, D.START_GOLD, "Dotazione iniziale", now, false)
	add_report(s, now, "Benvenuto a %s" % village_name, "Il villaggio è tuo. Segui le missioni guida per imparare il gioco. Hai %d ore di protezione principianti." % int(D.BEGINNER_PROTECTION_H / speed))
	_refresh_auction(s, now)
	_daily_reset(s, now)
	return s

static func _gen_map(s: Dictionary) -> void:
	var used := {Vector2i.ZERO: true}
	var oasis_res := ["wood", "clay", "iron", "crop", "crop"]
	var camp_names := ["Covo del Corvo", "Forra dei Ladri", "Rupe Rossa", "Bivacco del Lupo", "Torre Mozza", "Guado Nero", "Cava Spenta"]
	for i in 18:
		var p := _free_cell(s, used, 2, MAP_R)
		var d := F.distance(Vector2i.ZERO, p)
		var lvl := clampi(int(d / 2.2) + _randi(s, 0, 1), 1, 5)
		var o := {"x": p.x, "y": p.y, "level": lvl, "res": oasis_res[_randi(s, 0, 4)], "druid": false, "owner": false, "regen_at": 0.0}
		o["pct"] = 0.25 if lvl >= 4 else 0.10
		o["beasts"] = _oasis_full(o)
		s.oases.append(o)
	for i in 2:
		var p := _free_cell(s, used, 6, MAP_R)
		var o := {"x": p.x, "y": p.y, "level": 5, "res": oasis_res[_randi(s, 0, 4)], "druid": true, "owner": false, "regen_at": 0.0, "pct": 0.25}
		o["beasts"] = _oasis_full(o)
		s.oases.append(o)
	for i in 7:
		var p := _free_cell(s, used, 3, MAP_R)
		var lvl := clampi(int(F.distance(Vector2i.ZERO, p) / 2.5), 1, 5)
		var mt := 6 * lvl * lvl + 4
		s.camps.append({"x": p.x, "y": p.y, "name": camp_names[i], "level": lvl, "troops": float(mt), "max": mt,
			"wall": lvl - 1, "loot": 250.0 * lvl, "loot_max": 400.0 * lvl, "last": s.created})

static func _free_cell(s: Dictionary, used: Dictionary, min_d: float, max_r: int) -> Vector2i:
	for attempt in 500:
		var p := Vector2i(_randi(s, -max_r, max_r), _randi(s, -max_r, max_r))
		if used.has(p) or F.distance(Vector2i.ZERO, p) < min_d:
			continue
		used[p] = true
		return p
	return Vector2i(max_r, max_r)

static func _oasis_full(o: Dictionary) -> Dictionary:
	if o.druid:
		return {"5": 2, "druid": 6}
	var counts := {1: 8, 2: 8, 3: 6, 4: 5, 5: 4}
	return {str(o.level): counts[int(o.level)]}

# ---------------------------------------------------------------- casualità deterministica

static func _rng(s: Dictionary) -> RandomNumberGenerator:
	s.rng_n = int(s.rng_n) + 1
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(s.seed), int(s.rng_n)])
	return r

static func _randf(s: Dictionary, a: float, b: float) -> float:
	return _rng(s).randf_range(a, b)

static func _randi(s: Dictionary, a: int, b: int) -> int:
	return _rng(s).randi_range(a, b)

# ---------------------------------------------------------------- letture

static func speed(s: Dictionary) -> float:
	return float(s.speed)

static func faction(s: Dictionary) -> Dictionary:
	return D.FACTIONS[s.faction]

static func blevel(s: Dictionary, id: String) -> int:
	return int(s.buildings.get(id, 0))

static func caps(s: Dictionary) -> Dictionary:
	var store := F.storage_capacity(blevel(s, "store"))
	return {"wood": store, "clay": store, "iron": store, "crop": F.storage_capacity(blevel(s, "granary"))}

static func upkeep(s: Dictionary) -> float:
	var u := D.HERO_UPKEEP
	for k in s.units:
		u += int(s.units[k]) * D.UNITS[k]["upkeep"]
	for m in s.marches:
		if m.has("units"):
			for k in m.units:
				u += int(m.units[k]) * D.UNITS[k]["upkeep"]
	return u

static func oasis_bonus(s: Dictionary, r: String) -> float:
	var b := 0.0
	for o in s.oases:
		if o.owner and o.res == r:
			b += float(o.pct)
	return b

## Produzione oraria per risorsa (grano al netto del mantenimento), già moltiplicata per la velocità.
static func rates(s: Dictionary) -> Dictionary:
	var out := {"wood": 0.0, "clay": 0.0, "iron": 0.0, "crop": 0.0}
	for f in s.fields:
		out[f.type] += F.field_production(int(f.level))
	for r in D.RES:
		out[r] = (out[r] + D.VILLAGE_BASE_PRODUCTION) * (1.0 + oasis_bonus(s, r)) * speed(s)
	out["crop_gross"] = out.crop
	out["upkeep"] = upkeep(s) * speed(s)
	out.crop -= out.upkeep
	return out

static func queue_slots(s: Dictionary, now: float) -> int:
	return 2 if float(s.extra_queue_until) > now else 1

static func evading(s: Dictionary, now: float) -> bool:
	return float(s.evasion.until) > now

static func hero_available(s: Dictionary) -> bool:
	return s.hero.home and float(s.hero.recover_at) <= 0.0

static func hero_att(s: Dictionary) -> int:
	return F.hero_stat(int(s.hero.level)) + _eq_bonus(s, "weapon")

static func hero_def(s: Dictionary) -> int:
	return F.hero_stat(int(s.hero.level)) + _eq_bonus(s, "armor")

static func hero_speed_bonus(s: Dictionary) -> float:
	var it := item_by_id(s, int(s.hero.eq.mount))
	return D.RARITY_SPEED[it.rarity] if not it.is_empty() else 0.0

static func _eq_bonus(s: Dictionary, slot: String) -> int:
	var it := item_by_id(s, int(s.hero.eq[slot]))
	return int(it.bonus) if not it.is_empty() else 0

static func item_by_id(s: Dictionary, id: int) -> Dictionary:
	if id < 0:
		return {}
	for it in s.items:
		if int(it.id) == id:
			return it
	return {}

static func unit_att(s: Dictionary, u: String) -> float:
	var b := F.forge_bonus(blevel(s, "forge"))
	if D.UNITS[u]["infantry"]:
		b += faction(s)["inf_att"]
	return D.UNITS[u]["att"] * (1.0 + b)

static func unit_def(s: Dictionary, u: String) -> float:
	return D.UNITS[u]["def"] * (1.0 + F.forge_bonus(blevel(s, "forge")) + faction(s)["def"])

static func power(s: Dictionary) -> int:
	var p := 0.0
	for f in s.fields:
		p += int(f.level) * 5
	for b in s.buildings:
		p += int(s.buildings[b]) * 8
	for u in s.units:
		p += int(s.units[u]) * (D.UNITS[u]["att"] + D.UNITS[u]["def"]) / 10.0
	p += int(s.hero.level) * 10
	return int(p)

static func pending_level(s: Dictionary, kind: String, target) -> int:
	var lvl: int = int(s.fields[int(target)].level) if kind == "field" else blevel(s, str(target))
	for q in s.queue:
		if q.kind == kind and str(q.target) == str(target):
			lvl = max(lvl, int(q.level))
	return lvl

static func can_afford(s: Dictionary, cost: Dictionary) -> bool:
	for r in cost:
		if float(s.res[r]) + 0.0001 < float(cost[r]):
			return false
	return true

static func requirements_met(s: Dictionary, id: String) -> bool:
	var req: Dictionary = D.BUILDINGS[id]["req"]
	for k in req:
		if blevel(s, k) < int(req[k]):
			return false
	return true

static func day_of(t: float) -> int:
	return int(floor(t / 86400.0))

# ---------------------------------------------------------------- tempo

static func advance(s: Dictionary, now: float) -> void:
	for guard in 20000:
		var ev := _next_event(s, now)
		if ev.is_empty():
			break
		_accrue(s, ev.t)
		_apply(s, ev)
	_accrue(s, now)
	_daily_reset(s, now)
	_refresh_auction(s, now)

static func _accrue(s: Dictionary, t: float) -> void:
	var last := float(s.last_update)
	if t <= last:
		return
	var dt_h := (t - last) / HOUR
	var r := rates(s)
	var cp := caps(s)
	for k in D.RES:
		s.res[k] = clampf(float(s.res[k]) + r[k] * dt_h, 0.0, max(cp[k], float(s.res[k]) if r[k] <= 0 else 0.0))
	var h: Dictionary = s.hero
	if float(h.recover_at) <= 0.0 and float(h.hp) < 100.0:
		h.hp = min(100.0, float(h.hp) + dt_h * 8.0 * (1.0 + 0.1 * blevel(s, "hero")) * speed(s))
	s.last_update = t

static func _next_event(s: Dictionary, now: float) -> Dictionary:
	var best := {}
	for i in s.queue.size():
		_consider(best, float(s.queue[i].end), "build", i, now)
	for b in s.training:
		if s.training[b].size() > 0:
			_consider(best, float(s.training[b][0].next), "train", b, now)
	for i in s.marches.size():
		_consider(best, float(s.marches[i].arrive), "march", i, now)
	for i in s.oases.size():
		if float(s.oases[i].regen_at) > 0.0:
			_consider(best, float(s.oases[i].regen_at), "regen", i, now)
	for i in s.auction.listings.size():
		_consider(best, float(s.auction.listings[i].ends), "auction", i, now)
	if float(s.evasion.until) > 0.0:
		_consider(best, float(s.evasion.until), "evasion_end", 0, now)
	if float(s.hero.recover_at) > 0.0:
		_consider(best, float(s.hero.recover_at), "hero_back", 0, now)
	if float(s.next_raid) > 0.0:
		_consider(best, float(s.next_raid), "bot_raid", 0, now)
	return best

static func _consider(best: Dictionary, t: float, kind: String, ref, now: float) -> void:
	if t <= now and (best.is_empty() or t < float(best.t)):
		best["t"] = t
		best["kind"] = kind
		best["ref"] = ref

static func _apply(s: Dictionary, ev: Dictionary) -> void:
	var t: float = ev.t
	match ev.kind:
		"build":
			var q: Dictionary = s.queue[ev.ref]
			s.queue.remove_at(ev.ref)
			if q.kind == "field":
				s.fields[int(q.target)].level = int(q.level)
			else:
				s.buildings[q.target] = int(q.level)
			s.stats.built = int(s.stats.built) + 1
		"train":
			var arr: Array = s.training[ev.ref]
			var b: Dictionary = arr[0]
			s.units[b.unit] = int(s.units[b.unit]) + 1
			s.stats.trained = int(s.stats.trained) + 1
			b.left = int(b.left) - 1
			if int(b.left) <= 0:
				arr.remove_at(0)
				if arr.size() > 0:
					arr[0].next = t + float(arr[0].per)
			else:
				b.next = t + float(b.per)
		"march":
			var m: Dictionary = s.marches[ev.ref]
			s.marches.remove_at(ev.ref)
			_resolve_march(s, m, t)
		"regen":
			var o: Dictionary = s.oases[ev.ref]
			o.regen_at = 0.0
			if not o.owner:
				o.beasts = _oasis_full(o)
		"auction":
			var l: Dictionary = s.auction.listings[ev.ref]
			s.auction.listings.remove_at(ev.ref)
			_close_listing(s, l, t)
		"evasion_end":
			_end_evasion(s, t)
		"hero_back":
			s.hero.recover_at = 0.0
			s.hero.hp = 30.0
			s.hero.home = true
			add_report(s, t, "L'eroe è guarito", "L'eroe è tornato al villaggio con il 30% di salute.")
		"bot_raid":
			_spawn_bot_raid(s, t)

# ---------------------------------------------------------------- cantieri

static func upgrade(s: Dictionary, kind: String, target, now: float) -> Dictionary:
	if s.queue.size() >= queue_slots(s, now):
		return _err("Cantiere occupato. Una seconda coda si sblocca con l'abbonamento.")
	if kind == "building" and not requirements_met(s, str(target)):
		return _err("Requisiti non soddisfatti.")
	var lvl := pending_level(s, kind, target) + 1
	var cost: Dictionary
	var dur: float
	var council := blevel(s, "council")
	if kind == "field":
		cost = F.field_cost(s.fields[int(target)].type, lvl)
		dur = F.build_time(lvl, council)
	else:
		cost = F.building_cost(str(target), lvl)
		dur = F.building_time(str(target), lvl, council)
	if not can_afford(s, cost):
		return _err("Risorse insufficienti.")
	_pay(s, cost)
	s.queue.append({"kind": kind, "target": target, "level": lvl, "start": now, "end": now + dur / speed(s), "cost": cost, "sped": false})
	return _ok("Cantiere avviato: livello %d." % lvl)

static func cancel_build(s: Dictionary, qi: int, now: float) -> Dictionary:
	if qi < 0 or qi >= s.queue.size():
		return _err("Cantiere inesistente.")
	var q: Dictionary = s.queue[qi]
	s.queue.remove_at(qi)
	var cp := caps(s)
	for r in q.cost:
		s.res[r] = min(cp[r], float(s.res[r]) + float(q.cost[r]) * D.CANCEL_REFUND)
	return _ok("Cantiere annullato: restituito l'80% delle risorse.")

static func speedup_cost(q: Dictionary, now: float) -> int:
	return F.speedup_gold(float(q.end) - now)

static func speedup(s: Dictionary, qi: int, now: float) -> Dictionary:
	if qi < 0 or qi >= s.queue.size():
		return _err("Cantiere inesistente.")
	var q: Dictionary = s.queue[qi]
	if q.sped:
		return _err("Già accelerato: il Gold taglia al massimo metà del tempo residuo.")
	var g := speedup_cost(q, now)
	if int(s.gold) < g:
		return _err("Gold insufficiente.")
	_gold(s, -g, "Accelerazione cantiere", now)
	q.end = now + (float(q.end) - now) * (1.0 - D.SPEEDUP_MAX_SHARE)
	q.sped = true
	return _ok("Tempo residuo dimezzato per %d Gold." % g)

static func set_subscription(s: Dictionary, now: float, days: float) -> void:
	s.extra_queue_until = max(float(s.extra_queue_until), now) + days * 86400.0

# ---------------------------------------------------------------- truppe

static func max_trainable(s: Dictionary, u: String) -> int:
	var cost := F.unit_cost(u, faction(s)["cost"])
	var n := 99999
	for r in cost:
		if int(cost[r]) > 0:
			n = min(n, int(float(s.res[r]) / float(cost[r])))
	return n

static func train(s: Dictionary, u: String, n: int, now: float) -> Dictionary:
	var b: String = D.UNITS[u]["building"]
	if blevel(s, b) <= 0:
		return _err("Serve: %s." % D.BUILDINGS[b]["name"])
	if n <= 0:
		return _err("Quantità non valida.")
	var cost := F.scale_cost(F.unit_cost(u, faction(s)["cost"]), n)
	if not can_afford(s, cost):
		return _err("Risorse insufficienti.")
	_pay(s, cost)
	var per := F.training_time(u, blevel(s, b)) / speed(s)
	if not s.training.has(b):
		s.training[b] = []
	var arr: Array = s.training[b]
	var batch := {"unit": u, "left": n, "total": n, "per": per, "next": now + per}
	if arr.size() > 0:
		batch.next = 0.0  # parte quando finisce il lotto precedente
	arr.append(batch)
	return _ok("Addestramento di %d %s avviato." % [n, D.UNITS[u]["name"]])

static func training_end(s: Dictionary, b: String) -> float:
	if not s.training.has(b) or s.training[b].size() == 0:
		return 0.0
	var arr: Array = s.training[b]
	var t := float(arr[0].next) + float(arr[0].per) * (int(arr[0].left) - 1)
	for i in range(1, arr.size()):
		t += float(arr[i].per) * int(arr[i].left)
	return t

# ---------------------------------------------------------------- marce e combattimento

static func march_speed(s: Dictionary, units: Dictionary, hero: bool) -> float:
	var v := 999.0
	for u in units:
		if int(units[u]) > 0:
			v = min(v, float(D.UNITS[u]["speed"]))
	if hero:
		v = min(v, D.HERO_SPEED * (1.0 + hero_speed_bonus(s)))
	if v >= 999.0:
		v = 6.0
	return v * (1.0 + faction(s)["speed"]) * speed(s)

static func travel_time(s: Dictionary, target: Vector2i, units: Dictionary, hero: bool) -> float:
	return F.distance(Vector2i.ZERO, target) / march_speed(s, units, hero) * HOUR

static func target_at(s: Dictionary, p: Vector2i) -> Dictionary:
	for i in s.oases.size():
		if int(s.oases[i].x) == p.x and int(s.oases[i].y) == p.y:
			return {"kind": "oasis", "i": i}
	for i in s.camps.size():
		if int(s.camps[i].x) == p.x and int(s.camps[i].y) == p.y:
			return {"kind": "camp", "i": i}
	return {}

static func send_march(s: Dictionary, target: Vector2i, units: Dictionary, hero: bool, mode: String, now: float) -> Dictionary:
	if evading(s, now):
		return _err("Le truppe sono in evasione: non possono attaccare.")
	var tg := target_at(s, target)
	if tg.is_empty():
		return _err("Nessun bersaglio.")
	var total := 0
	var send := {}
	for u in units:
		var n := int(units[u])
		if n < 0 or n > int(s.units.get(u, 0)):
			return _err("Truppe insufficienti.")
		if n > 0:
			send[u] = n
			total += n
	if hero:
		if not hero_available(s):
			return _err("L'eroe non è disponibile.")
		if float(s.hero.hp) < 20.0:
			return _err("L'eroe è troppo ferito (serve almeno il 20% di salute).")
	if total == 0 and not hero:
		return _err("Seleziona almeno un'unità.")
	for u in send:
		s.units[u] = int(s.units[u]) - int(send[u])
	if hero:
		s.hero.home = false
	var tt := travel_time(s, target, send, hero)
	s.marches.append({"id": _id(s), "dir": "out", "mode": mode, "x": target.x, "y": target.y, "kind": tg.kind,
		"units": send, "hero": hero, "depart": now, "arrive": now + tt, "loot": {}})
	if tg.kind == "camp" and float(s.protection_until) > now:
		s.protection_until = now
		add_report(s, now, "Protezione terminata", "Hai attaccato dei predoni: la tua protezione principianti è finita.")
		s.next_raid = now + _randf(s, 6.0, 12.0) * HOUR / speed(s)
	return _ok("Marcia partita, arrivo tra %s." % F.fmt_time(tt))

static func _camp_refresh(s: Dictionary, c: Dictionary, t: float) -> void:
	var dt_h: float = max(0.0, (t - float(c.last)) / HOUR) * speed(s)
	c.troops = min(float(c.max), float(c.troops) + dt_h * int(c.level) * 1.5)
	c.loot = min(float(c.loot_max), float(c.loot) + dt_h * 60.0 * int(c.level))
	c.last = t

static func camp_view(s: Dictionary, i: int, now: float) -> Dictionary:
	var c: Dictionary = s.camps[i].duplicate()
	_camp_refresh(s, c, now)
	return c

static func _carry(s: Dictionary, units: Dictionary) -> int:
	var c := 0.0
	for u in units:
		c += int(units[u]) * D.UNITS[u]["carry"]
	return int(c * (1.0 + faction(s)["carry"]))

static func _resolve_march(s: Dictionary, m: Dictionary, t: float) -> void:
	if m.dir == "back":
		for u in m.units:
			s.units[u] = int(s.units.get(u, 0)) + int(m.units[u])
		if m.hero:
			s.hero.home = true
		var got := 0
		var cp := caps(s)
		for r in m.loot:
			s.res[r] = min(cp[r], float(s.res[r]) + float(m.loot[r]))
			got += int(m.loot[r])
		s.stats.loot = int(s.stats.loot) + got
		return
	if m.dir == "incoming":
		_resolve_incoming(s, m, t)
		return
	var att_groups := []
	for u in m.units:
		att_groups.append({"n": int(m.units[u]), "att": unit_att(s, u), "def": unit_def(s, u)})
	if m.hero:
		att_groups.append({"n": 1, "att": hero_att(s), "def": hero_def(s)})
	var a := C.attack_strength(att_groups)
	var d := 0.0
	var target_name := ""
	var o: Dictionary = {}
	var camp: Dictionary = {}
	var enemy := {}
	if m.kind == "oasis":
		o = s.oases[target_at(s, Vector2i(int(m.x), int(m.y))).i]
		target_name = ("Cerchio dei druidi" if o.druid else "Oasi") + " (%d|%d)" % [int(o.x), int(o.y)]
		var g := []
		for k in o.beasts:
			var st: Dictionary = D.DRUID if k == "druid" else D.BEASTS[int(k)]
			g.append({"n": int(o.beasts[k]), "def": st.def})
			enemy[k] = int(o.beasts[k])
		d = C.defense_strength(g)
	else:
		camp = s.camps[target_at(s, Vector2i(int(m.x), int(m.y))).i]
		_camp_refresh(s, camp, t)
		target_name = "%s (%d|%d)" % [camp.name, int(camp.x), int(camp.y)]
		var rams := int(m.units.get("ram", 0))
		var wall_b: float = max(0.0, F.wall_bonus(int(camp.wall)) - rams * D.RAM_WALL_REDUCTION)
		enemy["raider"] = int(floor(float(camp.troops)))
		d = C.defense_strength([{"n": enemy.raider, "def": D.RAIDER.def}], 10.0 * int(camp.level), wall_b)
	var res := C.resolve(a, d, m.mode)
	var lost := C.apply_losses(m.units, res.att_loss)
	var killed := {}
	var xp := 0.0
	if m.kind == "oasis":
		killed = C.apply_losses(o.beasts, res.def_loss)
		for k in killed:
			var st: Dictionary = D.DRUID if k == "druid" else D.BEASTS[int(k)]
			xp += int(killed[k]) * (st.att + st.def) / 4.0
		var left := 0
		for k in o.beasts:
			left += int(o.beasts[k])
		if left < _sum(_oasis_full(o)) and float(o.regen_at) <= 0.0 and not o.owner:
			o.regen_at = t + _randf(s, D.OASIS_REGEN_MIN_H, D.OASIS_REGEN_MAX_H) * HOUR / speed(s)
	else:
		var before := float(camp.troops)
		camp.troops = max(0.0, before - ceil(before * res.def_loss - 0.0001)) if res.def_loss < 1.0 else 0.0
		killed["raider"] = int(before - float(camp.troops))
		xp += int(killed.raider) * (D.RAIDER.att + D.RAIDER.def) / 4.0
	# eroe
	var hero_line := ""
	if m.hero:
		var hl: float = res.att_loss
		s.hero.hp = float(s.hero.hp) - hl * 100.0
		hero_line = "\nEroe: +%d esperienza, salute %d%%." % [int(xp), int(max(0.0, float(s.hero.hp)))]
		if float(s.hero.hp) <= 0.0:
			s.hero.hp = 0.0
			m.hero = false
			s.hero.recover_at = t + D.HERO_RECOVERY_H * HOUR / speed(s)
			hero_line += " L'eroe è caduto e tornerà guarito tra %s." % F.fmt_time(D.HERO_RECOVERY_H * HOUR / speed(s))
		_hero_xp(s, xp, t)
	# bottino
	var survivors := _sum(m.units)
	var loot := {}
	var won: bool = res.attacker_wins or (m.mode == "raid" and res.success > 0.5)
	if survivors > 0 and res.success > 0.0:
		var cap := _carry(s, m.units)
		if m.hero and cap == 0:
			cap = 0
		var pool := {}
		if m.kind == "oasis":
			var p: float = 120.0 * pow(int(o.level), 1.5) * res.def_loss * (2.0 if o.druid else 1.0)
			for r in D.RES:
				pool[r] = p
		else:
			for r in D.RES:
				pool[r] = float(camp.loot) / 4.0 * res.success
		var total_pool := 0.0
		for r in pool:
			total_pool += pool[r]
		var k: float = min(1.0, cap / max(total_pool, 1.0))
		for r in pool:
			loot[r] = int(pool[r] * k)
		if m.kind == "camp":
			var taken := 0.0
			for r in loot:
				taken += loot[r]
			camp.loot = max(0.0, float(camp.loot) - taken)
	m.loot = loot
	var extra := ""
	if won:
		if m.kind == "oasis":
			s.stats.oasis_wins = int(s.stats.oasis_wins) + 1
			var chance := 0.5 if o.druid else 0.05 + 0.03 * int(o.level)
			if _randf(s, 0.0, 1.0) < chance:
				var it := _roll_item(s, D.DROP_TABLE_DRUID if o.druid else D.DROP_TABLE_OASIS)
				s.items.append(it)
				extra += "\nOggetto trovato: %s (%s)!" % [it.name, it.rarity]
			if m.hero and res.attacker_wins and not o.owner and _sum(o.beasts) == 0 and m.mode == "attack":
				if owned_oases(s) < oases_allowed(s):
					o.owner = true
					o.regen_at = 0.0
					extra += "\nOasi conquistata: +%d%% %s." % [int(float(o.pct) * 100), D.RES_NAME[o.res]]
				else:
					extra += "\nNon puoi conquistare altre oasi (Dimora dell'Eroe: 1 oasi ogni 5 livelli, max 3)."
		else:
			s.stats.camp_wins = int(s.stats.camp_wins) + 1
	var txt := "Bersaglio: %s\nModalità: %s\nAttacco %d contro difesa %d.\n" % [target_name, "attacco" if m.mode == "attack" else "razzia", int(a), int(d)]
	txt += "Perdite tue: %s\nPerdite nemiche: %s" % [_units_text(lost), _enemy_text(killed)]
	if not loot.is_empty():
		txt += "\nBottino: %s" % _res_text(loot)
	txt += hero_line + extra
	add_report(s, t, ("Vittoria" if won else "Sconfitta") + " - " + target_name, txt)
	if survivors > 0 or m.hero:
		var tt := travel_time(s, Vector2i(int(m.x), int(m.y)), m.units, m.hero)
		s.marches.append({"id": _id(s), "dir": "back", "mode": m.mode, "x": m.x, "y": m.y, "kind": m.kind,
			"units": m.units, "hero": m.hero, "depart": t, "arrive": t + tt, "loot": loot})

static func owned_oases(s: Dictionary) -> int:
	var n := 0
	for o in s.oases:
		if o.owner:
			n += 1
	return n

static func oases_allowed(s: Dictionary) -> int:
	var h := blevel(s, "hero")
	if h <= 0:
		return 0
	return min(D.MAX_OASES, 1 + h / 5)

static func _hero_xp(s: Dictionary, xp: float, t: float) -> void:
	var h: Dictionary = s.hero
	h.xp = int(h.xp) + int(xp)
	while int(h.xp) >= F.hero_xp_needed(int(h.level)):
		h.xp = int(h.xp) - F.hero_xp_needed(int(h.level))
		h.level = int(h.level) + 1
		add_report(s, t, "L'eroe sale di livello", "L'eroe ha raggiunto il livello %d: attacco e difesa base %d." % [int(h.level), F.hero_stat(int(h.level))])

static func _spawn_bot_raid(s: Dictionary, t: float) -> void:
	s.next_raid = t + _randf(s, 10.0, 20.0) * HOUR / speed(s)
	if float(s.protection_until) > t:
		s.next_raid = float(s.protection_until) + _randf(s, 2.0, 8.0) * HOUR / speed(s)
		return
	var best := -1
	var bd := 1e9
	for i in s.camps.size():
		var c: Dictionary = s.camps[i]
		_camp_refresh(s, c, t)
		var dd := F.distance(Vector2i.ZERO, Vector2i(int(c.x), int(c.y)))
		if float(c.troops) >= 3.0 and dd < bd:
			bd = dd
			best = i
	if best < 0:
		return
	var camp: Dictionary = s.camps[best]
	var days := (t - float(s.created)) / 86400.0 * speed(s)
	var n := int(clampf(power(s) / 12.0 * _randf(s, 0.4, 0.9) + days, 3.0, float(camp.troops)))
	camp.troops = float(camp.troops) - n
	var arrive := t + bd / (6.0 * speed(s)) * HOUR
	s.marches.append({"id": _id(s), "dir": "incoming", "mode": "raid", "x": camp.x, "y": camp.y, "kind": "camp",
		"raiders": n, "camp": best, "depart": t, "arrive": arrive, "loot": {}})
	add_report(s, t, "Predoni in arrivo!", "%d predoni da %s arriveranno tra %s. Rinforza le difese o fai evadere le truppe." % [n, camp.name, F.fmt_time(arrive - t)])

static func _resolve_incoming(s: Dictionary, m: Dictionary, t: float) -> void:
	var n := int(m.raiders)
	var a := C.attack_strength([{"n": n, "att": D.RAIDER.att}])
	var ev := evading(s, t)
	var groups := []
	var home := {}
	if not ev:
		for u in s.units:
			if int(s.units[u]) > 0:
				home[u] = int(s.units[u])
				groups.append({"n": int(s.units[u]), "def": unit_def(s, u)})
		if hero_available(s):
			groups.append({"n": 1, "def": hero_def(s)})
	var fac := faction(s)
	var d := C.defense_strength(groups, 20.0 * (1 + blevel(s, "council")), F.wall_bonus(blevel(s, "wall"), fac.wall))
	var res := C.resolve(a, d, "raid")
	var lost := {}
	if not ev:
		lost = C.apply_losses(s.units, res.def_loss)
		if hero_available(s):
			s.hero.hp = max(1.0, float(s.hero.hp) - res.def_loss * 60.0)
	var survivors := n - int(ceil(n * res.att_loss - 0.0001))
	var hidden := F.cellar_protection(blevel(s, "cellar"))
	var cap: float = survivors * D.RAIDER.carry
	var avail := {}
	var tot := 0.0
	for r in D.RES:
		avail[r] = max(0.0, float(s.res[r]) - hidden) * res.success
		tot += avail[r]
	var k: float = min(1.0, cap / max(tot, 1.0))
	var stolen := {}
	for r in D.RES:
		stolen[r] = int(avail[r] * k)
		s.res[r] = float(s.res[r]) - stolen[r]
	if int(m.camp) >= 0 and int(m.camp) < s.camps.size():
		var c: Dictionary = s.camps[int(m.camp)]
		c.troops = min(float(c.max), float(c.troops) + survivors)
		c.loot = min(float(c.loot_max), float(c.loot) + tot * k)
	var txt := "%d predoni hanno razziato il villaggio.\nAttacco %d contro difesa %d.\n" % [n, int(a), int(d)]
	if ev:
		txt += "Le truppe erano in evasione: nessuna perdita, ma il villaggio era indifeso.\n"
	txt += "Perdite tue: %s\nPredoni caduti: %d\nRubato: %s\nLa Cantina Nascosta ha protetto %d per risorsa." % [_units_text(lost), n - survivors, _res_text(stolen), int(hidden)]
	add_report(s, t, ("Difesa riuscita" if res.success < 0.5 else "Villaggio razziato"), txt)

# ---------------------------------------------------------------- evasione delle truppe

static func evasion_status(s: Dictionary, hours: int, now: float) -> Dictionary:
	var key := str(hours)
	var cd := float(s.evasion.cd[key])
	if evading(s, now):
		return {"ok": false, "why": "Evasione già in corso."}
	if cd > now:
		return {"ok": false, "why": "In ricarica: %s." % F.fmt_time(cd - now)}
	if hours == 48:
		var recent := 0
		for u in s.evasion.uses48:
			if now - float(u) < 7.0 * 86400.0 / speed(s):
				recent += 1
		if recent >= int(D.EVASION[48]["max_per_week"]):
			return {"ok": false, "why": "Massimo 2 volte a settimana."}
	return {"ok": true, "why": ""}

static func evasion_crop_cost(s: Dictionary, hours: int) -> int:
	if hours == 12:
		return 0
	return int(ceil(upkeep(s) * 24.0 * (2.0 if hours == 48 else 1.0)))

static func scroll_index(s: Dictionary) -> int:
	for i in s.items.size():
		if s.items[i].slot == "scroll":
			return i
	return -1

static func start_evasion(s: Dictionary, hours: int, use_scroll: bool, now: float) -> Dictionary:
	var st := evasion_status(s, hours, now)
	if not st.ok:
		return _err(st.why)
	var crop := evasion_crop_cost(s, hours)
	if hours == 48 and use_scroll:
		var si := scroll_index(s)
		if si < 0:
			return _err("Non hai Pergamene di fuga.")
		s.items.remove_at(si)
	else:
		if float(s.res.crop) < crop:
			return _err("Grano insufficiente (%d)." % crop)
		if hours == 48:
			if int(s.gold) < int(D.EVASION[48]["gold"]):
				return _err("Servono 30 Gold.")
			_gold(s, -int(D.EVASION[48]["gold"]), "Evasione 48 ore", now)
		s.res.crop = float(s.res.crop) - crop
	if hours == 48:
		s.evasion.uses48.append(now)
	s.evasion.until = now + hours * HOUR / speed(s)
	s.evasion.hours = hours
	return _ok("Le truppe sono in evasione per %d ore." % hours)

static func cancel_evasion(s: Dictionary, now: float) -> Dictionary:
	if not evading(s, now):
		return _err("Nessuna evasione in corso.")
	_end_evasion(s, now)
	return _ok("Evasione annullata. Il tempo di ricarica parte comunque.")

static func _end_evasion(s: Dictionary, t: float) -> void:
	var h := int(s.evasion.hours)
	s.evasion.until = 0.0
	if h > 0:
		s.evasion.cd[str(h)] = t + float(D.EVASION[h]["cooldown_h"]) * HOUR / speed(s)
	s.evasion.hours = 0

# ---------------------------------------------------------------- eroe e oggetti

static func _roll_item(s: Dictionary, table: Dictionary) -> Dictionary:
	var x := _randf(s, 0.0, 1.0)
	var acc := 0.0
	var rarity := "comune"
	for r in D.RARITIES:
		acc += float(table[r])
		if x < acc:
			rarity = r
			break
	var slots := ["weapon", "armor", "mount"]
	return make_item(s, slots[_randi(s, 0, 2)], rarity)

static func make_item(s: Dictionary, slot: String, rarity: String) -> Dictionary:
	if slot == "scroll":
		return {"id": _id(s), "slot": "scroll", "rarity": "raro", "name": "Pergamena di fuga", "bonus": 0}
	return {"id": _id(s), "slot": slot, "rarity": rarity, "name": D.ITEM_NAMES[slot][rarity], "bonus": D.RARITY_BONUS[rarity]}

static func equip(s: Dictionary, id: int) -> Dictionary:
	var it := item_by_id(s, id)
	if it.is_empty() or it.slot == "scroll":
		return _err("Oggetto non equipaggiabile.")
	if _listed(s, id):
		return _err("L'oggetto è all'asta.")
	s.hero.eq[it.slot] = id
	return _ok("%s equipaggiato." % it.name)

static func unequip(s: Dictionary, slot: String) -> void:
	s.hero.eq[slot] = -1

static func is_equipped(s: Dictionary, id: int) -> bool:
	for k in s.hero.eq:
		if int(s.hero.eq[k]) == id:
			return true
	return false

# ---------------------------------------------------------------- asta (prototipo: offerenti simulati)

static func _listed(s: Dictionary, id: int) -> bool:
	for l in s.auction.listings:
		if l.seller == "player" and int(l.item.id) == id:
			return true
	return false

static func _refresh_auction(s: Dictionary, now: float) -> void:
	var npc := 0
	for l in s.auction.listings:
		if l.seller == "npc":
			npc += 1
	while npc < 6:
		var it := _roll_item(s, {"comune": 0.55, "raro": 0.30, "epico": 0.13, "leggendario": 0.02})
		it.id = -int(it.id)  # gli oggetti in vendita dagli NPC non sono ancora del giocatore
		var band: Array = D.PRICE_BAND[it.rarity]
		var base := int(round(lerpf(band[0], band[1], _randf(s, 0.0, 0.5))))
		var npc_max := int(round(min(float(band[1]), base * _randf(s, 1.0, 1.7))))
		var has_bid := _randf(s, 0.0, 1.0) < 0.4
		s.auction.listings.append({"id": _id(s), "item": it, "seller": "npc", "price": base, "base": base,
			"bidder": "npc" if has_bid else "", "npc_max": npc_max, "player_bid": 0,
			"ends": now + _randf(s, 0.5, 8.0) * HOUR / speed(s)})
		npc += 1

static func min_bid(l: Dictionary) -> int:
	if l.bidder == "":
		return int(l.price)
	return int(ceil(float(l.price) * (1.0 + D.AUCTION_MIN_RAISE)))

static func bid(s: Dictionary, lid: int, amount: int, now: float) -> Dictionary:
	var l := _listing(s, lid)
	if l.is_empty():
		return _err("Asta chiusa.")
	if l.seller == "player":
		return _err("Non puoi offrire sui tuoi oggetti.")
	if blevel(s, "auction") <= 0:
		return _err("Costruisci la Casa d'Aste.")
	if l.bidder == "player":
		return _err("Sei già il miglior offerente.")
	var mn := min_bid(l)
	var band: Array = D.PRICE_BAND[l.item.rarity]
	if amount < mn:
		return _err("L'offerta minima è %d Gold (+5%%)." % mn)
	if amount > int(band[1]):
		return _err("Il prezzo massimo per la rarità %s è %d Gold." % [l.item.rarity, int(band[1])])
	if int(s.gold) < amount:
		return _err("Gold insufficiente.")
	_gold(s, -amount, "Offerta all'asta (in deposito)", now)
	s.stats.bids = int(s.stats.bids) + 1
	l.price = amount
	l.bidder = "player"
	l.player_bid = amount
	var counter := int(ceil(amount * (1.0 + D.AUCTION_MIN_RAISE)))
	if int(l.npc_max) >= counter:
		_gold(s, amount, "Offerta superata: rimborso", now)
		l.price = counter
		l.bidder = "npc"
		l.player_bid = 0
		return _ok("Un altro offerente ha rilanciato a %d Gold. Il tuo Gold è stato rimborsato." % counter)
	return _ok("Sei il miglior offerente con %d Gold." % amount)

static func sell(s: Dictionary, id: int, price: int, hours: int, now: float) -> Dictionary:
	var it := item_by_id(s, id)
	if it.is_empty() or it.slot == "scroll":
		return _err("Oggetto non vendibile.")
	if blevel(s, "auction") <= 0:
		return _err("Costruisci la Casa d'Aste.")
	if is_equipped(s, id):
		return _err("Togli prima l'oggetto all'eroe.")
	if _listed(s, id):
		return _err("Già in vendita.")
	var day := day_of(now)
	if int(s.auction.sales_day) != day:
		s.auction.sales_day = day
		s.auction.sales = 0
	if int(s.auction.sales) >= D.AUCTION_MAX_SALES_PER_DAY:
		return _err("Limite di 5 vendite al giorno raggiunto.")
	var band: Array = D.PRICE_BAND[it.rarity]
	if price < int(band[0]) or price > int(band[1]):
		return _err("Prezzo fuori fascia (%d-%d Gold)." % [int(band[0]), int(band[1])])
	s.auction.sales = int(s.auction.sales) + 1
	var interest := _randf(s, 0.0, 1.0) < 0.85
	var fair := lerpf(band[0], band[1], 0.35)
	var final := int(round(min(float(band[1]), fair * _randf(s, 0.8, 1.6))))
	s.auction.listings.append({"id": _id(s), "item": it, "seller": "player", "price": price, "base": price,
		"bidder": "", "npc_max": final if (interest and final >= price) else 0, "player_bid": 0,
		"ends": now + hours * HOUR / speed(s)})
	return _ok("%s messo all'asta per %d ore." % [it.name, hours])

static func _listing(s: Dictionary, lid: int) -> Dictionary:
	for l in s.auction.listings:
		if int(l.id) == lid:
			return l
	return {}

static func _close_listing(s: Dictionary, l: Dictionary, t: float) -> void:
	if l.seller == "npc":
		if l.bidder == "player":
			var it := make_item(s, l.item.slot, l.item.rarity)
			s.items.append(it)
			add_report(s, t, "Asta vinta", "Hai comprato %s per %d Gold." % [it.name, int(l.price)])
		return
	if int(l.npc_max) > 0:
		var gross := int(l.npc_max)
		var fee := int(ceil(gross * D.AUCTION_FEE))
		for i in s.items.size():
			if int(s.items[i].id) == int(l.item.id):
				s.items.remove_at(i)
				break
		_gold(s, gross - fee, "Vendita all'asta: %s" % l.item.name, t)
		add_report(s, t, "Oggetto venduto", "%s venduto per %d Gold. Commissione bruciata: %d. Incassati: %d." % [l.item.name, gross, fee, gross - fee])
	else:
		add_report(s, t, "Asta senza offerte", "%s non è stato venduto ed è tornato nell'inventario." % l.item.name)

# ---------------------------------------------------------------- missioni

static func guide_quest(s: Dictionary) -> Dictionary:
	var i := int(s.guide)
	return D.GUIDE_QUESTS[i] if i < D.GUIDE_QUESTS.size() else {}

static func guide_done(s: Dictionary) -> bool:
	var q := guide_quest(s)
	if q.is_empty():
		return false
	var c: String = q.check
	var n := int(q.n)
	if c.begins_with("field_"):
		var ty := c.substr(6)
		for f in s.fields:
			if f.type == ty and int(f.level) >= n:
				return true
		return false
	if c == "all_fields":
		for f in s.fields:
			if int(f.level) < 1:
				return false
		return true
	if c.begins_with("b_"):
		return blevel(s, c.substr(2)) >= n
	if c == "hero_level":
		return int(s.hero.level) >= n
	return int(s.stats.get(c, 0)) >= n

static func claim_guide(s: Dictionary, now: float) -> Dictionary:
	if not guide_done(s):
		return _err("Missione non completata.")
	var q := guide_quest(s)
	_give(s, q.reward)
	if int(q.gold) > 0:
		_gold(s, int(q.gold), "Missione guida", now)
	if q.has("item"):
		s.items.append(make_item(s, q.item, "raro"))
	s.guide = int(s.guide) + 1
	return _ok("Ricompensa ritirata!")

static func _daily_reset(s: Dictionary, now: float) -> void:
	var day := day_of(now)
	if int(s.daily.day) == day:
		return
	s.daily.day = day
	s.daily.list = []
	var pool := D.DAILY_POOL.duplicate()
	for i in D.DAILY_COUNT:
		var j := _randi(s, 0, pool.size() - 1)
		var q: Dictionary = pool[j]
		pool.remove_at(j)
		s.daily.list.append({"id": q.id, "base": int(s.stats.get(q.stat, 0)), "claimed": false})

static func daily_def(id: String) -> Dictionary:
	for q in D.DAILY_POOL:
		if q.id == id:
			return q
	return {}

static func daily_progress(s: Dictionary, i: int) -> int:
	var e: Dictionary = s.daily.list[i]
	var q := daily_def(e.id)
	return int(s.stats.get(q.stat, 0)) - int(e.base)

static func daily_reward(s: Dictionary, i: int) -> Dictionary:
	var q := daily_def(s.daily.list[i].id)
	var r := rates(s)
	var out := {}
	for k in D.RES:
		var base_rate: float = r.crop_gross if k == "crop" else r[k]
		out[k] = int(max(60.0, base_rate * 24.0 * float(q.share)))
	return out

static func claim_daily(s: Dictionary, i: int, now: float) -> Dictionary:
	if i < 0 or i >= s.daily.list.size():
		return _err("Missione inesistente.")
	var e: Dictionary = s.daily.list[i]
	var q := daily_def(e.id)
	if e.claimed or daily_progress(s, i) < int(q.n):
		return _err("Missione non completata.")
	_give(s, daily_reward(s, i))
	if int(q.gold) > 0:
		_gold(s, int(q.gold), "Missione giornaliera", now)
	e.claimed = true
	return _ok("Ricompensa ritirata!")

# ---------------------------------------------------------------- utilità

static func add_report(s: Dictionary, t: float, title: String, text: String) -> void:
	s.reports.push_front({"t": t, "title": title, "text": text, "read": false})
	while s.reports.size() > 60:
		s.reports.pop_back()

static func _gold(s: Dictionary, amount: int, reason: String, t: float, apply := true) -> void:
	if apply:
		s.gold = int(s.gold) + amount
	s.gold_log.push_front({"t": t, "amount": amount, "reason": reason})
	while s.gold_log.size() > 100:
		s.gold_log.pop_back()

static func _pay(s: Dictionary, cost: Dictionary) -> void:
	for r in cost:
		s.res[r] = float(s.res[r]) - float(cost[r])

static func _give(s: Dictionary, res: Dictionary) -> void:
	var cp := caps(s)
	for r in res:
		s.res[r] = min(cp[r], float(s.res[r]) + float(res[r]))

static func _id(s: Dictionary) -> int:
	var i := int(s.next_id)
	s.next_id = i + 1
	return i

static func _sum(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n

static func _units_text(d: Dictionary) -> String:
	var parts := []
	for k in d:
		if int(d[k]) > 0:
			parts.append("%d %s" % [int(d[k]), D.UNITS[k]["name"]])
	return ", ".join(parts) if parts.size() > 0 else "nessuna"

static func _enemy_text(d: Dictionary) -> String:
	var parts := []
	for k in d:
		if int(d[k]) <= 0:
			continue
		var nm: String = D.RAIDER.name if k == "raider" else (D.DRUID.name if k == "druid" else D.BEASTS[int(k)]["name"])
		parts.append("%d %s" % [int(d[k]), nm])
	return ", ".join(parts) if parts.size() > 0 else "nessuna"

static func _res_text(d: Dictionary) -> String:
	var parts := []
	for r in D.RES:
		if d.has(r):
			parts.append("%s %d" % [D.RES_NAME[r], int(d[r])])
	return ", ".join(parts)

static func _ok(msg: String) -> Dictionary:
	return {"ok": true, "msg": msg}

static func _err(msg: String) -> Dictionary:
	return {"ok": false, "msg": msg}
