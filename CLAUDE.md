# CLAUDE.md

Context voor Claude Code. Dit project is ontstaan in een gesprek op claude.ai (1 december 2026); hieronder staat wat daar besloten is, zodat je verder kunt zonder dat opnieuw uit te zoeken.

## Het spel

Een multiplayer-RTS met een modern leger op land, zee en in de lucht. Klassieke Command & Conquer-basisbouw, gecombineerd met de diepgang van Air Defender en DCS: radar, EWR, AWACS, SAM's, kruisraketten, antiradarraketten. Inspiratie: Defilade, Warfront, Command & Conquer, WarCommand (Roblox), Air Defender, DCS World.

Het volledige ontwerp staat in `docs/design-document.md`. De levende versie staat op claude.ai: https://claude.ai/artifact/KgqCM2a9aFXcumLNdooxDg. Bij verschillen geldt die online versie.

## Wat de maker wil (niet van afwijken zonder te overleggen)

- **Ware verhoudingen.** Afstanden, snelheden en groottes kloppen zo veel mogelijk met het echt. Geen gekrompen kaarten; een theater is een uitsnede van 600 tot 1000 km op ware schaal.
- **Je ziet alles bewegen.** Echte modellen die rijden, varen en vliegen, zoals in WarCommand op Roblox. Niet abstract zoals Hearts of Iron, waar tellers van vak naar vak springen.
- **Modellen op het beeld:** simulatie, afstanden en bereiken blijven op ware schaal. De wissel van icoon naar model hangt aan de zoom: onder `Unit.MODEL_VIEW_KM` (5 km camerahoogte, een schaalbalk van ongeveer 5 km) toont elke eenheid haar model, met een minimum van `Unit.MIN_MODEL_PX` (28 px) op het beeld; daarboven blijft het icoon zodat het overzicht leesbaar is. Bij een jagerkoppel geldt die minimale grootte per toestel (`SINGLE_JET_KM`), zodat je alle vier ziet. Alleen het beeld wordt vergroot, nooit de simulatie.
- **Realistisch maar met simpele getallen.** Snelheid en bereik in echte, afgeronde waarden; zichtbaarheid en taaiheid als cijfer 1 tot 10.
- **De voldoening komt uit slimme strategische keuzes**, niet uit snel klikken.
- **Multiplayer zonder pauze.** Eenheden handelen zelf binnen staande orders; waarschuwingen met aftelling geven reactietijd.
- **Theaters over de hele wereld**, zoals de Noordzee en Oost-Azië. De Noordzee is het eerste theater.
- **Eén tijdsfactor voor alles** (nu x20), zodat de verhoudingen blijven kloppen.

## Huidige stand: fase 1-prototype

Luchtverdediging boven de Noordzee. Blauw (speler) verdedigt drie bases aan de Nederlandse kust met een EWR, twee SAM's, een fregat, een AWACS en twee koppels jagers. Rood stuurt elke 90 echte seconden een groter wordende golf kruisraketten uit het noorden. Vanaf golf 2 komen er ARM's en koppels jagers mee die op de AWACS jagen. De poort voor fase 2: voelt radar aan/uit spannend?

Besturing: klik of sleep een box om te selecteren, Shift om toe te voegen, R voor de radar van de hele selectie. Rechterklik: erheen, op een vijand = opgegeven doel, op een eigen basis = landen of aanmeren. Linksonder staat een infopaneel met een draaiend model, sensoren, bewapening, brandstof en huidig doel, plus knoppen (bouwen, opstijgen, landen, bewapening, splitsen/samenvoegen, doel kiezen). Vijandelijke contacten kun je aanklikken; het paneel toont dan alleen wat blauw weet.

Economie en logistiek: budget met inkomen per basis (`Sim.budget`), bouwen op bases (`scripts/sim/production.gd`), brandstof voor blauwe vliegtuigen, herladen alleen op de grond (vliegtuigen) of in de haven (schepen), drie loadouts voor jagers en vluchten van 1 tot 4 toestellen (`scripts/sim/flights.gd`).

## Techniek

