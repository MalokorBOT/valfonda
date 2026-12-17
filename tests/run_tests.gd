extends SceneTree
## Test automatici delle regole. Avvio:
##   godot --headless --path . -s tests/run_tests.gd

const D := preload("res://scripts/rules/data.gd")
const F := preload("res://scripts/rules/formulas.gd")
const C := preload("res://scripts/rules/combat.gd")
const S := preload("res://scripts/rules/sim.gd")

var passed := 0
var failed := 0

func check(cond: bool, name: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  FALLITO: ", name)

func near(a: float, b: float, tol := 0.01) -> bool:
	return abs(a - b) <= tol * max(1.0, abs(b))

func _init() -> void:
	test_formulas()
	test_combat()
	test_lazy_production()
	test_build_queue()
	test_training_and_upkeep()
	test_oasis_battle()
	test_evasion()
	test_auction()
	test_quests()
	test_bot_raid()
	test_json_roundtrip()
	print("Test superati: %d, falliti: %d" % [passed, failed])
	quit(1 if failed > 0 else 0)

func fresh(speed := 1.0) -> Dictionary:
	return S.new_state("lame", "Prova", 1_000_000.0, 42, speed)

func test_formulas() -> void:
	# Tabella del documento: produzione, costo, ore per ripagarlo.
	check(near(F.field_production(1), 10), "P(1)=10")
	check(near(F.field_production(10), 316, 0.005), "P(10)=316")
	check(near(F.field_production(100), 10000), "P(100)=10000")
	check(near(F.level_cost(10), 1986, 0.01), "C(10)~1990")
	check(near(F.level_cost(50), 42250, 0.01), "C(50)~42250")
	check(near(F.build_time(100, 0) / 3600.0, 66.4, 0.01), "T(100)=66,4h")
	check(near(F.build_time(50, 0) / 3600.0, 19.1, 0.01), "T(50)=19,1h")
	check(near(F.build_time(20, 20), F.build_time(20, 0) / 1.6), "Municipio 20 -> -38%")
	check(F.field_production(0) == 0.0, "campo livello 0 non produce")
	check(F.speedup_gold(3600) == 3, "1h residua -> 30 min risparmiati -> 3 Gold")
	check(F.fmt_num(1234567) == "1.234.567", "formato numeri")
	check(F.hero_stat(30) == 680, "eroe livello 30 = 680")

func test_combat() -> void:
	var r := C.resolve(1000, 250, "attack")
	check(r.attacker_wins and near(r.att_loss, 0.125), "vincitore perde (250/1000)^1.5")
	check(r.def_loss == 1.0, "perdente perde tutto")
	var rr := C.resolve(500, 500, "raid")
	check(rr.att_loss < 1.0 and rr.def_loss < 1.0, "nel raid nessuno viene annientato")
	var u := {"spear": 10}
	var lost := C.apply_losses(u, 0.25)
	check(lost.spear == 3 and u.spear == 7, "perdite arrotondate per eccesso")
	check(near(C.attack_strength([{"n": 10, "att": 40}], 0.15), 460.0), "A con bonus")
	check(near(C.defense_strength([{"n": 10, "def": 35}], 50, 0.1), 440.0), "D con base e mura")

func test_lazy_production() -> void:
	var s := fresh()
	s.fields[0].level = 4  # legno
	var r := S.rates(s)
	var t0: float = s.last_update
	var w0: float = s.res.wood
	S.advance(s, t0 + 3600.0)
	check(near(s.res.wood - w0, r.wood, 0.001), "produzione calcolata dal tempo trascorso")
	S.advance(s, t0 + 3600.0 * 10000)
	check(s.res.wood <= S.caps(s).wood + 0.01, "il magazzino ferma la produzione offline")
	check(s.res.crop >= 0.0, "grano mai negativo")

func test_build_queue() -> void:
	var s := fresh()
	var now: float = s.last_update
	var res := S.upgrade(s, "field", 1, now)  # grano
	check(res.ok, "avvio cantiere")
	check(not S.upgrade(s, "field", 2, now).ok, "una sola coda gratuita")
	var end: float = s.queue[0].end
	check(near(end - now, F.build_time(1, 1)), "durata T(1) con consiglio 1")
	S.advance(s, end - 1.0)
	check(s.fields[1].level == 0, "non completato prima della fine")
	S.advance(s, end + 0.1)
	check(s.fields[1].level == 1, "completato alla prima lettura dopo la fine")
	# annullo: 80%
	now = end + 1.0
	var w_before: float = s.res.wood
	S.upgrade(s, "field", 0, now)
	var cost: Dictionary = s.queue[0].cost
	S.cancel_build(s, 0, now)
	check(near(s.res.wood, w_before - cost.wood * 0.2, 0.001), "annullo restituisce 80%")
	# accelerazione: max 50% del residuo, una sola volta
	S.upgrade(s, "building", "council", now)
	var rem: float = s.queue[0].end - now
	var g0: int = s.gold
	check(S.speedup(s, 0, now).ok, "accelerazione")
	check(near(s.queue[0].end - now, rem * 0.5), "taglia metà del residuo")
	check(s.gold < g0, "costa Gold")
	check(not S.speedup(s, 0, now).ok, "seconda accelerazione rifiutata")
	S.set_subscription(s, now, 30)
	check(S.queue_slots(s, now) == 2, "abbonamento = seconda coda")

func test_training_and_upkeep() -> void:
	var s := fresh()
	var now: float = s.last_update
	check(not S.train(s, "spear", 1, now).ok, "serve la caserma")
	s.buildings.barracks = 1
	s.res = {"wood": 5000.0, "clay": 5000.0, "iron": 5000.0, "crop": 5000.0}
	check(S.train(s, "spear", 3, now).ok, "addestra 3 lancieri")
	var per := F.training_time("spear", 1)
	S.advance(s, now + per * 2 + 1)
	check(int(s.units.spear) == 2, "unità completate una alla volta")
	S.advance(s, now + per * 3 + 1)
	check(int(s.units.spear) == 3, "lotto completato")
	check(near(S.upkeep(s), D.HERO_UPKEEP + 3), "mantenimento in grano")

func test_oasis_battle() -> void:
	var s := fresh()
	var now: float = s.last_update
	var idx := -1
	for i in s.oases.size():
		if int(s.oases[i].level) == 1 and not s.oases[i].druid:
			idx = i
			break
	if idx < 0:
		s.oases[0].level = 1
		s.oases[0].druid = false
		s.oases[0].beasts = {"1": 8}
		idx = 0
	var o: Dictionary = s.oases[idx]
	s.units.rider = 20
	var p := Vector2i(int(o.x), int(o.y))
	var r := S.send_march(s, p, {"rider": 20}, true, "attack", now)
	check(r.ok, "marcia verso oasi")
	check(not s.hero.home, "eroe in marcia")
	var arrive: float = s.marches[0].arrive
	S.advance(s, arrive + 1)
	check(S._sum(o.beasts) == 0, "bestie sconfitte")
	check(float(o.regen_at) > arrive or o.owner, "rigenerazione programmata (o oasi conquistata)")
	check(int(s.stats.oasis_wins) == 1, "vittoria contata")
	check(S.owned_oases(s) == 1, "oasi conquistata con l'eroe")
	S.advance(s, arrive * 2)
	check(s.hero.home, "eroe tornato")
	check(int(s.hero.xp) > 0 or int(s.hero.level) > 1, "esperienza guadagnata")

func test_evasion() -> void:
	var s := fresh()
	var now: float = s.last_update
	check(S.start_evasion(s, 12, false, now).ok, "evasione 12h gratuita")
	check(not S.start_evasion(s, 24, false, now).ok, "una evasione alla volta")
	check(not S.send_march(s, Vector2i(int(s.oases[0].x), int(s.oases[0].y)), {}, true, "attack", now + 10).ok, "in evasione non si attacca")
	S.advance(s, now + 12 * 3600 + 1)
	check(not S.evading(s, now + 12 * 3600 + 1), "evasione finita")
	check(not S.evasion_status(s, 12, now + 13 * 3600).ok, "ricarica 12h")
	check(S.evasion_status(s, 12, now + 25 * 3600).ok, "di nuovo disponibile")
	var t := now + 30 * 3600
	S.advance(s, t)
	var g: int = s.gold
	check(S.start_evasion(s, 48, false, t).ok, "evasione 48h con Gold")
	check(s.gold == g - 30, "costa 30 Gold")
	S.cancel_evasion(s, t + 100)
	check(not S.evasion_status(s, 48, t + 3600).ok, "annullare fa partire comunque la ricarica")

func test_auction() -> void:
	var s := fresh()
	var now: float = s.last_update
	s.buildings.auction = 1
	var l: Dictionary = s.auction.listings[0]
	var mn := S.min_bid(l)
	check(not S.bid(s, int(l.id), mn - 1, now).ok, "offerta sotto il minimo rifiutata")
	var g: int = s.gold
	var r := S.bid(s, int(l.id), mn, now)
	check(r.ok, "offerta valida")
	if l.bidder == "player":
		check(s.gold == g - mn, "Gold in deposito")
		S.advance(s, float(l.ends) + 1)
		check(s.items.size() >= 1, "oggetto ricevuto a fine asta")
	else:
		check(s.gold == g, "rimborso se superato")
	# vendita con commissione
	var it := S.make_item(s, "weapon", "raro")
	s.items.append(it)
	var band: Array = D.PRICE_BAND["raro"]
	check(not S.sell(s, int(it.id), int(band[1]) + 1, 8, now).ok, "fascia di prezzo")
	check(S.sell(s, int(it.id), int(band[0]), 8, now).ok, "messo in vendita")
	var listing: Dictionary = s.auction.listings[s.auction.listings.size() - 1]
	listing.npc_max = 100
	var g2: int = s.gold
	S.advance(s, float(listing.ends) + 1)
	check(s.gold == g2 + 90, "commissione 10% bruciata")

func test_quests() -> void:
	var s := fresh()
	var now: float = s.last_update
	check(not S.claim_guide(s, now).ok, "missione non completata")
	s.fields[1].level = 1
	check(S.claim_guide(s, now).ok, "missione guida completata")
	check(int(s.guide) == 1, "passa alla successiva")
	check(s.daily.list.size() == D.DAILY_COUNT, "missioni giornaliere generate")
	var day := S.day_of(now)
	S.advance(s, (day + 1) * 86400.0 + 10)
	check(int(s.daily.day) == day + 1, "reset giornaliero")

func test_bot_raid() -> void:
	var s := fresh()
	var now: float = s.last_update
	s.protection_until = now
	s.next_raid = now + 10
	s.buildings.cellar = 5
	S.advance(s, now + 20)
	var incoming := 0
	for m in s.marches:
		if m.dir == "incoming":
			incoming += 1
	check(incoming == 1, "attacco dei predoni in arrivo")
	S.advance(s, now + 86400)
	var prot := F.cellar_protection(5)
	check(s.res.wood >= min(prot, 750.0) - 1, "la cantina protegge le risorse")

func test_json_roundtrip() -> void:
	var s := fresh()
	s.buildings.barracks = 1
	S.train(s, "spear", 2, s.last_update)
	var s2: Dictionary = JSON.parse_string(JSON.stringify(s))
	S.advance(s2, float(s2.last_update) + 7200)
	check(int(s2.units.spear) == 2, "lo stato salvato in JSON continua a funzionare")
