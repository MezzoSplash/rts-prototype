# Moderne RTS: prototype fase 1

Een luchtverdedigingsprototype boven de Noordzee (en later andere plekken), op ware schaal. Het is fase 1 uit het design document: kun je met radar, SAM's en jagers golven kruisraketten en vijandelijke jagers tegenhouden, en is het spannend om je radar aan of uit te zetten?

Getest met **Godot 4.7.2**.

## Starten

Vanuit de terminal (Linux of macOS; op Windows in Git Bash):

```
./start.sh
```

Dat haalt de nieuwste versie van GitHub, zoekt Godot, importeert het project als er nieuwe code is en start het spel. Alles wat je erachter typt, gaat naar Godot: `./start.sh -e` opent de editor.

Godot zoekt hij in je PATH, in `/Applications` (macOS), als Flatpak, en als losse download in `~/Downloads`. Staat hij ergens anders, geef dan het pad op:

```
GODOT=/pad/naar/Godot ./start.sh
```

Of in Godot zelf:

1. Open Godot en kies **Import**, selecteer `project.godot`.
2. Druk op **F5**.

## Wat je ziet

- **De kaart** is de echte Noordzee: kustlijnen van Natural Earth, omgerekend naar kilometers. 1 Godot-eenheid = 1 km. Het raster heeft vakken van 100 km.
- **Blauw** is van jou: vierkantjes staan op land of zee, rondjes vliegen. **Rood** is de vijand. **Geel** is een onbekend contact: de radar ziet iets, maar weet niet wat.
- **Het infopaneel** linksonder toont wat je geselecteerd hebt: een draaiend model, de echte lengte, de radar, de bewapening, de brandstof en het huidige doel, met knoppen voor wat je ermee kunt (opstijgen, landen, bewapening, splitsen, een doel kiezen). Klik je op een basis, dan bouw je daar. Klik je op een vijandelijk contact, dan zie je alleen wat je sensoren ervan weten: wie hem ziet, of hij vuurklaar is en wie erop schiet.
- **Lijnen** vanaf wat je geselecteerd hebt: blauw naar waar het heen gaat, oranje naar het opgegeven doel.
- **Bovenin** staat je budget en hoeveel je bases per uur speltijd opleveren.
- **Zoom** traploos van het hele theater tot één schip van 150 meter. Dichtbij zie je de modellen op ware grootte, ver weg symbolen.
- **Raketten** vliegen echt over de kaart, met een spoor. Witte sporen zijn jouw onderscheppers, rode sporen die van vijandelijke jagers.
- **Ringen** om een radar: de lichte ring is waar hij vliegtuigen ziet, de cyaan ring waar hij laagvliegende kruisraketten ziet. Die is veel kleiner door de radarhorizon. De oranje ring is het wapenbereik van wat je geselecteerd hebt.

## Besturing

| Toets | Wat |
| --- | --- |
| Linkerklik | Eenheid selecteren; op een vijandelijk contact: bekijken wat je ervan weet |
| Linkerknop slepen | Box: alle eigen eenheden erin selecteren |
| Shift + klik of slepen | Eenheden aan de selectie toevoegen (of weghalen) |
| Rechterklik | Selectie erheen sturen; een groep verdeelt zich rond het punt. Wie op de grond staat, stijgt op of vaart uit |
| Rechterklik op een vijand | Dat wordt het doel: jagers vliegen erop af, SAM's en het fregat schieten er eerst op |
| Rechterklik op een eigen basis | Vliegtuigen landen (vliegbasis), schepen meren aan (haven) |
| Tab | Volgende eenheid |
| Esc | Niets geselecteerd |
| H | De uitleg rechtsonder wegzetten of terugzetten |
| R | Radar aan/uit voor de hele selectie |
| F | Camera volgt de selectie |
| WASD of pijlen | Schuiven |
| Q / E | Draaien |
| Muiswiel | Zoomen |
| Middelste muisknop slepen | Schuiven |
| 1 / 2 / 3 | Tijd x10 / x20 / x40 (alleen om te testen) |

## Hoe het werkt

