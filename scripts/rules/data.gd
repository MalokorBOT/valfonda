class_name GameData
## Tabelle di gioco (valori di partenza dal documento di produzione, da tarare).
## Modulo puro: nessuna grafica, nessun nodo. Usato da regole, simulazione, UI e test.

const RES := ["wood", "clay", "iron", "crop"]
const RES_NAME := {"wood": "Legno", "clay": "Argilla", "iron": "Ferro", "crop": "Grano"}

## Disposizione 4-4-4-6 del brief: 18 campi.
const FIELD_LAYOUT := [
	"wood", "crop", "clay", "iron", "crop", "wood",
	"clay", "crop", "iron", "wood", "crop", "clay",
	"iron", "crop", "wood", "clay", "iron", "crop",
]
## Peso di ciascuna risorsa nel costo di un campo (C(L) * peso).
const FIELD_COST_WEIGHTS := {
	"wood": {"wood": 0.6, "clay": 1.0, "iron": 0.8, "crop": 0.6},
	"clay": {"wood": 1.0, "clay": 0.6, "iron": 0.8, "crop": 0.6},
	"iron": {"wood": 1.0, "clay": 0.9, "iron": 0.5, "crop": 0.6},
	"crop": {"wood": 0.9, "clay": 1.0, "iron": 0.7, "crop": 0.4},
}

## Formule (sezione "Formule di bilanciamento").
const P0 := 10.0      # produzione oraria base
const P_EXP := 1.5
const C0 := 25.0      # costo base
const C_EXP := 1.9
const T0 := 60.0      # secondi
const T_EXP := 1.8
const TOWNHALL_TIME_BONUS := 0.03
const CANCEL_REFUND := 0.8
const SPEEDUP_MAX_SHARE := 0.5   # il Gold taglia al massimo il 50% del residuo
const SPEEDUP_SECONDS_PER_GOLD := 600.0

const START_RES := 750.0
const START_GOLD := 120
const BASE_STORAGE := 1000.0
const BEGINNER_PROTECTION_H := 120.0  # 5 giorni
const HERO_UPKEEP := 2.0
const VILLAGE_BASE_PRODUCTION := 6.0  # il borgo produce un poco di ogni risorsa anche con i campi a 0

## Edifici del villaggio interno. Nomi originali di Valfonda.
## cost: costo al livello 1 per risorsa, scalato con L^C_EXP.
const BUILDINGS := {
	"council":  {"name": "Sala del Consiglio", "desc": "Riduce i tempi di tutti i cantieri (-3% per livello) e sblocca edifici.", "cost": {"wood": 70, "clay": 40, "iron": 60, "crop": 20}, "time": 300.0, "req": {}, "start": 1},
	"store":    {"name": "Magazzino", "desc": "Capienza di legno, argilla e ferro.", "cost": {"wood": 130, "clay": 160, "iron": 90, "crop": 40}, "time": 240.0, "req": {"council": 1}, "start": 0},
	"granary":  {"name": "Granaio", "desc": "Capienza del grano.", "cost": {"wood": 80, "clay": 100, "iron": 70, "crop": 20}, "time": 220.0, "req": {"council": 1}, "start": 0},
	"cellar":   {"name": "Cantina Nascosta", "desc": "Protegge una quota di ogni risorsa dai saccheggi.", "cost": {"wood": 40, "clay": 50, "iron": 30, "crop": 10}, "time": 160.0, "req": {}, "start": 0},
	"barracks": {"name": "Caserma", "desc": "Addestra la fanteria. Ogni livello accelera l'addestramento del 10%.", "cost": {"wood": 210, "clay": 140, "iron": 260, "crop": 120}, "time": 400.0, "req": {"council": 3}, "start": 0},
	"stable":   {"name": "Scuderia", "desc": "Addestra la cavalleria.", "cost": {"wood": 260, "clay": 140, "iron": 220, "crop": 100}, "time": 500.0, "req": {"barracks": 3, "forge": 1}, "start": 0},
	"workshop": {"name": "Officina d'Assedio", "desc": "Costruisce arieti che abbassano le mura nemiche.", "cost": {"wood": 460, "clay": 510, "iron": 600, "crop": 320}, "time": 700.0, "req": {"council": 5, "forge": 3}, "start": 0},
	"forge":    {"name": "Fucina", "desc": "Potenzia l'attacco e la difesa di tutte le truppe (+2% per livello).", "cost": {"wood": 180, "clay": 250, "iron": 500, "crop": 160}, "time": 450.0, "req": {"barracks": 1}, "start": 0},
	"hero":     {"name": "Dimora dell'Eroe", "desc": "L'eroe guarisce più in fretta. Permette di conquistare oasi (1 ogni 5 livelli, max 3).", "cost": {"wood": 70, "clay": 80, "iron": 30, "crop": 60}, "time": 300.0, "req": {}, "start": 1},
	"auction":  {"name": "Casa d'Aste", "desc": "Compravendita di oggetti dell'eroe in Gold. Commissione 10%.", "cost": {"wood": 80, "clay": 70, "iron": 120, "crop": 70}, "time": 300.0, "req": {"council": 2}, "start": 0},
	"wall":     {"name": "Palizzata", "desc": "+3% di difesa per livello. Alternativa all'evasione delle truppe.", "cost": {"wood": 120, "clay": 200, "iron": 0, "crop": 80}, "time": 350.0, "req": {}, "start": 0},
	"embassy":  {"name": "Ambasciata", "desc": "Ingresso in un'alleanza. Disponibile con il server online.", "cost": {"wood": 180, "clay": 130, "iron": 150, "crop": 80}, "time": 350.0, "req": {"council": 1}, "start": 0},
}
const BUILDING_ORDER := ["council", "store", "granary", "cellar", "barracks", "forge", "stable", "workshop", "hero", "auction", "wall", "embassy"]

