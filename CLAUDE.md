# Valfonda — istruzioni per Claude Code

Strategico gestionale mobile a villaggio unico. Fonte del design: "Documento di produzione – Gioco strategico mobile a villaggio unico" (17/12/2026). Lingua del gioco e del codice commentato: italiano.

## Regola d'oro
Un solo villaggio per giocatore, ritmo fluido, il Gold compra tempo e comodità, **mai potenza esclusiva**. Ogni nuova funzione va misurata contro questa regola.

## Architettura
- `scripts/rules/` — modulo **puro** (nessun nodo, nessuna grafica): `data.gd` tabelle, `formulas.gd` curve, `combat.gd` battaglie, `sim.gd` simulazione. Lo stato è un `Dictionary` serializzabile in JSON: lo stesso codice deve poter girare sul server.
- Valutazione **pigra**: cantieri, addestramenti, marce, aste ed evasioni sono salvati come orario di inizio/fine; `Sim.advance(state, now)` applica gli eventi in ordine cronologico. Il client non tiene timer propri.
- Ogni comando del giocatore passa da `Game.cmd(nome, args)` (`scripts/game.gd`), che chiama `Sim.<nome>(state, ...args, now)` e restituisce `{ok, msg}`. I comandi nuovi devono avere `now` come **ultimo** parametro.
- `scripts/ui/` — interfaccia costruita in codice (niente scene complesse): `main.gd` schermate e popup, `village_view.gd` 18 campi, `map_view.gd` mappa, `icons.gd` icone vettoriali.

## Formule (dal documento, da tarare)
- Produzione campo: `P(L) = 10 · L^1.5` /h (+6/h di base del borgo)
- Costo livello: `C(L) = 25 · L^1.9` per risorsa (pesata per tipo di campo)
- Tempo: `T(L) = 60 · L^1.8 / (1 + 0.03 · M)` s, M = Sala del Consiglio
- Attacco `A = Σ n·att·(1+b)`, difesa `D = (Σ n·def + D_base)·(1+b_mura)`; vincitore perde `(perdente/vincitore)^1.5`, in razzia nessuno viene annientato
- Eroe `100 + 20·(L-1)`; oggetti +50/+120/+250/+350; asta: +5% minimo, commissione 10% bruciata, fasce di prezzo per rarità
- Evasione 12h gratis (ricarica 12h) · 24h = 24h di grano (ricarica 24h) · 48h = grano + 30 Gold o Pergamena (ricarica 72h, max 2/settimana)
- Accelerazione: 1 Gold ogni 10 minuti risparmiati, al massimo il 50% del residuo, una volta per cantiere

## Convenzioni
- Numeri letti dallo stato: sempre `int()`/`float()` (dopo il JSON tutti i numeri sono float).
- Nomi originali (niente termini di altri giochi). Testi dell'interfaccia in italiano.
- Ogni regola nuova ha un test in `tests/run_tests.gd`.

## Comandi
```bash
godot --headless --path . -s tests/run_tests.gd      # test delle regole
godot --headless --path . tests/smoke.tscn           # avvia l'interfaccia e visita tutte le schermate
GODOT=godot tools/build_web.sh                       # build web in build/web + build/valfonda-web.zip
```
