# Design document: moderne RTS met theaters over de hele wereld

Kopie van het levende design document op claude.ai (1 december 2026). Bij verschillen geldt de online versie.

## Visie

Een multiplayer-RTS waarin je een modern leger opbouwt en inzet op land, op zee en in de lucht, op theaters over de hele wereld, zoals de Noordzee en Oost-Azië. Bouwen en produceren voelt als Command & Conquer. De diepgang komt uit radar, sensoren en raketten, zoals in Air Defender en DCS, maar met versimpelde getallen. Je wint met slimmere keuzes, niet met sneller klikken.

**Vijf ontwerppijlers**

1. **Ware verhoudingen, simpele getallen.** Afstanden, snelheden en groottes kloppen zo veel mogelijk met het echt. De speler ziet afgeronde waarden.
2. **Je ziet alles bewegen.** Elke eenheid is een model dat echt rijdt, vaart en vliegt, zoals in WarCommand op Roblox. Geen tellers die van vak naar vak springen, zoals in Hearts of Iron.
3. **Informatie is het halve gevecht.** Je ziet alleen wat je sensoren zien, en wie zendt, wordt gezien.
4. **Alles heeft een tegenhanger.** Geen eenheid wint in haar eentje; combinaties winnen.
5. **Keuzes boven klikken.** Eenheden voeren orders zelf uit. Jij bepaalt wat, waar en wanneer.

## Kernloop

Het hele potje draait dezelfde lus: zien, kiezen, handelen, en een economie die de volgende ronde voedt.

```
Zien (radar, sonar, drones) -> Beeld (van stip tot doel) -> Kiezen (waar, wat en wanneer)
      ^                                                              |
      |                                                              v
Economie (budget, bevoorrading) <- Gevolgen (verliezen, locaties) <- Handelen (missies en orders)
                                                                     |
                                                     je radar en aanvallen verraden je -> Tegenstander ziet jou
```

Kiezen is het hart; de rest van het spel bestaat om die keuze interessant te maken. Wat je doet, zoals een radar aanzetten of aanvallen, wordt meteen het beeld van je tegenstander.

## Theaters

Het spel speelt op losse theaterkaarten: regio's waar een modern conflict denkbaar is. Elk potje speelt op één theater. De regels blijven gelijk, maar elk theater heeft een eigen karakter.

| Theater | Karakter | Wat het bijzonder maakt |
| --- | --- | --- |
| Noordzee en Noorse Zee | Compact, veel zee, olie- en gasplatforms | Platforms als inkomen, fjorden om schepen in te verbergen, korte afstanden |
| Oost-Azië | Eilandketens en zeestraten; verdeeld over drie kaarten | Eilanden innemen, lange afstanden voor raketten |
| Oostzee | Klein en ondiep, omringd door land | Alles ligt binnen raketbereik; nergens is het veilig |
| Perzische Golf en Straat van Hormuz | Smal water, woestijnkust, olie | Mijnen en snelle aanvalsboten in een nauwe doorgang |
| Noordelijke IJszee en GIUK-gat | Koud, open oceaan | Onderzeeërjacht en konvooien over de oceaan |

Niet elk theater hoeft symmetrisch te zijn. Op de Noordzee kan de ene kant de kust verdedigen terwijl de andere van over zee komt, met versterkingen vanaf de kaartrand.

Elke kaart is op ware schaal: afstanden, kustlijnen en eilanden kloppen met het echt. Daarom is een theater een uitsnede van ongeveer 600 tot 1000 km die in één potje past, en niet een groot gebied dat is gekrompen.

**Oost-Azië: drie aansluitende kaarten**

Grotendeels zee, dus marine en luchtmacht dragen het spel. Op land vecht je om eilanden, kuststroken en olievelden. Van Japan tot noord-Indonesië is op ware schaal te groot voor één potje, dus het gebied wordt verdeeld in drie kaarten: de Oost-Chinese Zee met de Ryukyu-eilanden, de Zuid-Chinese Zee, en Malakka met Borneo.