## Fazioni originali (tabella "Fazioni (proposta)").
const FACTIONS := {
	"lame": {"name": "Lame di Brace", "style": "Offensiva", "desc": "Fanteria +15% attacco. Difesa -10%, truppe +10% di costo.",
		"inf_att": 0.15, "def": -0.10, "cost": 0.10, "speed": 0.0, "wall": 0.0, "carry": 0.0},
	"custodi": {"name": "Custodi del Monte", "style": "Difensiva", "desc": "Palizzata e difesa +20%. Truppe più lente (-15%).",
		"inf_att": 0.0, "def": 0.20, "cost": 0.0, "speed": -0.15, "wall": 0.20, "carry": 0.0},
	"carovane": {"name": "Carovane del Vento", "style": "Mobile ed economica", "desc": "Velocità +20%, bottino trasportabile +25%. Attacco nella media.",
		"inf_att": 0.0, "def": 0.0, "cost": 0.0, "speed": 0.20, "wall": 0.0, "carry": 0.25},
}

## Unità. "Fanteria base" (40/35) è il riferimento di tutto il sistema.
const UNITS := {
	"spear":  {"name": "Lanciere", "att": 40, "def": 35, "speed": 6.0, "carry": 50, "upkeep": 1, "time": 120.0, "building": "barracks", "infantry": true,
		"cost": {"wood": 95, "clay": 75, "iron": 40, "crop": 40}},
	"shield": {"name": "Scudiero", "att": 15, "def": 70, "speed": 5.0, "carry": 30, "upkeep": 1, "time": 140.0, "building": "barracks", "infantry": true,
		"cost": {"wood": 80, "clay": 100, "iron": 70, "crop": 30}},
	"rider":  {"name": "Cavaliere", "att": 100, "def": 50, "speed": 14.0, "carry": 100, "upkeep": 2, "time": 260.0, "building": "stable", "infantry": false,
		"cost": {"wood": 240, "clay": 190, "iron": 260, "crop": 60}},
	"ram":    {"name": "Ariete", "att": 60, "def": 20, "speed": 3.0, "carry": 0, "upkeep": 3, "time": 600.0, "building": "workshop", "infantry": false,
		"cost": {"wood": 600, "clay": 300, "iron": 260, "crop": 120}},
}
const UNIT_ORDER := ["spear", "shield", "rider", "ram"]
const RAM_WALL_REDUCTION := 0.005  # ogni ariete toglie 0,5 punti % di bonus mura

## Eroe.
const HERO_BASE := 100
const HERO_PER_LEVEL := 20
const HERO_SPEED := 7.0
const HERO_RECOVERY_H := 6.0

## Bestie magiche delle oasi (5 livelli) e guardiani druidi.
const BEASTS := {
	1: {"name": "Lupo grigio", "att": 20, "def": 25},
	2: {"name": "Cinghiale di brughiera", "att": 45, "def": 60},
	3: {"name": "Orso delle rocce", "att": 100, "def": 120},
	4: {"name": "Grifone", "att": 220, "def": 260},
	5: {"name": "Drago di cenere", "att": 400, "def": 500},
}
const DRUID := {"name": "Druido guardiano", "att": 150, "def": 300}
const OASIS_REGEN_MIN_H := 6.0
const OASIS_REGEN_MAX_H := 12.0
const MAX_OASES := 3

## Predoni (villaggi NPC che sostituiscono gli altri giocatori nel prototipo offline).
const RAIDER := {"name": "Predone", "att": 30, "def": 30, "carry": 40}

