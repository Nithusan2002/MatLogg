# Spor – første 3D-studie

## Status etter tilbakemelding

Siste arbeidsfil er `spor-mascot-v8.blend`. Den har tre komplette actions på
`SPOR • animasjonsrigg V8`: `Spor • Hvile V8`, `Spor • Hilsen V8` og
`Spor • Gange V8`. Hvile er aktiv ved åpning; mellomrom over 3D-visningen
spiller av. Alle actions bruker tidslinjen 1–144 ved 24 fps.
Action Editor er synlig nederst med riggen valgt, slik at animasjon kan
byttes i action-feltet uten å endre ansiktsanimasjon separat.

- Hvile: diskret pust, to blunk og et kort blikk til siden.
- Hilsen: roligere opp-/nedbevegelse og to små vink; lokal skulderkorrigering.
- Gange: mykere tyngdeoverføring og tå-/hælbøy rundt den plantede midtsålen.

Fire ekstra deformbein (`Taa.L/R`, `Hael.L/R`) gir 10 bein totalt.
Skulderkorrigeringen ligger mellom Armature og Subdivision og er begrenset
til skulderområdet. `Blink` og `Gaze` er rigg-egenskaper; øynenes shape keys
følger disse med drivere. Dermed byttes ansiktsanimasjonen sammen med riggens
action, uten separat bytte av shape-key-action.

Forhåndsvisninger: `spor-idle-v8.gif` (6 s, 8 fps), `spor-greeting-v8.gif`
(6 s, 12 fps), `spor-walk-v8.gif` og `spor-walk-side-v8.gif` (2 s, 12 fps).
Gangen er vurdert forfra og fra siden. Verifisert: normaliserte deformvekter,
fast midtsåle under standfasen, ingen gulvgjennomtrenging i undersøkte faser,
tre lukkede animasjonssløyfer og korrekt ansiktsstyring ved action-bytte.
V8 er fortsatt en prototype, uten mobiloptimalisering eller appintegrasjon.
Tidligere versjoner er beholdt.

Gjenskap V8 fra V7 i en egen Blender-prosess (erstatter bare V8-filen):

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background \
  docs/assets/brand/3d/spor-mascot-v7.blend \
  --python scripts/polish-spor-animation.py -- --output-dir docs/assets/brand/3d
```

## Gangtest V7

Siste arbeidsfil er `spor-mascot-v7.blend`, med gangtesten aktiv ved åpning.
Skuldervektene er avgrenset mer til armens utstikkende volum for å trekke
mindre av siden på kroppen med i vinket. To actions er bevart på riggen
`SPOR • animasjonsrigg V7`: `Spor • Gange V7` og `Spor • Hilsen V7`.
Trykk mellomrom over 3D-visningen for å spille den aktive gangen.

Gangen består av tre tosekunderssykluser på tidslinjen 1–144 (24 fps).
Root beveger figuren fremover; kamera og lys følger. Standfotens bevegelse
relativt til kroppen utligner fremdriften slik at den står fast i verden.
Svingfoten løftes og settes ned med sammenhengende hastighet ved kontaktene.
`spor-walk-v7.gif` viser én syklus (to sekunder, 12 fps).

Verifisert: normaliserte vekter, fast standfot på begge sider, ingen
gulvgjennomtrenging i utvalgte faser, tyngdeoverføring mot standfoten,
gjentakende gangsyklus relativt til Root,
kamerafølge og at Hilsen fjerner gangens fotforskyvninger ved action-bytte.
Dette er en første gangtest; fotrulling, skuldertopologi og uttrykk trenger
videre kunstnerisk vurdering. V5 og V6 er beholdt; ingen appintegrasjon.

Gjenskap V7 fra V6 i en egen Blender-prosess:

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background \
  docs/assets/brand/3d/spor-mascot-v6.blend \
  --python scripts/animate-spor-walk.py -- \
  --output-dir docs/assets/brand/3d --preview-dir /tmp/spor-v7 --render-animation
```

Kommandoen erstatter V7-filen og renderer seks sekunder med PNG-bilder til
forhåndsvisningsmappen. GIF-en er satt sammen fra de første to sekundene.

## Første riggtest V6

Siste arbeidsfil er `spor-mascot-v6.blend`: V5-formen med en første deformrigg
og en seks sekunders hilsen (24 bilder/sekund, bilde 1–144). Han puster,
blunker to ganger og vinker med én arm; føttene står fast. `spor-greeting-v6.gif`
er en animert forhåndsvisning. Åpne Blender-filen og trykk mellomrom med
pekeren over 3D-visningen for å spille av.

Riggen `SPOR • animasjonsrigg V6` har Root, Kropp, Arm.L/R og Fot.L/R.
Kroppen har normaliserte vekter og Armature-modifikator før Subdivision.
Ansiktet følger kroppbeinet; øynene har egne `Blunk`-shape keys som følger
hudoverflaten. Kildeobjektene er fortsatt skjult og bevart. V5 er uendret.
Dette er en første deformasjonstest, ikke en produksjonsrigg: skuldervekter,
større positurer og topologi trenger videre vurdering. Ingen gange er laget.

Gjenskap V6 fra V5 i en egen Blender-prosess:

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background \
  docs/assets/brand/3d/spor-mascot-v5.blend \
  --python scripts/rig-spor-mascot.py -- \
  --output-dir docs/assets/brand/3d --preview-dir /tmp/spor-v6 --render-animation