| Gebied | Rol in het spel |
| --- | --- |
| Japanse hoofdeilanden | Thuisregio kant A: industrie, vliegbases, havens |
| Oostkust China (Shanghai tot Fujian) | Thuisregio kant B: industrie, havens, raketbrigades |
| Ryukyu-eilanden en Okinawa | Keten van voorposten: radar en SAM's op kleine eilanden, het eerste strijdtoneel |
| Zuid-Chinese Zee en eilandjes | Kleine, kwetsbare vliegveldjes die veel bereik geven |
| Noord-Borneo en de Straat van Malakka | Olie- en gasvelden en handelsroutes: de belangrijkste bron van inkomen buiten je thuisregio |
| Taiwan, Korea, Filipijnen | Status nog te beslissen: bespeelbaar, neutraal of weggelaten (zie Open vragen) |

**Zeestraten als knelpunten.** De Straat van Tsushima, de Straat van Miyako, de Straat van Luzon en de Straat van Malakka zijn de doorgangen tussen de zeeën. Wie ze bewaakt met onderzeeërs, mijnen of kustraketten, bepaalt waar de vijandelijke vloot heen kan.

**Noordzee en Noorse Zee**

De compactste kaart: alles ligt dicht bij elkaar, dus radars, SAM's en raketten bestrijken grote delen van de kaart. De olie- en gasvelden midden op zee zijn de inzet.

| Gebied | Rol in het spel |
| --- | --- |
| Nederlandse, Belgische en Duitse kust | Havens en vliegbases; thuisregio van de verdediger |
| Groot-Brittannië | Radarketen langs de kust en vliegbases in het westen |
| Olie- en gasvelden op zee | Platforms als inkomen en als voorpost voor een radar |
| Noorwegen en de fjorden | Bergen voor radars, fjorden om schepen te verbergen |
| Skagerrak | Toegang tot de Oostzee; een knelpunt |
| Noorse Zee in het noorden | Waar de aanvaller binnenkomt met onderzeeërs, bommenwerpers en vloot |

**Bouwlocaties.** Elke kaart heeft vaste locaties: steden, vliegvelden, havens, olievelden en heuveltoppen. Alleen daar bouw je, en wie ze houdt, verdient eraan. Neutrale locaties neem je in met troepen.

## Beeld en schaal

Elke eenheid is een 3D-model dat je over de kaart ziet bewegen, op ware verhoudingen. Inzoomen toont het detail, uitzoomen het overzicht, en de beweging gaat altijd door.

- **Traploos zoomen.** Van één fregat in de golven tot het hele theater, zoals in Supreme Commander. Ver uitgezoomd wordt een model een symbool, zodat je het blijft zien. Dat symbool beweegt op dezelfde plek en met dezelfde snelheid.
- **Echte groottes.** Een vliegdekschip is groter dan een fregat, een jet groter dan een raket. Op een kaart van 600 km is een schip van 150 meter kleiner dan een pixel; daarom het symbool als je ver weg bent.
- **Alles in beweging.** Vliegtuigen stijgen op en landen, konvooien varen, raketten zie je vliegen en onderscheppingen zie je gebeuren. Radar- en wapenbereik staan als ringen op de kaart.
- **Eenheden en modellen.** Schepen zijn één op één, vliegtuigen vliegen per koppel van twee, en grondtroepen per groep van een paar voertuigen die je allemaal ziet rijden.
- **Zicht blijft de regel.** Je ziet alles bewegen wat je sensoren zien. Een vaag contact is een stip met een onzekerheidscirkel, geen model.

## Facties

Twee asymmetrische kanten: de ene speelt met weinig dure eenheden, de andere met massa en raketten. Zoals GDI en Nod in C&C moeten ze anders voelen, maar eerlijk tegen elkaar zijn. Elk theater geeft ze een eigen plek: in Oost-Azië zit de coalitie op de Japanse eilanden en de continentale macht aan de Chinese kust; op de Noordzee verdedigt de coalitie de kust en komt de continentale macht uit het noorden. De werknamen zijn neutraal; of je echte landen gebruikt, staat bij Open vragen.

