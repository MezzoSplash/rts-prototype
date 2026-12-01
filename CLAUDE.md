# CLAUDE.md

Context voor Claude Code. Dit project is ontstaan in een gesprek op claude.ai (1 december 2026); hieronder staat wat daar besloten is, zodat je verder kunt zonder dat opnieuw uit te zoeken.

## Het spel

Een multiplayer-RTS met een modern leger op land, zee en in de lucht. Klassieke Command & Conquer-basisbouw, gecombineerd met de diepgang van Air Defender en DCS: radar, EWR, AWACS, SAM's, kruisraketten, antiradarraketten. Inspiratie: Defilade, Warfront, Command & Conquer, WarCommand (Roblox), Air Defender, DCS World.

Het volledige ontwerp staat in `docs/design-document.md`. De levende versie staat op claude.ai: https://claude.ai/artifact/KgqCM2a9aFXcumLNdooxDg. Bij verschillen geldt die online versie.

## Wat de maker wil (niet van afwijken zonder te overleggen)

- **Ware verhoudingen.** Afstanden, snelheden en groottes kloppen zo veel mogelijk met het echt. Geen gekrompen kaarten; een theater is een uitsnede van 600 tot 1000 km op ware schaal.
- **Je ziet alles bewegen.** Echte modellen die rijden, varen en vliegen, zoals in WarCommand op Roblox. Niet abstract zoals Hearts of Iron, waar tellers van vak naar vak springen.
- **Realistisch maar met simpele getallen.** Snelheid en bereik in echte, afgeronde waarden; zichtbaarheid en taaiheid als cijfer 1 tot 10.
- **De voldoening komt uit slimme strategische keuzes**, niet uit snel klikken.
- **Multiplayer zonder pauze.** Eenheden handelen zelf binnen staande orders; waarschuwingen met aftelling geven reactietijd.
- **Theaters over de hele wereld**, zoals de Noordzee en Oost-Azië. De Noordzee is het eerste theater.
- **Eén tijdsfactor voor alles** (nu x20), zodat de verhoudingen blijven kloppen.

## Huidige stand: fase 1-prototype

Luchtverdediging boven de Noordzee. Blauw (speler) verdedigt drie bases aan de Nederlandse kust met een EWR, twee SAM's, een fregat, een AWACS en twee koppels jagers. Rood stuurt elke 90 echte seconden een groter wordende golf kruisraketten uit het noorden, vanaf golf 2 met ARM's. De poort voor fase 2: voelt radar aan/uit spannend?

## Techniek

- Godot 4.7.2, GDScript, renderer `gl_compatibility`.
- **1 Godot-eenheid = 1 km.** x = oost, z = zuid (noord is -z), y = hoogte in km.
- Projectie: azimutaal equidistant rond het kaartmidden (`scripts/sim/geo.gd`). `tools/build_map.py` gebruikt dezelfde formule; houd die twee gelijk.
- Simulatie los van beeld: `Sim` (autoload) rekent 10 stappen per echte seconde; het beeld interpoleert tussen `prev_pos` en `pos`. Simulatiecode raakt geen beeld aan, zodat hij later op een server kan draaien (gekozen netcode: server simuleert, geen lockstep, vanwege eerlijke fog of war).
- Radarhorizon met het 4/3-aardemodel: `d = 4,12 x (sqrt(h1) + sqrt(h2))`, hoogtes in meters.
- Drie niveaus van zicht: 1 = contact (EWR), 2 = geïdentificeerd (AWACS), 3 = vuurklaar (SAM, fregat, jagers). Alleen op niveau 3 schieten; sporen worden gedeeld (datalink).
- Alle eenheidsgetallen staan in `scripts/units/unit_factory.gd`.
- Kaartdata: Natural Earth (publiek domein), omgezet naar `data/noordzee.json`.

## Werkwijze

- De maker praat Nederlands; schrijf commentaar, teksten in het spel en uitleg in het Nederlands.
- Na een wijziging: draai de autotest en kijk naar fouten.

```
godot --headless --path . -- --autotest
godot --path . -- --shot=shot.png --warmup=3030 --cam=54.1,4.4,180 --select="Fregat Noord"
```

## Volgende stappen

- Schepen om land heen laten varen
- Brandstof voor vliegtuigen
- Vijandelijke vliegtuigen en bommenwerpers die de kruisraketten afvuren
- Staande orders (vuren vrij/vast, radar alleen bij contact)
- Echte 3D-modellen op dezelfde schaal
- Daarna fase 2: stuk Noordzee, 1 tegen 1 online, basis bouwen