```

Dette erstatter bare den genererte V6-filen. PNG-bilder skrives utenfor repoet;
GIF-forhåndsvisningen er satt sammen fra hvert andre bilde med 12 bilder/sekund.

## Formstudie V5

Siste versjon er `spor-mascot-v5.blend`, med `spor-3d-v5.png`,
`spor-silhouette-v5.png` og [fire vinkler](views-v5/spor-v5-alle-vinkler.png).
Brukeren godkjente arbeid med kortere forkant på føttene og et ansikt tettere
mot kroppen etter vinkelkontrollen av V4. Øynene og smilet er nå tynne,
separate mesh-elementer tilpasset den faktiske hudoverflaten. Kropp, uttrykk,
farge og bredde på føttene er beholdt. V5 er fortsatt en statisk formstudie
som avventer vurdering; ny deformrigg kreves før animasjon. V4 er beholdt.

## Tidligere versjoner

Siste versjon er `spor-mascot-v4.blend`, med `spor-3d-v4.png` og
`spor-silhouette-v4.png` som forhåndsvisninger. V4 myker opp sammenføyningene
ved armer og føtter med én sammenhengende, avrundet overflate. Fotfestene er
lavere og bredere. Ansikt, materiale og hovedproporsjoner er beholdt.

**V4 er en statisk formstudie.** Originaldelene og den tidlige objektriggen
er bevart i den skjulte samlingen `KILDE`, men styrer ikke den nye overflaten.
En deformrigg og egnede vekter/topologi må til før ny animasjon. Mellomrom
spiller derfor ikke en hilseanimasjon i v4. Tidligere versjoner er beholdt;
den opprinnelige 2D-maskoten er fortsatt referansen. V4 avventer vurdering.

[Vinkelkontroll av V4](views-v4/spor-v4-alle-vinkler.png) viser front, begge
sider og rygg med samme skala og lys relativt til kameraet. Modellen er ikke
endret av kontrollen. Front/rygg har sammenhengende overganger; i profil
stikker ansiktselementene ut, og føttene får et langt, skoaktig uttrykk.
Dette er designobservasjoner, ikke en godkjent beslutning om ny form.
Enkeltbildene ligger i `views-v4/`. De kan rendres på nytt uten å lagre
endringer i modellen med `scripts/render-spor-views.py` (se skripthodet).

## Tidligere studier

Siste formstudie er `spor-mascot-v3.blend`, med `spor-3d-v3.png` og
`spor-silhouette-v3.png` som visuelle kontroller. Brukeren ønsket videre arbeid
med silhuett og føtter etter v2. V3 har fyldigere nedre kropp, en svakt skjev
topp og flatere sammenhengende såler. Innsøkket er dempet og flyttet mot indre
forkant for å unngå pote-/tåuttrykk. V3 avventer vurdering; 2D-konseptet er
fortsatt valgt referanse. Tidligere Blender-filer er beholdt.
Material Preview og skjulte hjelpelinjer er valgt ved åpning av v3.

Brukeren opplevde ikke v1 som Spor fra konseptbildet. Den er beholdt som
tidlig studie. `spor-mascot-v2.blend` og `spor-3d-v2.png` er et nytt forslag
med bredere kropp, større og flatere føtter, kortere hengende armer, mindre
ansikt og mattere overflate. V2 avventer brukerens vurdering. Den opprinnelige
2D-maskoten er fortsatt valgt referanse. V2 har bevegelseskontrollene fra v1,
men denne runden vurderer stillbildet; ny animasjonsrender er ikke laget.

## Første studie (v1)

`spor-mascot-v1.blend` er en redigerbar form- og bevegelsesprototype laget
med Blender 5.3. Den følger [valgt maskotretning](../spor-maskot-prototype-v1.png).
`spor-3d-v1.png` viser modellen; `spor-greeting-v1.gif` viser bevegelsen.

Åpne `.blend` i Blender og trykk mellomrom med pekeren over 3D-visningen
for å spille av. Tidslinjen er seks sekunder: bilde 1–48 viser to korte steg,
58–126 viser en hilsen. Kamera, studiolys og materialer følger med.
Kontrollene er navngitte Empty-objekter i Outliner. Kropp, føtter, armer og
øyne har egne keyframes; dette er en enkel objektrigg, uten skinnet skjelett.

Dette er ikke en ferdig produksjonsmodell. Gange/fotkontakt, fotavtrykk,
overflate og proporsjoner må vurderes videre. Ingen appintegrasjon eller
mobiloptimalisering er utført. Konseptarket er fortsatt designreferansen.

Lag siste formstudie (v5) fra repo-roten i en **egen Blender-prosess**
(skriptet tømmer scenen og erstatter den genererte v5-filen):

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background \
  --python scripts/create-spor-mascot.py -- \
  --output-dir docs/assets/brand/3d --preview-dir /tmp/spor-preview-v5
```

PNG-forhåndsvisning og silhuett skrives til `--preview-dir`. `--animate`
gir bare en forklaring i v5; den nye overflaten er ikke rigget.
V1-GIF-en er satt sammen fra hvert andre animasjonsbilde
med 12 bilder/sekund.
