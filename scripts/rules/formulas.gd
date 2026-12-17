class_name Formulas
## Curve polinomiali (non esponenziali): livelli senza tetto con numeri leggibili.
## Tutte le funzioni sono pure e testate in tests/run_tests.gd.

const D := preload("res://scripts/rules/data.gd")

## Produzione oraria di un campo di livello L: P(L) = P0 * L^1.5
static func field_production(level: int) -> float:
	if level <= 0:
		return 0.0
	return D.P0 * pow(level, D.P_EXP)

## Costo per salire al livello L (per ciascuna risorsa): C(L) = C0 * L^1.9
static func level_cost(level: int) -> float:
	return D.C0 * pow(max(level, 1), D.C_EXP)

## Tempo di costruzione in secondi: T(L) = 60 * L^1.8 / (1 + 0.03 * M)
static func build_time(level: int, council_level: int, base := D.T0) -> float:
	return base * pow(max(level, 1), D.T_EXP) / (1.0 + D.TOWNHALL_TIME_BONUS * council_level)

static func field_cost(field_type: String, level: int) -> Dictionary:
	var c := level_cost(level)
	var out := {}
	for r in D.RES:
		out[r] = int(round(c * D.FIELD_COST_WEIGHTS[field_type][r]))
	return out

## Gli edifici usano la stessa curva, scalata sul loro costo al livello 1.
static func building_cost(id: String, level: int) -> Dictionary:
	var base: Dictionary = D.BUILDINGS[id]["cost"]
	var k := pow(max(level, 1), D.C_EXP)
	var out := {}
	for r in D.RES:
		out[r] = int(round(base[r] * k))
	return out

static func building_time(id: String, level: int, council_level: int) -> float:
	return build_time(level, council_level, float(D.BUILDINGS[id]["time"]) / 5.0)

static func storage_capacity(level: int) -> float:
	if level <= 0:
		return D.BASE_STORAGE
	return D.BASE_STORAGE + 1600.0 * pow(level, 1.3)

static func cellar_protection(level: int) -> float:
	if level <= 0:
		return 0.0
	return 200.0 * pow(level, 1.25)

static func wall_bonus(level: int, faction_wall := 0.0) -> float:
	return 0.03 * level * (1.0 + faction_wall)

static func forge_bonus(level: int) -> float:
	return 0.02 * level

static func training_time(unit_id: String, building_level: int) -> float:
	var base: float = D.UNITS[unit_id]["time"]
	return base / (1.0 + 0.10 * max(building_level - 1, 0))

static func unit_cost(unit_id: String, faction_cost := 0.0) -> Dictionary:
	var out := {}
	for r in D.RES:
		out[r] = int(round(D.UNITS[unit_id]["cost"][r] * (1.0 + faction_cost)))
	return out

static func hero_stat(level: int) -> int:
	return D.HERO_BASE + D.HERO_PER_LEVEL * (level - 1)

static func hero_xp_needed(level: int) -> int:
	return int(round(100.0 * pow(level, 1.5)))

## Gold per accelerare: 1 Gold ogni 10 minuti risparmiati, al massimo metà del residuo.
static func speedup_gold(remaining_s: float) -> int:
	var saved := remaining_s * D.SPEEDUP_MAX_SHARE
	return max(1, int(ceil(saved / D.SPEEDUP_SECONDS_PER_GOLD)))

static func distance(a: Vector2i, b: Vector2i) -> float:
	return Vector2(a).distance_to(Vector2(b))

static func scale_cost(cost: Dictionary, k: float) -> Dictionary:
	var out := {}
	for r in cost:
		out[r] = int(round(cost[r] * k))
	return out

static func fmt_time(seconds: float) -> String:
	var s := int(max(seconds, 0.0))
	var d := s / 86400
	var h := (s % 86400) / 3600
	var m := (s % 3600) / 60
	var ss := s % 60
	if d > 0:
		return "%dg %02dh %02dm" % [d, h, m]
	if h > 0:
		return "%d:%02d:%02d" % [h, m, ss]
	return "%d:%02d" % [m, ss]

static func fmt_num(v: float) -> String:
	var n := int(floor(v))
	var neg := n < 0
	var s := str(abs(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if neg else "") + s + out