- Godot 4.7.2, GDScript, renderer `gl_compatibility`.
- **1 Godot-eenheid = 1 km.** x = oost, z = zuid (noord is -z), y = hoogte in km.
- Projectie: azimutaal equidistant rond het kaartmidden (`scripts/sim/geo.gd`). `tools/build_map.py` gebruikt dezelfde formule; houd die twee gelijk.
- Simulatie los van beeld: `Sim` (autoload) rekent 10 stappen per echte seconde; het beeld interpoleert tussen `prev_pos` en `pos`. Simulatiecode raakt geen beeld aan, zodat hij later op een server kan draaien (gekozen netcode: server simuleert, geen lockstep, vanwege eerlijke fog of war).
- Radarhorizon met het 4/3-aardemodel: `d = 4,12 x (sqrt(h1) + sqrt(h2))`, hoogtes in meters.
- Drie niveaus van zicht: 1 = contact (EWR), 2 = geïdentificeerd (AWACS), 3 = vuurklaar (SAM, fregat, jagers). Alleen op niveau 3 schieten; sporen worden gedeeld (datalink).
- **Radarkegel:** eenheden met `radar_arc_deg` onder 180 zien alleen binnen die halve hoek rond hun neus (`heading_deg`). Grondradars, het fregat en de AWACS-dome kijken rondom; jagers hebben 60 graden, dus die moeten hun neus naar een doel draaien om het vuurklaar te krijgen. De kegel van een geselecteerde jager staat als lichte waaier over de kaart (`scripts/view/radar_cone_overlay.gd`).
- **Radarwaarschuwing (RWR, `rwr_range_km`):** een vliegtuig hoort rondom dat een vijandelijke radar zendt: peiling en soort, geen positie, en op groter bereik dan de radar van de zender (eenrichtingverkeer). Sterkte 1 = zoekradar, 3 = lock, 4 = raket onderweg. `EwReaction` laat rode jagers wegduiken en de radar uitzetten; blauwe jagers zetten bij een lock hun radar uit. Elke sensor houdt in `tracks` bij wat hij deze stap ziet; het infopaneel leest dat uit.
- **Naverbrander:** een jagerkoppel kan hem aanzetten (toets B of de knop in het paneel). Snelheid maal 1,4, brandstofverbruik maal 4 en `detect_now()` maal 1,6, dus vijandelijke radars zien hem verder. Onder `AFTERBURNER_MIN_FUEL_S` gaat hij vanzelf uit met een waarschuwing; de getallen staan in `unit_factory.gd`. De rode AI gebruikt hem bij het wegduiken na een lock.
- Schade per wapen (direct vuur op land en zee): een granaat van het 120 mm kanon doet 1 punt, een torpedo 2 punten. Raketten blijven 1 punt per treffer. Een tank (8) heeft dus acht granaattreffers nodig, een boot (4) twee torpedo's. De trefkans per schot staat in `unit_factory` (`pk`).
- `health` is het aantal treffers dat een eenheid kan hebben; de taaiheid als cijfer 1 tot 10 in `unit_factory` volgt dat getal één op één (tank 8 = acht treffers, motortorpedoboot 4 = vier). Hoe zwaar een treffer telt — kanon, torpedo of raket — wordt in de vecht-PR bepaald; tot dan kost elke treffer één punt.
- Een koppel jagers heeft `health` 2: elke treffer kost één toestel. Onderscheppers van rood zijn altijd zichtbaar voor blauw (raketwaarschuwing).
- Bases zijn eenheden (`Kind.BASE`) met `can_land`, `can_dock`, `income_per_hour`, `build_options` en `build_queue`. Wat op een basis staat, heeft `parked_at`; onderweg erheen `return_to`. Orders gaan via `order_move`, `order_return`, `order_attack` en `clear_target` op de eenheid.
- Verwijzingen naar bases en doelen kunnen naar opgeruimde objecten wijzen: controleer met `is_instance_valid` voordat je ze aan een getypeerde variabele of parameter geeft.
- `scripts/world/land.gd` weet waar land is (uit dezelfde driehoeken als de kaart).
- De rode AI (`scripts/ai/red_ai.gd`) stuurt de jagers: AWACS eerst, blauwe jagers binnen 200 km, anders wachten boven de Noordzee; na 90 minuten speltijd of zonder raketten terug naar het noorden.
- Alle eenheidsgetallen staan in `scripts/units/unit_factory.gd`.
- Kaartdata: Natural Earth (publiek domein), omgezet naar `data/noordzee.json`.

## Werkwijze

- De maker praat Nederlands; schrijf commentaar, teksten in het spel en uitleg in het Nederlands.
- Na een wijziging: draai de autotest en kijk naar fouten. Raak je besturing of HUD aan, draai dan ook de invoertest en bekijk een schermafbeelding.
- Godot heeft hier geen geluidskaart nodig; de melding `ERR_CANT_OPEN` over ALSA kun je negeren.

```
./start.sh                                          # ophalen, importeren en spelen (wat de maker gebruikt)
godot --headless --path . -- --autotest            # zonder speler
godot --headless --path . -- --autotest --slim     # AWACS-radar uit bij vijandelijke jagers in de buurt
godot --headless --path . -- --sensortest          # radarkegel en radarwaarschuwing, zonder beeld
godot --headless --path . -- --afterburnertest      # naverbrander: snelheid, brandstof, zichtbaarheid
godot --headless --path . -- --featuretest         # bouwen, landen, aanmeren, brandstof, bewapening, koppels, doelen
godot --path . -- --inputtest                      # klikken, slepen, Shift, rechterklik, R, paneelknop (venster nodig; in een container: xvfb-run)
godot --path . -- --shot=shot.png --warmup=3030 --cam=54.1,4.4,180 --select="Fregat Noord"
```

Een nieuwe kloon eerst importeren (`godot --headless --path . --import`), anders kent Godot de klassenamen nog niet.

## Volgende stappen

- Rode jagers laten uitwijken voor bekende (zendende) SAM's, zodat een SAM met de radar uit een hinderlaag wordt
- Staande orders (vuren vrij/vast, radar alleen bij contact) en missies voor blauwe jagers
- Bevoorrading (raketten kosten geld) en commandocapaciteit uit het design document
- Schepen om land heen laten varen (`Land.is_land` bestaat al)
- Bommenwerpers die de kruisraketten afvuren
- Echte 3D-modellen op dezelfde schaal
- Daarna fase 2: stuk Noordzee, 1 tegen 1 online, basis bouwen