- **Tijd:** het spel loopt 20 keer sneller dan het echt. Alles versnelt evenveel, dus de verhoudingen kloppen: een kruisraket doet 850 km/u, een fregat 55 km/u.
- **Radarhorizon:** een kustradar op 30 m ziet een kruisraket op 30 m pas op zo'n 45 km. De AWACS en de jagers kijken van grote hoogte en zien ze veel eerder.
- **Drie niveaus van zicht:** de EWR ziet alleen *dat* er iets is, de AWACS ziet *wat* het is, en alleen een vuurleidingsradar (SAM, fregat, jagers) geeft een spoor om op te schieten. Sporen worden gedeeld: het fregat kan schieten op wat de jagers zien.
- **ARM's** vliegen af op een radar die aanstaat. Zet die radar op tijd uit (R) en de ARM mist, maar dan ziet die eenheid zelf ook niets meer.
- **Golven:** elke 90 echte seconden komt een golf uit het noorden, steeds groter. Vanaf golf 2 zitten er ARM's en koppels vijandelijke jagers bij.
- **Budget en bouwen:** je begint met 500 mln. Elke basis levert per uur speltijd (Leeuwarden en Den Helder 100, Rotterdam 150), minder als hij beschadigd is. Klik op een basis om te bouwen: in Leeuwarden koppels jagers (160 mln) en AWACS (400), in Den Helder fregatten (600), en overal SAM-batterijen (250). Het geld gaat er meteen af; annuleren geeft het terug. Nieuwe vliegtuigen staan op de grond en nieuwe schepen liggen in de haven, tot je ze een opdracht geeft.
- **Landen en aanmeren:** vliegtuigen tanken en herladen alleen op de grond, schepen herladen alleen in de haven. SAM's herladen op hun plek. Op de grond staat de radar uit en schiet een vliegtuig niet. Een kruisraket op een basis raakt met de helft kans ook elk toestel dat daar staat, en valt de basis, dan gaat alles wat erop staat mee. Alles tegelijk laten landen tijdens een golf is dus riskant.
- **Brandstof:** een koppel jagers kan 2,5 uur speltijd vliegen (7,5 minuut echt), met de extra tank 4 uur, en een AWACS 8 uur. Bij bijna lege tanks keren ze zelf terug, en als ze vol en geladen zijn, gaan ze zelf terug naar hun patrouille.
- **Bewapening (op de grond te kiezen):** middellange afstand (3 raketten per toestel, 80 km), lange afstand (2 per toestel, 140 km, minder trefkans) of een extra brandstoftank (2 per toestel, 80 km, langer in de lucht). Na wisselen laadt de basis de nieuwe raketten, 1 per 2 minuten speltijd.
- **Koppels wijzigen:** een vlucht heeft 1 tot 4 toestellen. Splitsen verdeelt hem in tweeën. Samenvoegen kan met dezelfde bewapening, als ze op dezelfde basis staan of in de lucht binnen 20 km van elkaar vliegen. Raketten gaan mee met hun toestel.
- **Doelen kiezen:** een opgegeven doel krijgt voorrang, ook als een ander er al op schiet. In het paneel staan de vuurklare doelen binnen bereik als knoppen, en met "Doel loslaten" kiest de eenheid weer zelf.
- **Vijandelijke jagers** jagen op je AWACS. Met een passieve sensor zien ze van ver (450 km) welke radars zenden, maar niet wat stil hangt. Een AWACS die zendt, is voor hen dus een baken. Zet je zijn radar uit, dan moeten ze hem met hun eigen radar vinden, en die reikt maar zo'n 180 km. Dan zie jij wel de laagvliegende kruisraketten pas veel later. Zodra de AWACS de jagers ziet, krijg je een waarschuwing met hoe ver ze zijn en hoe snel ze er kunnen zijn. Je SAM's, het fregat en je jagers schieten ook op vijandelijke jagers. Een koppel bestaat uit twee toestellen; elke treffer kost er één.

## Mappen

```
scripts/sim/sim.gd          simulatie (autoload "Sim"): vaste stappen, radar, wie wat ziet
scripts/sim/geo.gd          lengte/breedte naar km, radarhorizon
scripts/sim/production.gd   bouwen op bases: wat het kost en hoe lang het duurt
scripts/sim/flights.gd      koppels splitsen en samenvoegen, bewapening wisselen
scripts/units/unit.gd       een eenheid: beweging, wapens en het beeld
scripts/units/missile.gd    raketten: vliegen, onderscheppen, inslaan
scripts/units/unit_factory.gd  alle eenheidstypes en hun getallen (hier stel je bij)
scripts/units/unit_models.gd   eenvoudige 3D-modellen op ware grootte
scripts/ai/red_ai.gd        de aanvaller: golven kruisraketten, ARM's en jagers die op de AWACS jagen
scripts/world/scenario.gd   waar de blauwe eenheden staan
scripts/world/map_builder.gd   bouwt de kaart uit data/noordzee.json
scripts/world/land.gd       weet waar land is (om SAM's op land en schepen op zee te zetten)
scripts/view/               camera, schermteksten, symbolen, lijnen
scripts/view/unit_panel.gd  het infopaneel van de selectie
scripts/view/unit_preview.gd   het draaiende model in dat paneel (eigen kleine 3D-wereld)
scripts/view/select_box.gd  de sleepbox
scripts/view/order_lines.gd lijnen naar bestemming en doel van de selectie
tests/input_test.gd         test de besturing met nagemaakte muisklikken
tests/feature_test.gd       test bouwen, landen, brandstof, bewapening, koppels en doelen
tools/build_map.py          maakt een kaart voor een ander theater
```