| | Maritieme coalitie | Continentale macht |
| --- | --- | --- |
| Speelstijl | Weinig, duur en sterk | Veel, goedkoop en in massa |
| Sterk in | Onderzeeërs, stealthjagers, vlootluchtverdediging, AWACS | Ballistische en kruisraketten, langeafstands-SAM's, groot landleger |
| Zwak in | Elk verlies doet pijn; weinig vliegbases, dus kwetsbaar voor raketaanvallen | Zwakker onder water; raketten zijn duur en snel op |
| Unieke mechaniek | Bondgenootversterking: later in het potje een vliegdekschipgroep oproepen | Verzadigingssalvo: veel raketten tegelijk afvuren om afweer te overbelasten |
| Typische winst | Vijandelijke radars uitschakelen en dan ongezien toeslaan | Zoveel vuren dat de afweer van de vijand opraakt |

## Basis en economie

Je basis is een netwerk van installaties op vaste bouwlocaties; wie meer locaties houdt, verdient meer en reikt verder. Er zijn drie grondstoffen, meer niet.

**Grondstoffen**

- **Budget:** inkomen per minuut uit steden, industrie en olievelden die je controleert. Hiermee koop je eenheden en gebouwen.
- **Bevoorrading:** munitie en brandstof samen. Depots maken het, havens en vliegvelden verdelen het. Een eenheid zonder bevoorrading herlaadt en tankt niet. Raketten kosten het meest.
- **Commandocapaciteit:** het maximale aantal eenheden. Je verhoogt het met je hoofdkwartier en commandoposten.

**Installaties**

| Installatie | Wat het doet | Waar |
| --- | --- | --- |
| Hoofdkwartier | Startpunt, commandocapaciteit; kwijt is verloren | Thuisregio |
| Vliegbasis | Bouwt en herbewapent vliegtuigen; bepaalt hoe ver je jets komen | Vliegveldlocaties |
| Marinehaven | Bouwt schepen en bevoorraadt de vloot | Havenlocaties |
| Legerbasis | Bouwt grondtroepen en amfibische eenheden | Land |
| Raketdepot | Bouwt raketwerpers en raketten | Land |
| EWR-station | Ziet heel ver, maar laagvliegers pas laat | Land; op een heuveltop verder |
| SAM-site | Luchtverdediging van een gebied | Land |
| Bevoorradingsdepot | Maakt en verdeelt bevoorrading | Land of haven |
| Commandopost | Meer commandocapaciteit en een datalink die sensorbeelden deelt | Land |

**Bevoorradingslijnen.** Op land loopt bevoorrading automatisch over wegen tussen je locaties. Over zee varen konvooien, en die kan de vijand onderscheppen met onderzeeërs en vliegtuigen. Een afgesneden eiland houdt het nog even vol en raakt dan leeg. Zo wordt logistiek een doel, niet alleen een getal.

**Uitbreiden.** Een neutraal of vijandelijk eiland neem je in door er troepen aan land te zetten. Daarna bouw je er een radar, SAM of vliegveldje: elk eiland verschuift je bereik en je zicht.

## Eenheden

Ongeveer 25 eenheden in vier groepen, elk met een duidelijke rol, iets waar ze sterk tegen zijn en iets wat ze verslaat. Beide facties hebben dezelfde rollen, met andere sterktes.

**Land**