## Oggetti dell'eroe. Bonus per rarità (tabella "Oggetti dell'eroe").
const RARITIES := ["comune", "raro", "epico", "leggendario"]
const RARITY_BONUS := {"comune": 50, "raro": 120, "epico": 250, "leggendario": 350}
const RARITY_SPEED := {"comune": 0.10, "raro": 0.20, "epico": 0.30, "leggendario": 0.40}
const RARITY_COLOR := {"comune": Color(0.80, 0.80, 0.76), "raro": Color(0.35, 0.65, 1.0), "epico": Color(0.75, 0.45, 1.0), "leggendario": Color(1.0, 0.72, 0.2)}
## Fasce di prezzo in Gold per rarità (asta).
const PRICE_BAND := {"comune": [5, 40], "raro": [30, 120], "epico": [100, 300], "leggendario": [250, 600]}
const ITEM_NAMES := {
	"weapon": {"comune": "Spada di frassino", "raro": "Lama di bronzo runico", "epico": "Falce della tempesta", "leggendario": "Zanna del Drago di cenere"},
	"armor": {"comune": "Giaco imbottito", "raro": "Corazza a scaglie", "epico": "Usbergo del grifone", "leggendario": "Manto dei druidi"},
	"mount": {"comune": "Pony di valle", "raro": "Destriero sauro", "epico": "Cervo bianco", "leggendario": "Puledro di vento"},
}
const SLOT_NAME := {"weapon": "Arma", "armor": "Armatura", "mount": "Cavalcatura", "scroll": "Consumabile"}
## Probabilità dichiarate (nessuna loot box a pagamento).
const DROP_TABLE_OASIS := {"comune": 0.70, "raro": 0.23, "epico": 0.07, "leggendario": 0.0}
const DROP_TABLE_DRUID := {"comune": 0.0, "raro": 0.40, "epico": 0.45, "leggendario": 0.15}

## Asta.
const AUCTION_FEE := 0.10
const AUCTION_MIN_RAISE := 0.05
const AUCTION_DURATIONS_H := [8, 24, 48]
const AUCTION_MAX_SALES_PER_DAY := 5

## Evasione delle truppe (12h / 24h / 48h).
const EVASION := {
	12: {"cooldown_h": 12.0, "label": "Gratuita, 1 volta al giorno"},
	24: {"cooldown_h": 24.0, "label": "Grano pari a 24 ore di mantenimento"},
	48: {"cooldown_h": 72.0, "label": "48 ore di grano + 30 Gold, oppure una Pergamena di fuga", "gold": 30, "max_per_week": 2},
}

## Missioni guida (prime settimane): insegnano una funzione alla volta.
const GUIDE_QUESTS := [
	{"text": "Porta un campo di grano al livello 1", "check": "field_crop", "n": 1, "reward": {"wood": 80, "clay": 80, "iron": 80, "crop": 80}, "gold": 0},
	{"text": "Porta un campo di legno al livello 1", "check": "field_wood", "n": 1, "reward": {"wood": 100, "clay": 100, "iron": 100, "crop": 60}, "gold": 0},
	{"text": "Costruisci la Cantina Nascosta", "check": "b_cellar", "n": 1, "reward": {"wood": 120, "clay": 120, "iron": 120, "crop": 80}, "gold": 0},
	{"text": "Porta tutti i campi al livello 1", "check": "all_fields", "n": 1, "reward": {"wood": 250, "clay": 250, "iron": 250, "crop": 200}, "gold": 5},
	{"text": "Sala del Consiglio al livello 3", "check": "b_council", "n": 3, "reward": {"wood": 300, "clay": 300, "iron": 300, "crop": 200}, "gold": 0},
	{"text": "Costruisci la Caserma", "check": "b_barracks", "n": 1, "reward": {"wood": 300, "clay": 250, "iron": 300, "crop": 200}, "gold": 0},
	{"text": "Addestra 5 truppe", "check": "trained", "n": 5, "reward": {"wood": 200, "clay": 200, "iron": 200, "crop": 300}, "gold": 3},
	{"text": "Sconfiggi le bestie di un'oasi", "check": "oasis_wins", "n": 1, "reward": {"wood": 400, "clay": 400, "iron": 400, "crop": 300}, "gold": 0, "item": "scroll"},
	{"text": "Costruisci la Casa d'Aste", "check": "b_auction", "n": 1, "reward": {"wood": 300, "clay": 300, "iron": 300, "crop": 300}, "gold": 10},
	{"text": "Saccheggia un accampamento di predoni", "check": "camp_wins", "n": 1, "reward": {"wood": 500, "clay": 500, "iron": 500, "crop": 400}, "gold": 5},
	{"text": "Eroe al livello 3", "check": "hero_level", "n": 3, "reward": {"wood": 600, "clay": 600, "iron": 600, "crop": 600}, "gold": 5},
]
## Missioni giornaliere (3-5 al giorno, 5 minuti l'una). Ricompensa = % della produzione giornaliera.
const DAILY_POOL := [
	{"id": "upgrades", "text": "Completa %d cantieri", "stat": "built", "n": 3, "share": 0.05, "gold": 1},
	{"id": "train", "text": "Addestra %d truppe", "stat": "trained", "n": 10, "share": 0.05, "gold": 1},
	{"id": "oasis", "text": "Vinci %d battaglie nelle oasi", "stat": "oasis_wins", "n": 2, "share": 0.06, "gold": 1},
	{"id": "raid", "text": "Vinci %d razzie contro i predoni", "stat": "camp_wins", "n": 1, "share": 0.05, "gold": 1},
	{"id": "bid", "text": "Fai %d offerte all'asta", "stat": "bids", "n": 1, "share": 0.03, "gold": 0},
	{"id": "collect", "text": "Raccogli %d risorse di bottino", "stat": "loot", "n": 500, "share": 0.05, "gold": 0},
]
const DAILY_COUNT := 4
