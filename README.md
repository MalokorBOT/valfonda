# Valfonda — prototipo giocabile (Godot 4.3)

Strategico gestionale a villaggio unico per telefono, costruito dal documento di produzione. Gira nel browser di **Android e iOS** (build web), su desktop, e si può esportare come app nativa.

## Cosa c'è
| Sistema | Stato nel prototipo |
|---|---|
| 18 campi 4-4-4-6, livelli senza tetto, curve polinomiali | completo |
| 12 edifici con requisiti (Sala del Consiglio, Magazzino, Granaio, Cantina Nascosta, Caserma, Fucina, Scuderia, Officina, Dimora dell'Eroe, Casa d'Aste, Palizzata, Ambasciata) | completo (Ambasciata in attesa del server) |
| Coda cantieri (1 gratis, 2ª con abbonamento demo), annullo all'80%, accelerazione in Gold max 50% | completo |
| 3 fazioni originali (Lame di Brace, Custodi del Monte, Carovane del Vento) | completo |
| 4 unità, addestramento a lotti, mantenimento in grano | completo |
| Mappa 21×21: 18 oasi con bestie su 5 livelli, 2 cerchi dei druidi, 7 accampamenti di predoni | completo |
| Combattimento (attacco e razzia), bottino, rigenerazione 6-12h, conquista oasi (+10/+25%, max 3) | completo |
| Eroe: livelli, esperienza, salute, 3 slot oggetti, 4 rarità | completo |
| Casa d'Aste in Gold: offerte +5%, deposito, fasce di prezzo, commissione 10%, max 5 vendite/giorno | con offerenti simulati |
| Evasione truppe 12/24/48h con ricariche | completo |
| Predoni che razziano il villaggio dopo la protezione principianti | completo (sostituiscono gli altri giocatori) |
| Missioni guida (11) e giornaliere (4 al giorno), Gold da gioco | completo |
| Rapporti di battaglia leggibili, salvataggio automatico sul dispositivo | completo |
| Alleanze, PvP tra giocatori veri, stagioni, pagamenti reali, notifiche push | richiedono il server: fase successiva |

## Provarlo sul telefono
Serve un hosting statico gratuito (il gioco è una pagina web con il motore in WebAssembly):
- carica `build/valfonda-web.zip` su itch.io (progetto HTML, "Embed in page", spunta *Mobile friendly*, orientamento verticale) 
- oppure pubblica la cartella `build/web` su GitHub Pages/Netlify (Netlify Drop: trascini la cartella e ottieni un link).

**GitHub Pages automatico:** il workflow `.github/workflows/pages.yml` esegue i test, esporta e pubblica a ogni push su `main`. Va attivato una volta da Settings → Pages → Source: "GitHub Actions". Il link sarà `https://<utente>.github.io/valfonda/`.

Su Android e iPhone puoi poi usare "Aggiungi a schermata Home" per aprirlo come un'app.

Velocità del mondo: alla creazione scegli x1, x10 (consigliato per provare) o x100. In Impostazioni ci sono strumenti di test: salta avanti 1/8/24 ore, abbonamento demo, +100 Gold demo.

## Struttura
```
scripts/rules/   regole pure: data, formule, combattimento, simulazione (testabili, riusabili sul server)
scripts/ui/      interfaccia mobile in codice
scripts/game.gd  autoload: stato, salvataggio, comandi
tests/           68 test delle regole + smoke test dell'interfaccia
tools/           script di build web (build/web + build/valfonda-web.zip)
```
Vedi `CLAUDE.md` per formule e convenzioni.

## Prossimi passi suggeriti dal documento
1. Far provare il prototipo all'ideatore e a 5-10 amici, raccogliere i "feeling" sul ritmo.
2. Tarare le formule nel simulatore (i valori in `data.gd` sono punti di partenza).
3. Server autoritativo: spostare `scripts/rules` lato server (Godot headless o porting in TypeScript) con database e timer.
4. Grafica definitiva al posto delle icone vettoriali.