| Eenheid | Rol | Sterk tegen | Zwak tegen |
| --- | --- | --- | --- |
| Infanterie | Eilanden innemen en houden | Infanterie | Artillerie, aanvalshelikopters |
| Tank | Doorbraak op land | Infanterie, voertuigen | Aanvalshelikopters, antitankteams |
| Raketartillerie | Vuursteun op afstand | Troepen, gebouwen | Luchtaanvallen, tegenvuur |
| SHORAD (korte afstand) | Beschermt tegen laagvliegers | Helikopters, drones, kruisraketten | Grondtroepen, artillerie |
| Langeafstands-SAM | Luchtruim ontzeggen | Vliegtuigen op hoogte | SEAD, laagvliegende raketten |
| Kustraketbatterij | Schepen bestoken vanaf land | Schepen | Luchtaanvallen, kruisraketten |

**Zee**

| Eenheid | Rol | Sterk tegen | Zwak tegen |
| --- | --- | --- | --- |
| Fregat | Escorte en onderzeebootbestrijding | Onderzeeërs | Raketsalvo's |
| Luchtverdedigingsdestroyer | Vlootluchtverdediging, ziet ver | Vliegtuigen, raketten | Onderzeeërs, verzadiging |
| Onderzeeër | Onzichtbaar toeslaan op schepen | Schepen, konvooien | Fregatten, patrouillevliegtuigen |
| Amfibisch schip | Troepen naar eilanden brengen | Niets | Alles, heeft escorte nodig |
| Konvooi | Bevoorrading over zee | Niets | Onderzeeërs, aanvalsvliegtuigen |
| Vliegdekschip (laat in het potje) | Varende vliegbasis | Geeft bereik | Onderzeeërs, raketten; heel duur |

**Lucht**

| Eenheid | Rol | Sterk tegen | Zwak tegen |
| --- | --- | --- | --- |
| Jager | Luchtoverwicht, onderscheppen | Bommenwerpers, AWACS, helikopters | SAM's, stealthjagers |
| Stealthjager | Als eerste zien en schieten | Jagers, AWACS | Weinig wapens, duur; EWR ziet hem vaag |
| SEAD-vliegtuig | Radars uitschakelen | SAM's met radar aan | Jagers; SAM's met radar uit |
| Aanvalsvliegtuig | Raketten afvuren van ver | Schepen, bases | Jagers |
| AWACS | Vliegende radar die laag kan kijken | Niets, maar ziet alles | Jagers, langeafstands-SAM's |
| Patrouillevliegtuig | Onderzeeërs opsporen | Onderzeeërs | Jagers |
| Aanvalshelikopter | Grondsteun | Tanks, infanterie | SHORAD |
| Verkenningsdrone | Goedkoop kijken | Niets | Alles, maar is goedkoop |

**Raketten**

Raketten zijn munitie die je bouwt en opslaat. Ze verschijnen als eigen contact op de radar en kunnen worden neergeschoten.

| Raket | Eigenschap | Gebruik tegen | Gestopt door |
| --- | --- | --- | --- |
| Kruisraket | Laag, langzaam, precies; onder de radar | Bases, schepen, radars | SHORAD, jagers met AWACS |
| Ballistische raket | Hoog, snel, moeilijk te stoppen, duur | Vliegbases, havens | Raketafweer, beperkt aantal schoten |
| Antischipraket | Zoekt zelf zijn doel op zee | Schepen | Vlootluchtverdediging |
| Antiradarraket | Vliegt op een zendende radar af | SAM's, EWR's | Radar op tijd uitzetten |

## Sensoren en informatie

Je ziet alleen wat je sensoren zien, en een sensor die zendt, verraadt zichzelf. Dit is wat het spel onderscheidt van andere RTS'en.

**Drie niveaus van zicht.** Elk contact heeft een niveau, en alleen het laatste laat je schieten.

1. **Contact:** er is iets, ongeveer daar. Een stip met een onzekerheidscirkel.
2. **Geïdentificeerd:** je weet wat het is, bijvoorbeeld een jager of een fregat.
3. **Vuurklaar:** precies genoeg om op te schieten.

**Sensoren**

