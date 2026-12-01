# Moderne RTS: prototype fase 1

Een luchtverdedigingsprototype boven de Noordzee(en later andere plekken), op ware schaal. Het is fase 1 uit het design document: kun je met radar, SAM's en jagers golven kruisraketten tegenhouden, en is het spannend om je radar aan of uit te zetten?

Getest met **Godot 4.7.2**.

## Starten

1. Open Godot en kies **Import**, selecteer `project.godot`.
2. Druk op **F5**.

## Wat je ziet

- **De kaart** is de echte Noordzee: kustlijnen van Natural Earth, omgerekend naar kilometers. 1 Godot-eenheid = 1 km. Het raster heeft vakken van 100 km.
- **Blauw** is van jou: vierkantjes staan op land of zee, rondjes vliegen. **Rood** is de vijand. **Geel** is een onbekend contact: de radar ziet iets, maar weet niet wat.
- **Zoom** traploos van het hele theater tot één schip van 150 meter. Dichtbij zie je de modellen op ware grootte, ver weg symbolen.
- **Raketten** vliegen echt over de kaart, met een spoor. Witte sporen zijn jouw onderscheppers.
- **Ringen** om een radar: de lichte ring is waar hij vliegtuigen ziet, de cyaan ring waar hij laagvliegende kruisraketten ziet. Die is veel kleiner door de radarhorizon. De oranje ring is het wapenbereik van wat je geselecteerd hebt.

## Besturing

| Toets | Wat |
| --- | --- |
| Linkerklik | Eenheid selecteren |
| Rechterklik | Geselecteerde eenheid verplaatsen (fregat, jagers, AWACS) |
| Tab | Volgende eenheid |
| R | Radar aan/uit |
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
- **Golven:** elke 90 echte seconden komt een golf uit het noorden, steeds groter. Vanaf golf 2 zitten er ARM's bij.

## Mappen

```
scripts/sim/sim.gd          simulatie (autoload "Sim"): vaste stappen, radar, wie wat ziet
scripts/sim/geo.gd          lengte/breedte naar km, radarhorizon
scripts/units/unit.gd       een eenheid: beweging, wapens en het beeld
scripts/units/missile.gd    raketten: vliegen, onderscheppen, inslaan
scripts/units/unit_factory.gd  alle eenheidstypes en hun getallen (hier stel je bij)
scripts/units/unit_models.gd   eenvoudige 3D-modellen op ware grootte
scripts/ai/red_ai.gd        de aanvaller: golven kruisraketten en ARM's
scripts/world/scenario.gd   waar de blauwe eenheden staan
scripts/world/map_builder.gd   bouwt de kaart uit data/noordzee.json
scripts/view/               camera, schermteksten, symbolen, lijnen
tools/build_map.py          maakt een kaart voor een ander theater
```

De simulatie (`sim.gd`, `unit.gd`, `missile.gd`) rekent alleen met getallen; het beeld leest die alleen uit. Zo kan de simulatie later op een server draaien voor multiplayer.

## Testen zonder te spelen

```
# 3 uur speltijd simuleren zonder beeld en de uitslag printen
godot --headless --path . -- --autotest

# schermafbeelding na 50 minuten speltijd, ingezoomd bij het fregat
godot --path . -- --shot=shot.png --warmup=3030 --cam=54.1,4.4,180 --select="Fregat Noord"
```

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

- Schepen laten varen om land heen (nu varen ze rechtdoor)
- Brandstof voor vliegtuigen
- Vijandelijke vliegtuigen en bommenwerpers die de kruisraketten afvuren
- Echte 3D-modellen in plaats van blokjes, op dezelfde schaal
- Multiplayer: de simulatie op een server
- iets unieks vinden
Kaartdata: Natural Earth, publiek domein.