De simulatie (`sim.gd`, `unit.gd`, `missile.gd`) rekent alleen met getallen; het beeld leest die alleen uit. Zo kan de simulatie later op een server draaien voor multiplayer.

## Testen zonder te spelen

```
# 3 uur speltijd simuleren zonder beeld en de uitslag printen
godot --headless --path . -- --autotest

# hetzelfde, maar met een "slimme speler" die de AWACS-radar uitzet als er vijandelijke jagers binnen 300 km zijn
godot --headless --path . -- --autotest --slim

# klikken, slepen, Shift-klik, rechterklik (ook op een basis en een vijand), R en een paneelknop testen (heeft een venster nodig)
godot --path . -- --inputtest

# bouwen, landen, aanmeren, brandstof, bewapening, splitsen, samenvoegen en doelen testen
godot --headless --path . -- --featuretest

# schermafbeelding na 50 minuten speltijd, ingezoomd bij het fregat
godot --path . -- --shot=shot.png --warmup=3030 --cam=54.1,4.4,180 --select="Fregat Noord"

# meer opties voor schermafbeeldingen: meerdere eenheden, een sleepbox in pixels, en een rechterklik
godot --path . -- --shot=box.png --warmup=4950 --cam=54.2,4.9,420 --box=895,660,1070,735 --move=1000,350 --after=400

# bij de start iets bouwen, en een doel opgeven
godot --path . -- --shot=bouw.png --warmup=1500 --cam=53.25,5.7,60 --queue="Vliegbasis Leeuwarden:koppel" --select="Koppel 3"
godot --path . -- --shot=jacht.png --warmup=4200 --cam=54.5,5.0,300 --select="Koppel 2" --attack="Koppel 2>Rood koppel 1" --after=300
```

Uitslag op 1 december 2026 (3 uur speltijd, 6 golven), nog zonder brandstof:

| | Niets doen | AWACS-radar uit bij gevaar (`--slim`) |
| --- | --- | --- |
| AWACS | neergeschoten in golf 2 | overleeft |
| Kruisraketten eerst gezien (mediaan) | 124 km van hun doel | 242 km |
| Inslagen | 3 | 3 |

Met een AWACS die altijd zendt en niet wordt aangevallen, was dat 376 km. Radar aan of uit is dus een echte afweging.

Sinds er brandstof is, gaan zonder speler beide koppels jagers rond 02:14 tegelijk tanken, juist als golf 5 aankomt. Dan valt Vliegbasis Leeuwarden, met de toestellen die erop staan (5 inslagen zonder speler, 4 met `--slim`). Een speler laat de koppels om beurten tanken.

## Een ander theater maken

`tools/build_map.py` zet kustlijnen om naar een kaartbestand. Kies een middelpunt en de grootte in km:

```
pip install shapely mapbox-earcut numpy
python tools/build_map.py ne_10m_land.geojson ne_10m_lakes.geojson data/oost_chinese_zee.json \
    --name "Oost-Chinese Zee" --lat 28.5 --lon 125.5 --half-x 550 --half-z 500
```

De geojson-bestanden staan op https://github.com/nvkelso/natural-earth-vector (map `geojson`). Zet daarna `MAP_PATH` in `scripts/main.gd` op het nieuwe bestand en pas `scenario.gd` aan.

## Exporteren

Neem bij het exporteren `*.json` op onder Resources > Filters to export non-resource files, anders ontbreekt de kaart.

## Volgende stappen

- Vijandelijke jagers die bekende SAM-zones mijden: dan wordt een SAM met de radar uit een hinderlaag
- Staande orders (vuren vrij/vast, radar alleen bij contact) en missies voor je eigen jagers
- Bevoorrading en commandocapaciteit uit het design document: raketten die geld kosten, en een maximum aan eenheden
- Schepen laten varen om land heen (nu varen ze rechtdoor)
- Bommenwerpers die de kruisraketten afvuren
- Echte 3D-modellen in plaats van blokjes, op dezelfde schaal
- Multiplayer: de simulatie op een server
- iets unieks vinden

Kaartdata: Natural Earth, publiek domein.

## Modellen

Alle 3D-modellen in dit project zijn met de hand in code gebouwd (`scripts/units/unit_models.gd`):
primitieven op ware schaal, geen externe bestanden. Ze zijn dus eigen werk en er rusten geen
licentievoorwaarden van derden op. Komen er later modellen bij van bijvoorbeeld Kenney (CC0), dan
staat de bron en de licentie hieronder per bestand vermeld; modellen met onduidelijke rechten komen
er niet in.