| Sensor | Bereik | Ziet laagvliegers | Hoogste niveau | Bijzonderheid |
| --- | --- | --- | --- | --- |
| EWR | Heel groot | Nee | Contact | Ziet ook stealth, maar vaag |
| SAM-radar | Middel | Beperkt | Vuurklaar | Moet aanstaan om te schieten |
| AWACS | Groot | Ja | Geïdentificeerd | Duur en kwetsbaar |
| Scheepsradar | Middel | Tot de horizon | Vuurklaar | Beweegt mee met de vloot |
| Passieve sensor | Groot | n.v.t. | Contact | Ziet alleen zendende radars, verraadt zichzelf niet |
| Sonar en patrouillevliegtuig | Klein | n.v.t. | Contact | Enige manier om onderzeeërs te vinden |
| Drone en verkenning | Klein | Ja | Geïdentificeerd | Goedkoop, gaat snel verloren |

**Radarhorizon.** Wat laag vliegt, zie je pas van dichtbij. Kruisraketten en laagvliegende aanvallers kruipen daaronder door. Een radar op een heuveltop of in een AWACS kijkt verder.

**Radar aan of uit.** Elke radar heeft drie standen: aan, alleen bij contact, of uit. Aan betekent dat je ziet, maar ook dat passieve sensoren en antiradarraketten je vinden. Uit betekent onzichtbaar, maar blind, tenzij een ander je beeld deelt.

**Datalink.** Wat één eenheid ziet, zien alle eenheden in bereik van een commandopost of AWACS. Schiet de AWACS neer en de vijand krijgt gaten in zijn beeld.

**Storen.** Een stoorzender maakt contacten vager en verkort het bereik van vijandelijke radars in een kegel. Maar hij verraadt wel uit welke richting hij komt.

**Misleiding (later).** Lokdoelen en nep-SAM-sites laten de vijand raketten verspillen.

## Getallen versimpeld

Snelheid en bereik staan in echte, afgeronde waarden, zodat de verhoudingen kloppen. Zichtbaarheid en taaiheid zijn een cijfer van 1 tot 10. Daarnaast heeft elke eenheid kosten en een bouwtijd.

1. **Snelheid** in km/u.
2. **Zicht:** hoe ver de sensoren kijken, in km.
3. **Wapenbereik** in km.
4. **Zichtbaarheid (1 tot 10):** hoe ver anderen hém zien. Stealth is een lage zichtbaarheid.
5. **Taaiheid (1 tot 10):** hoeveel treffers hij overleeft.

**Voorbeeld (afgeronde voorstelwaarden)**

| Stat | Luchtverdedigingsdestroyer | Stealthjager | Kruisraket |
| --- | --- | --- | --- |
| Snelheid | 55 km/u | 1.000 km/u | 850 km/u |
| Zicht | 300 km | 150 km | 20 km |
| Wapenbereik | 150 km | 120 km | 1.000 km vliegbereik |
| Zichtbaarheid | 9 | 2 | 3 |
| Taaiheid | 8 | 3 | 1 |

**Gevechtsregels**

- **Trefkans in ronde stappen.** Elk wapen heeft een basiskans, bijvoorbeeld 70%. Stealth en storen halen er een vaste stap af. De interface toont de kans voordat je schiet; er zijn geen verborgen formules.
- **Afweer telt schoten.** Een destroyer of SAM heeft een voorraad onderscheppers en kan er een vast aantal tegelijk afvuren. Komen er meer raketten dan hij kan stoppen, dan glippen er door. Zo wordt een keuze rekenbaar: hun destroyer heeft 8 schoten, dus ik stuur er 12.
- **Bereik als ringen.** Wapen- en sensorbereik staan als ringen op de kaart. Je ziet direct of je binnen bereik bent, zonder te rekenen.

## Tempo en multiplayer

Zonder pauze werkt het omdat eenheden zelf handelen binnen jouw orders. Jij geeft opdrachten en regels, de eenheden voeren ze uit, en jij houdt tijd over voor de grote keuzes.

