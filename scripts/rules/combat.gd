class_name Combat
## Formule di combattimento del documento:
##   A = sum(n_i * att_i) * (1 + b_att)
##   D = (sum(n_j * def_j) + D_base) * (1 + b_mura)
##   attacco normale: perdite_vincitore = (forza_perdente / forza_vincitore)^1.5, il perdente perde tutto
##   raid: entrambi perdono in proporzione, nessuno viene annientato.

const LOSS_EXP := 1.5
const RAID_MAX_LOSS := 0.8

static func attack_strength(groups: Array, bonus_att := 0.0) -> float:
	var a := 0.0
	for g in groups:
		a += float(g["n"]) * float(g["att"])
	return a * (1.0 + bonus_att)

static func defense_strength(groups: Array, d_base := 0.0, bonus_wall := 0.0) -> float:
	var d := d_base
	for g in groups:
		d += float(g["n"]) * float(g["def"])
	return d * (1.0 + bonus_wall)

## Restituisce {attacker_wins, att_loss, def_loss, success} con perdite come frazioni 0..1.
static func resolve(a: float, d: float, mode: String) -> Dictionary:
	if d <= 0.0:
		return {"attacker_wins": true, "att_loss": 0.0, "def_loss": 1.0, "success": 1.0}
	if a <= 0.0:
		return {"attacker_wins": false, "att_loss": 1.0, "def_loss": 0.0, "success": 0.0}
	if mode == "raid":
		var x := a / (a + d)
		return {
			"attacker_wins": a > d,
			"att_loss": min(RAID_MAX_LOSS, pow(1.0 - x, LOSS_EXP)),
			"def_loss": min(RAID_MAX_LOSS, pow(x, LOSS_EXP)),
			"success": x,
		}
	if a > d:
		return {"attacker_wins": true, "att_loss": pow(d / a, LOSS_EXP), "def_loss": 1.0, "success": 1.0}
	return {"attacker_wins": false, "att_loss": 1.0, "def_loss": pow(a / d, LOSS_EXP), "success": 0.0}

## Applica una frazione di perdite a un dizionario {tipo: quantità}. Arrotonda per eccesso le perdite.
static func apply_losses(units: Dictionary, loss: float) -> Dictionary:
	var lost := {}
	for k in units:
		var n := int(units[k])
		var l := int(ceil(n * loss - 0.0001)) if loss < 1.0 else n
		l = clampi(l, 0, n)
		lost[k] = l
		units[k] = n - l
	return lost