**Tijdschaal: één versnelling voor alles (voorstel).** Het spel loopt 20 keer sneller dan het echt: één echte minuut is twintig minuten speltijd. Omdat alles even veel versneld wordt, blijven de verhoudingen kloppen; een jet is ook in het spel zo'n 15 keer sneller dan een schip. Een potje duurt 30 tot 60 minuten.

| Eenheid | Echte snelheid (ongeveer) | Afstand per echte minuut |
| --- | --- | --- |
| Onderzeeër | 35 km/u | 12 km |
| Tank | 40 km/u | 13 km |
| Schip | 55 km/u | 18 km |
| Helikopter | 250 km/u | 83 km |
| Kruisraket | 850 km/u | 283 km |
| Jet | 900 km/u | 300 km |
| Ballistische raket | 6.000 km/u gemiddeld | 2.000 km |

Over een kaart van 600 km doet een vloot zo'n half uur, een jet twee minuten en een ballistische raket twintig seconden. De plek van je vloot is dus een grote keuze die je vroeg maakt, en tegen snelle raketten helpen vooral staande orders en automatische afweer. De factor 20 kan na testen omhoog of omlaag, maar blijft voor alles gelijk.

**Missies voor vliegtuigen.** Je stuurt vliegtuigen niet met de hand. Je geeft een missie, zoals patrouille, onderscheppen, aanval, SEAD, escorte of verkenning. De vlucht stijgt op, voert de missie uit, keert terug en herbewapent zichzelf.

**Staande orders.** Per eenheid of groep stel je drie dingen in:

- **Vuren:** vrij, alleen terugvuren, of niet vuren.
- **Radar:** aan, alleen bij contact, of uit.
- **Bij schade:** standhouden of terugtrekken.

**Waarschuwingen met aftelling.** Een melding zegt wat er komt en wanneer, bijvoorbeeld: 4 kruisraketten, 90 seconden tot Okinawa. Zo heb je tijd om te reageren zonder pauze.

**Modi**

| Modus | Spelers | Waarom |
| --- | --- | --- |
| Duel | 1 tegen 1 | Het competitieve hart van het spel |
| Team | 2 tegen 2 of 3 tegen 3 | Elke speler kiest een commando (lucht, zee of land) en het team deelt budget |
| Tegen de AI | 1 tot 3 spelers | Oefenen en samen tegen de computer |

De rolverdeling in teams is een sterk idee: één speler doet de luchtverdediging, een ander de vloot. Dan moet je echt overleggen, zoals in een echte staf.

## Verloop van een potje

Je wint met overwinningspunten uit strategische locaties, of direct door het vijandelijke hoofdkwartier te vernietigen. Zo loont het om de kaart te beheersen en niet alleen om hard aan te vallen.

1. **Opening (0 tot 5 minuten).** Hoofdkwartier, eerste vliegbasis en haven, EWR's neerzetten, verkenners uitsturen. De eerste keuze: snel uitbreiden naar eilanden en platforms, of eerst je luchtverdediging op orde.
2. **Uitbreiden (5 tot 20 minuten).** Neutrale locaties innemen, bevoorradingslijnen leggen, eerste gevechten in de lucht en eerste onderzeeërs op jacht.
3. **Middenspel (20 tot 40 minuten).** Grote operaties: SEAD gevolgd door een aanval op vliegbases, onderzeeërs op konvooien, amfibische landingen.
4. **Eindspel.** Doorbreken naar de thuisregio van de vijand, of je voorsprong in punten vasthouden tot de tijd om is.

**Winvoorwaarden (voorstel)**

- **Punten:** elke strategische locatie (zeestraat, eiland, olieveld, grote haven) levert punten per minuut. Wie als eerste de grens haalt, wint.
- **Knock-out:** het vijandelijke hoofdkwartier vernietigen wint direct.
- **Tijdslimiet:** na 60 minuten wint wie de meeste punten heeft.

## Techniek

Godot is een goede keuze, zeker omdat je het al kent. De grootste technische beslissing is de netcode, en de aanbeveling is een server die het spel simuleert.

**Netcode**

| Aanpak | Hoe het werkt | Voordeel | Nadeel |
| --- | --- | --- | --- |
| Server simuleert (aanbevolen) | Een server rekent het spel uit en stuurt elke speler alleen wat die ziet | Eenvoudiger; eerlijke fog of war, want valsspelen met een kaarthack kan niet | Meer dataverkeer; past bij honderden eenheden, niet duizenden |
| Lockstep | Alle spelers rekenen hetzelfde spel en sturen alleen hun commando's | Weinig dataverkeer, duizenden eenheden mogelijk | Simulatie moet op elke pc exact gelijk zijn; dat vraagt vaste-kommarekenen en desyncs zijn lastig te vinden; elke speler heeft de hele kaart in het geheugen |

Voor een spel waarin informatie het halve gevecht is, telt dat eerlijke zicht zwaar: met lockstep kan een valsspeler de hele kaart zien.

**Verder**

- **Simulatie los van beeld.** Het spel rekent in vaste stappen, bijvoorbeeld 10 per seconde. Het beeld vult de tussenstappen in, zodat je elke eenheid soepel ziet bewegen.
- **3D-kaart met echte modellen.** Een 3D-wereld met traploze zoom en symbolen op afstand (zie Beeld en schaal). In het prototype volstaan simpele blokvormen; echte modellen komen later.
- **Grote kaart op ware schaal.** Het prototype rekent met 1 Godot-eenheid = 1 km. Zo blijft een kaart van 1000 km nauwkeurig tot op centimeters, zonder speciale build. Pas bij een veel grotere kaart is Godots build met dubbele precisie nodig.
- **Veel eenheden tegelijk.** Teken gelijke modellen in één keer met Godots MultiMesh, en geef verre eenheden minder detail.
- **Bewegen.** Vliegtuigen en raketten vliegen vrij door de lucht; schepen en grondtroepen zoeken een route over een raster van zee en land.
- **Dedicated server.** Godot kan zonder beeld draaien, dus dezelfde code werkt als server.

## Scope en roadmap

Begin met alleen de luchtverdediging en bouw pas verder als die spannend blijkt. Elke fase eindigt met een poort: haal je die niet, dan pas je het ontwerp aan voordat je verder bouwt.

| Fase | Inhoud | Poort om verder te gaan |
| --- | --- | --- |
| 1. Prototype | Eén klein kaartje; EWR, SAM, jagers; golven kruisraketten tegen de AI | Radar aan of uit voelt spannend |
| 2. Vertical slice | Stuk van de Noordzee; 1 tegen 1 online; basis bouwen; kern van de eenheden | Testers willen nog een potje |
| 3. Early Access | Hele Noordzee; alle eenheden; teams met rollen; AI-tegenstander | Balans en server houden stand |
| 4. Volledig spel | Meer theaters (Oost-Azië, Oostzee); ranglijsten; campagne als optie | |

De fasen hebben nog geen datums; die hangen af van hoeveel tijd je erin steekt. De Noordzee staat erin als eerste theater, zoals voorgesteld bij Open vragen.

## Open vragen

- [ ] Welk theater eerst? Voorstel: de Noordzee, omdat die compact is en snel speelbaar.
- [ ] Is een tijdsfactor van 20 goed, of liever sneller zodat vloten vaker bewegen?
- [ ] Echte landen en wapennamen, of fictieve? Echte namen voelen sterker, maar vragen licenties en zijn politiek gevoelig.
- [ ] Taiwan, Korea en de Filipijnen in Oost-Azië: bespeelbaar, neutraal of weggelaten?
- [ ] Camera: vrij draaibaar in 3D, of een vaste schuine blik zoals in C&C?
- [ ] Teams met vaste rollen (lucht, zee, land), of bestuurt iedereen alles?
- [ ] Een singleplayer-campagne, of eerst alleen multiplayer en tegen de AI?
- [ ] Werktitel van het spel.
