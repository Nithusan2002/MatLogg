# Spor Mat – design- og brukerflyt


## Samlet Hjem og dagslogg – 14. november 2026

Denne delen erstatter eldre beskrivelser av en separat dagslogg og «Se dagslogg».
Hjem er hele dagsloggen: dato, dagsstatus og vann vises én gang, deretter alle
fire måltider. Hjem har ingen separat hurtigvalgseksjon; favoritter og nylig
brukt nås gjennom eksisterende Søk-/Loggfør-flyter. Kontekstuelle forslag om
gårsdagens måltid beholdes i måltidskortene. Alle registreringer vises som standard.
Måltidsoverskriften med pil folder listen sammen/ut på samme skjerm. Sammenfoldet
vises navn og antall registreringer. Samme næringsoppsummering med kcal og
fargede felt for protein, karbohydrater og fett vises både sammenfoldet og
utvidet når energi er synlig; bare matvarelisten skjules. «Legg til»
er separat og alltid tilgjengelig utenfor flervalg. Tomme måltider er kompakte,
uten foldehandling; eksisterende gjenbruksforslag beholdes.
Sammenfolding er midlertidig skjermstate og nullstilles ved dato-/profilbytte.
Registreringsendringer åpner listene igjen, slik at endret innhold er synlig.
Trykk på en vare redigerer; sveip gir redigering, flytting og sletting med angre.
«Velg» starter flervalg med alle måltider utvidet. Valgte varer kan slettes med
angre eller lagres som måltid. ••• gir lagring av hele måltider og kopiering
fra i går når tilgjengelig. «I dag» vises sentrert rett under datovelgeren bare
når en tidligere eller framtidig dato er valgt. Knappen har minst 44 pt
trykkflate og VoiceOver-navnet «Gå til i dag». Ett trykk bruker eksisterende
datoflyt og skjuler knappen igjen. Ingen ny lagring eller datainnsamling.
Et gjenbrukt måltid bekreftes med eksisterende toast nederst over bunnmenyen,
med «Angre» og «Lukk bekreftelse». Den skjules etter 4 sekunder (8 med
VoiceOver), og timeren pauses under angre. Lukking skjuler bare bekreftelsen;
registrerte matvarer beholdes. Ingen vedvarende bekreftelseskort i dagsoversikten.
Kopiering av hele dagen fra i går gir samme toast med «Dagen fra i går er kopiert»
og «Angre». Kopiene lagres samlet atomisk; angre sletter bare de nye ID-ene i
samme batch. Eksisterende logger beholdes. Feil ved angre beholder kvitteringen
for nytt forsøk, mens lukking/tidsavbrudd bare fjerner bekreftelsen.
Kontroller har minst 44 pt trykkflate, støtter stor tekst og annonserer utvidet/
sammenfoldet status til VoiceOver. Animasjon respekterer Reduser bevegelse.

Spor Mat het tidligere MatLogg. Tekniske navn og filstier beholdes ved navnebyttet.

Dette er den normative, overordnede UX-retningen for MatLogg. Dokumentet
beskriver brukerbehov, informasjonsarkitektur, handlingshierarki og tilstander.
Detaljerte brukerhistorier, tekstskisser og mikrointeraksjoner under `docs/specs/`
er underlag og må oppdateres dersom de strider mot dette dokumentet.

Faktisk implementasjon beskrives i [current-state.md](current-state.md). Visuelle
regler og tokens beskrives i [design-system.md](design-system.md).

## Opplevelsesmål

MatLogg skal oppleves rask, rolig, varm og troverdig. Brukeren skal kunne
loggføre en kjent matvare med få valg, samtidig som mengde, måltid, enhet og
kilde er forståelige før lagring.

Designet skal støtte registrering, ikke evaluere brukeren. Kalorier, vekt og mål
er valgfrie informasjonslag og skal aldri brukes til skam, alarmisme eller
pressende budskap.

## Designprinsipper

1. **Én tydelig primærhandling.** På tvers av appen er «Loggfør» den viktigste
   gjentatte handlingen.
2. **Oversikt før detaljer.** Hjem viser dagens status og måltider; redigering og
   full næringsinformasjon åpnes ved behov.
3. **Forutsigbart neste steg.** Vis valgt måltid før valg av matvare og behold
   brukerens input ved feil.
4. **Local-first skal merkes som trygghet.** Bruk «lagret på enheten» og «venter
   på synk», aldri formuleringer som antyder at gyldige lokale data er tapt.
5. **Kilde før sikkerhetspåstand.** Vis hva verdien bygger på. Ikke kall
   brukeropprettede eller eksterne data verifiserte uten faktisk grunnlag.
6. **Rolig fremgang.** Nøytrale formuleringer erstatter «bra», «dårlig»,
   «overskredet» og andre moralske vurderinger av matinntak eller vekt.
7. **Tilgjengelig i alle tilstander.** Normal, loading, tom, offline, feil,
   deaktivert, suksess og ekstreme data inngår i designet.

## Informasjonsarkitektur

### Hjem

Hjem svarer på «Hva har jeg registrert i dag?» og gir rask vei til ny logging.
Datovelgeren er første element, uten appnavn eller profilknapp over. Profil
åpnes fra bunnmenyen.
Datoen kan flyttes én dag om gangen med piler eller velges fra en kalender.
Kalenderen åpnes som en popover ved datoknappen, med norsk språk og appens
handlingsfarge. Datovalg oppdaterer dagsoversikten umiddelbart mens kalenderen
forblir åpen, også ved måneds- og årsnavigasjon. Trykk utenfor lukker kalenderen
og beholder valgt dato. Ved tilgjengelighetsstørrelser for tekst eller lav
skjermhøyde er kalenderinnholdet scrollbart i samme popover.
Fortidige og fremtidige datoer kan velges. Valgt dato gjelder både
dagsoversikten, måltidslisten og nye registreringer, og vises derfor også i
loggføringsflyten. En fremtidig registrering er en vanlig datert logg; den
utløser ikke automatisk logging, varsling eller en egen måltidsplan.

Prioritet:

1. dato og kontekst, inkludert status for lokalt lagrede endringer
2. en tidsstyrt hilsen for i dag («Dagsoversikt» for andre datoer) og samlet dagsstatus med valgfritt næringsfelt
3. vann som nederste rad i dagsstatusen, med antall glass og minus/pluss
4. alle fire måltider med sammenfolding og kontekstuell «Legg til»: Frokost, Lunsj, Middag og Kveldsmat

Måltidene vises i kompakte, lyse kort med myke hjørner og diskret skygge. Næringsfeltet bruker dagens varme tema,
kaloritall og tre makrokolonner uten progresjonsstolper. Makromål vises som
sekundær tekst; ved tilgjengelighetsstørrelser stables kolonnene vertikalt.
Næringsfeltet viser registrerte verdier også uten mål; måltekst vises bare når mål finnes.
Visningsvalget «Vis energi og mål» gjelder både Hjem og dagsloggen.

`Kveldsmat` er presentasjonsnavnet for den kanoniske lagringsverdien `snacks`.
Måltidsoverskriften folder matvarelisten sammen og ut på Hjem. Alle varer vises
som standard, og synlige varerader åpner redigering direkte. Næringsoppsummeringen
beholdes sammenfoldet når energi er synlig. Sveip viser «Rediger», «Flytt» og
«Slett» med angre etter sletting. «Velg» starter flervalg på samme skjerm.
Favoritter og nylig loggede varer nås gjennom Søk og Loggfør, med mengdevalg før logging.
Generiske søk- og skanneknapper vises ikke som en egen rad på Hjem. Den
vedvarende «Loggfør»-handlingen åpner disse valgene, mens legg-til fra et
måltidskort beholder måltidet som kontekst. En egen hurtigvalgseksjon vises ikke
på Hjem. Kontekstuelle forslag om gjenbruk beholdes ved det aktuelle måltidet.

Når målstatus er skjult eller mangler, skal matlogging fortsatt være like synlig
og brukbar. En tom dag beskrives med «Ingen logget ennå», ikke som manglende
måloppnåelse. Under måltidsoverskriften vises da «Loggfør første måltid», som
åpner eksisterende loggingark for valgt dato. Handlingen vises bare etter
vellykket lasting av en dag uten matlogger, også når målstatus er skjult.
Den skjules under lasting og ved feil. Dager med matlogger bruker den faste
«Loggfør»-handlingen i bunnmenyen og «Legg til» på måltidene.

### Vektregistrering

«Sjekk inn» er tatt ut av Hjem inntil videre (2026-10-03). Vekt registreres
valgfritt under Utvikling → Registrer vekt. Eksisterende vekthistorikk beholdes;
endringen påvirker ikke mål eller lagring. Ingen daglig innsjekk tilbys.

### Dagslogg

Dagsloggen inngår i Hjem, uten egen navigasjonsinngang. Valgt dato gjelder
både dagsstatus, vann og de fire måltidene. «Legg til» beholder dato og måltid.
••• ved måltidsoverskriften gir «Lagre som måltid» og «Kopier hele dagen fra i går»
når tilgjengelig. «I dag» ligger under datovelgeren når en annen dato er valgt.
«Velg» gir flervalg og valg av alle varer samlet eller per måltid; utvalget kan
slettes med angre eller lagres som måltid. Søk og skanning nås fra Loggfør/Søk.
Listeinnhold og angremeldinger skal ha klaring over den vedvarende bunnmenyen.

### Vann på Hjem og i dagsloggen

Vann vises som nederste rad i samme varme flate som energi og makroer,
skilt med en diskret linje. Når «Vis energi og mål» er av, viser
flaten bare vannraden. Valgt dato gjelder hele dagsstatusen; den synlige
etiketten er «Vann», mens VoiceOver inkluderer datoen.

Raden viser antall glass og nøytrale minus-/plussknapper med minst 44 × 44 pt
trykkflate. Blått er begrenset til den dekorative dråpen. Store tekststørrelser
eller liten bredde flytter kontrollene til neste rad. Ingen glassrutenett,
antatt ml-mengde, mål, påminnelser eller målfeiring vises på Hjem.

Pluss lagrer ett glass direkte for valgt dato, også uten nett og konto.
Minus fjerner siste glass uten dialog og er deaktivert ved null. Trykk på
antallet tilbyr fortsatt «Fjern ett glass». Kontroller deaktiveres under
lasting og lagring. Telleren oppdateres først ved vellykket lagring, uten
kvittering eller angreknapp. Feil vises lokalt i raden; lesefeil tilbyr retry.
Næring og vann har uavhengige lastetilstander. Ny dag viser sin egen logg
uten å slette historikken. Telleren animeres kort; redusert bevegelse gir
umiddelbar oppdatering. VoiceOver hopper over dekorasjon og skillelinje.
Vann følger aktiv profileier og inngår i eksport, kontooverføring og sletting.

### Søk

Søk-fanen har et direkte søkefelt og én separat, tekstmerket inngang til
strekkodeskanning. Tastaturet åpnes først når feltet aktiveres. Bunnmenyen skjules
mens søkefeltet redigeres, slik at den ikke dekker treff over tastaturet, og vises
igjen når redigeringen avsluttes. Søk fra Loggfør
bruker samme skjerminnhold i en egen presentasjon med fokusert søkefelt.

Søkefelt og søkeknapp står på samme rad ved vanlig tekststørrelse.
«Skann strekkode» og «Registrer manuelt» ligger som kompakte, sekundære
handlinger på raden under, med minst 44 pt trykkflate. Ved stor tekst stables
kontrollene i den scrollbare søkeflaten. Status vises bare når den har innhold,
slik at favoritter og treff kommer høyere opp. Første logging beholder sine
samlede handlingsvalg. Søkelogikk og datakilder er uendret.

Søk-fanen har en fast inngang «Lagrede måltider» uten ekstra undertekst
før favoritter og nylig brukt. Inngangen vises også når listen er tom,
men skjules mens søkefeltet inneholder et søk. Den åpner den eksisterende
oversikten med forhåndsvisning, logging, redigering og sletting. Loggfør-arket
beholder sin hurtigtilgang. Endring av malen påvirker ikke tidligere logging.

Før søk vises favoritter og inntil seks nylig **loggede** varer. Tomme
seksjoner skjules. Uten favoritter eller historikk vises «Søk etter en matvare
for å komme i gang.», også ved første logging. Råvarer vises først som treff
når brukeren skriver i søkefeltet. Alle produktrader åpner mengdevalg og loggføring. Favoritter og
nylig brukt følger aktiv profileier og oppdateres ved retur fra produktdetaljer
og når skjermen vises igjen.

Navnesøk kombinerer den lokale Matvaretabellen-katalogen og tilgjengelige lagrede
produkter med Open Food Facts for pakkevarer og merkevarer. Lokale treff vises
mens brukeren skriver. Eksternt navnesøk starter først ved «Søk» eller innsending
fra tastaturet. Lokale treff beholdes mens flere produkter hentes og ved nettfeil.
Serverfeil (HTTP 5xx) forklares som midlertidig utilgjengelig produktdatabase,
med råd om å prøve igjen om litt. Eksisterende retry og globalt søk beholdes.
Private produkter fra andre profiler er ikke søkbare.

Navnesøk rangerer etter tekstpresisjon før personlige preferanser: eksakt navn,
hele navneord (også i annen rekkefølge), hele ord i navn og/eller merke,
ordprefikser og til slutt øvrige deltreff. Ved søk med flere ord teller
navn og merke sammen, både for hele ord og ordprefikser. Ved søk med bare ett
ord foretrekkes navnetreff foran treff kun i merkefeltet, slik at «Jarlsberg»
prioriterer ost foran pizza som har Jarlsberg i merkelisten.
Treff tidlig i navnet foretrekkes; merkeord
som bare finnes i merkefeltet får ingen navneposisjon. Ved generiske søk
foretrekkes færre overskytende navneord innen samme treffnivå. Ved flerordssøk
som også matcher merket, gir kortere navn ingen ekstra fordel: korte smaksnavn
skal ikke vinne bare fordi en beskrivende produkttittel har flere ord. Ved lik tekstpresisjon
prioriteres favoritter, deretter siste loggføring og stabil navn-/merke-/ID-sortering.
Eksempel: «melk» prioriterer en egen melk-vare foran melk som ingrediens i en
bolle og foran «melkesjokolade». Alle søkeord må fortsatt finnes i navn eller
merke; søket gjetter ikke skrivefeil, synonymer eller tilberedningsform.

Ved aktivt søk vises «Tidligere logget» først, med maksimalt tre ulike produkter
på samme beste tekstpresisjonsnivå som det beste tilgjengelige treffet.
Et svakere historikktreff kan derfor ikke skyve ned et mer presist nytt treff.
Innen historikkseksjonen prioriteres favoritter, så siste loggføring
(`loggedTime`), med produkt-ID som stabil sortering ved likt tidspunkt.
Grunnlaget er hele den tilgjengelige lokale historikken for aktiv profileier;
framtidige registreringer utelates. «Andre treff» inneholder resten i vanlig
relevansrekkefølge, også svakere historikktreff. Produkter dedupliseres på ID
og strekkode på tvers av seksjonene. Uten kvalifiserte historikktreff skjules
seksjonen. Kilde, tilberedningsform, næringsverdier og enhet endres ikke.
Ingen ekstra nettverkskall eller persondata kreves. Globale tilleggstreff bruker
samme rangering, fortsatt i egen seksjon etter eksisterende treff.

### Gjenkjennelige søketreff – 18. november 2026

Hver rad viser varenavn først, deretter merke og eventuell «Pakning: [kildetekst]».
Under vises «Pakkevare», «Generell matvare» eller «Egen matvare» sammen med
næringskilden. Energi per 100 g/ml vises på egen linje; tilberedt næringsgrunnlag
merkes «tilberedt». «Generell matvare» brukes i stedet for «råvare», fordi
Matvaretabellen også omfatter tilberedte og bearbeidede matvarer.

Pakningstekst er valgfri identifikasjon, ikke foreslått loggmengde. Bare eksplisitt
kildetekst eller en tidligere lagret, dokumentert hel pakke med kjent enhet
brukes. Porsjonsstørrelse, varenavn og næringsgrunnlag brukes ikke til å gjette
pakningsstørrelse. Manglende pakningsinfo skjules; varer med like navn beholdes
som egne treff når ID/strekkode er forskjellig. Et ferskt søkesvar kan fylle
manglende pakningstekst i et eldre treff med offentlig OFF-kilde, uten å endre
lagrede næringsverdier, egne matvarer eller eksisterende pakningstekst. Dette
skriver ikke til databasen; eldre offline-cache kan derfor mangle teksten
fram til vanlig katalogoppdatering. Ingen ekstra oppslag startes for visning.

Teksten får bryte over flere linjer. Raden beholder én samlet tilgjengelig
knapp med navn, identitet, type, kilde og næringsgrunnlag. Stor tekst bruker
den eksisterende vertikale varianten; listen kan rulles over bunnmenyen.

Eksternt navnesøk bruker først det norske Open Food Facts-endepunktet. Etter
søk tilbys «Finner du ikke varen? Søk i hele verden», også uten treff. Globale
treff vises i en egen seksjon etter eksisterende treff, uten duplikater på
produkt-ID eller strekkode. Global lasting og feil beholder eksisterende treff
og tilbyr retry. Endret søketekst nullstiller den globale utvidelsen. Cache
skiller mellom norsk og globalt søk; samme næringsvalidering gjelder begge.

«Nylig brukt» i Søk viser kompakte produktrader som åpner produktkortet.
Hurtiglogging ligger under «Nylig logget» i Loggfør-menyen, med siste
registrerte mengde/enhet ved varen og valgt måltid og dato over listen.
Kompakte kort viser navn og «Sist logget: [mengde]» til venstre og «Loggfør»
til høyre. Navn og mengde åpner mengdevalg. Ved ekstra stor tekst stables
handlingen under innholdet. Loggeknappens VoiceOver-tekst inkluderer vare,
mengde, måltid og dato.
Favoritter og øvrige nylig brukte varer finnes i Søk; «Andre hurtigvalg» vises ikke i Loggfør-arket.
Ved tilgjengelighetstekst ruller søkekontrollene sammen med listen, slik at
kontrollene ikke skyver Nylig brukt utenfor tilgjengelig skjermplass.
Framtidige registreringer brukes ikke som gjenloggingsgrunnlag. Ved like
loggtidspunkter avgjør opprettelsestid og logg-ID rekkefølgen.

Gjenlogging bevarer eksakt g/ml og et kompatibelt porsjonssnapshot. Endret
enhet eller porsjonsgrunnlag krever kontroll i produktkortet. Næringsverdier
beregnes fra gjeldende lokale produktdata; historiske registreringer endres
ikke. Ny registrering og hendelse lagres atomisk uten nettverksoppslag.
Knappene sperres under lagring. Feil beholder varen og lar brukeren prøve
igjen. Bekreftelse vises først etter lokal lagring; Angre bruker den nye
registreringens ID og profil og sletter aldri en annen identisk registrering.
Etter direkte hurtiglogging forblir Loggfør-arket åpent med samme listeposisjon,
måltid og dato. Valgt knapp viser «Lagt til ✓» i to sekunder; samme vare kan
logges igjen etter fullført lagring. Den eksisterende bekreftelsen med «Angre»
vises inne i arket og gjelder siste registrering. Brukeren lukker arket selv.
Profil-, dato- eller måltidsbytte under lagring undertrykker en utdatert
bekreftelse; en påbegynt lagring beholder destinasjonen fra trykkøyeblikket.

Resultater viser navn, eventuelt merke og bilde, samt kilde-/enhetskontekst.
Innledende lasting, lesefeil, ingen tidligere produkter, ingen lokale treff og
ingen eksterne treff har ulike tilstander. Feil tilbyr retry uten å tømme søket.
Skanning og fungerende manuell produktregistrering er tilgjengelige alternativer.
Manuell registrering lagrer et brukeroppgitt produkt før mengdevalg og logging.
Et valgfritt produktbilde kan tas med kamera eller velges fra bildebiblioteket
etter produktnavnet. «Legg til bilde (valgfritt)» åpner valg mellom kamera og
bildebibliotek. Et valgt bilde viser forhåndsvisning, bytte og fjerning før lagring. Bildet
lagres kun lokalt; registrering fungerer uten bilde og ved avvist kameratilgang.
Skjemaet grupperer feltene i «Om produktet» og «Næringsinnhold». Alle dagens
næringsfelt er obligatoriske. «Næringsinnhold per» tilbyr 100 g, 100 ml eller
porsjon/stykk. Porsjon krever navn og størrelse i g/ml; verdier oppgis for én
porsjon og normaliseres til per 100 g/ml ved lagring. Originalverdier og
inntastingsgrunnlag bevares lokalt. Bytte av grunnlag etter inntasting krever
bekreftelse og tømmer næringsfeltene. Kcal eller g er synlig i feltetiketten
også etter inntasting. «Lagre og velg mengde» lagrer
produktet lokalt før mengdevalget åpnes.

### Loggfør

Den sentrale faneknappen heter «Loggfør» og åpner et bunnark uten å endre valgt
hovedfane. Samme ark brukes fra Hjem, bunnmenyen og dagsloggen.
«Registrer manuelt» er alltid synlig og bruker det samme fungerende
produktskjemaet som Søk-fanen, etterfulgt av mengdevalg. Skjemaet åpnes direkte
uten en søkeskjerm som mellomsteg. Avbryt går tilbake til Loggfør-arket;
lagring åpner mengdevalg med valgt dato og måltid bevart. Arket viser alltid «Logg til: [måltid]» og tilbyr:

1. søk etter matvare
2. skann strekkode
3. manuell registrering
4. en todelt velger: «Loggfør igjen» og «Lagrede måltider»

Velgeren ligger under dato og måltidsvalg og viser bare den valgte listen.
«Loggfør igjen» er standard; ved vellykket førstegangslasting velges lagrede
måltider automatisk hvis historikken er tom og maler finnes. Manuelt valg
beholdes mens arket er åpent og overstyres ikke av oppdateringer. Begge valg
har egne laste-, feil- og tomtilstander. Ved stor tekst stables valgene.

Inngangen til «Lagrede måltider» er alltid synlig, også uten maler.
Tomtilstanden forklarer oppretting fra dagsloggens Gjenbruk-meny. Inntil tre
maler vises når «Lagrede måltider» er valgt; «Se alle» åpner hele listen. Trykk åpner detaljen med «Rediger»; sveip til venstre tilbyr «Rediger» og «Slett», med bekreftelse før sletting. De to innholdstypene har
egne seksjonsoverskrifter, og en måltidsrad viser antall varer i tillegg til
måltidsikon og innholdsoppsummering. En lagret mal åpnes i en forhåndsvisning
med matvarer, mengder, valgt dato og måltidskategori før den loggføres.
Oppretting skjer fra Gjenbruk-menyen i dagsloggen eller menyen til et registrert måltid. Se [lagrede
måltider](saved-meals.md).

Tidspunkt kan foreslå et måltid. Inngang fra et måltidskort overstyrer forslaget.
Brukeren kan alltid endre måltid før lagring.

### Utvikling

Utvikling starter med skjermtittelen og Tilpass. Tilpass vises ved siden av
tittelen når det er plass. Deretter følger Dag/Uke/Måned,
datonavigasjon og kortene for valgt periode. I Dag og Måned kommer Mat og
næring først, så Skritt og Vekt og til slutt Treningsøkter. Skritt og Vekt
deler en rad når begge vises ved vanlig tekststørrelse. Ved store
tilgjengelighetsstørrelser stables de.

I Uke samles de synlige radene Mat og næring, Skritt og Treningsøkter i ett
kort med sju delte dagkolonner i den rekkefølgen. Vekt står i eget kort
under. Trykk på mat åpner dagstallarket. Skritt og
Treningsøkter åpner sine detaljvisninger. Hver rad viser egne tom-, laste-
og feiltilstander. Mat viser ukesum, snitt og dekning. Skritt viser ukesum
og snitt per dag med data. Treningsøkter viser antall i uken og markerer
dagene med økt. Flere økter på én dag får et antall.
Skritt, Vekt og Treningsøkter har én pil ved tittelen og åpner detaljer.
Registrering og sletting av manuell vekt ligger i vektflyten. Tilkoblingsvalg
for Apple Helse ligger i Innstillinger.

«Tilpass» åpner et ark med fire brytere i fast rekkefølge. Valgene gjelder
alle perioder. «Lagre» bekrefter utkastet, og «Avbryt» forkaster det.
«Gjenopprett standard» viser Mat og næring, samt Vekt når historikk finnes.
Eksisterende valg om synlighet beholdes. Når alle områder er skjult, vises
«Velg hva du vil se her» med inngang til tilpasning. Visningspreferansen er
lokal per profil og separat fra SQLite-/synkskjemaet.

Matperiodene er kalenderdag, mandag–søndag og kalendermåned. Pilene flytter én
valgt periode og beholder ukedagen eller månedsdagen der kalenderen tillater
det. Ved blaing over en kort måned brukes siste gyldige dag. Bytte av
visning beholder ankret dato. Ved andre perioder hopper I dag, Denne uken
eller Denne måneden tilbake til den gjeldende perioden.

Matkortet i Dag viser totalt logget energi og en vannrett fordeling av
energien fra registrerte makroer, med gram og prosent. Fordelingen
beregnes med 4 kcal per gram protein og karbohydrat og 9 kcal per gram fett.
Ved en registrering med energi og uten identifiserbart makrobidrag vises
en nøytral stripe. Uke merker kcal-tallet «Totalt i uken» og viser snitt
per logget dag separat. Måned viser snitt per logget dag som hovedtall.
Uke og Måned oppgir antall loggede dager og periodens lengde.

Søylene i Uke og Måned viser registrerte dagsverdier på en nullbasert
skala. Dager uten data står tomme, mens en registrert null markeres på
grunnlinjen i Uke. Dagstallarket viser én rad per logget dag med fulle
næringsnavn.

Vektkortet viser siste gyldige registrering før periodens slutt og nøytrale
vektpunkter fra samme kilde i valgt periode. Kortet oppgir måledato.
Detaljene viser samme periode, med kilden fra oversikten øverst. Begge
kildene merker eventuelle eldre målinger med at de er fra før perioden. Registrering og full manuell historikk er
tilgjengelig fra MatLogg-delen. Demomodus er merket ved tittelen i Utvikling.
Skritt bruker samme periode og datonavigasjon som mat og vekt, med
tilgjengelige skritt fra Apple Helse. Treningsøkter bruker full bredde uansett
rekkefølge. I Dag og Måned viser det egne kortet antall økter og de to
nyeste med type, dato og høyrestilt varighet. En pil ved tittelen viser at hele kortet åpner detaljene.
Detaljene viser hele listen med klokkeslett og Apple Helse som kilde.
Begge visningene bruker timer og minutter for økter på minst én time.

Oppsettet lagres per profil på enheten og følger overføring, eksport og sletting.
NavigationStack tilbakestilles ved profilbytte. Loading, tomtilstand og feil
bevarer skillet mellom manglende og registrerte data. Kortet kan vise siste
matdata ved oppdateringsfeil; ny periode tømmer gamle periodetall før lesing.

**Profil → Innstillinger → Apple Helse** samler bryterne for Skritt, Vekt
og Treningsøkter.
Å slå på en datatype ber om lesetilgang til den datatypen. Bryterne viser
hvilke datatyper MatLogg er satt opp til å hente for profilen. Systemets
lesetilgang styres i Helse. Å slå av en bryter stopper lesing for profilen
og tømmer de viste målingene. Brukeren kan sette opp Helse med kortet skjult.
Målinger hentes når kortet vises i Utvikling. Før tilkobling kan brukeren
åpne samme innstillingsside i et ark fra kortdetaljene. **Tilpass** styrer
kortenes synlighet og forklarer hvor datatilgangen styres.

Skrittkortet åpner en detaljvisning med valgt periode, kilde og hentetid.

Skritt viser periodens tilgjengelige sum. I Uke vises dagsfordelingen
som søyler. I Dag og Måned vises en liten graf fra to registrerte punkter. Detaljene viser søyler per time for Dag og per dag for
Uke og Måned. Timer og dager uten skrittdata gir hull i grafene.
Kortet oppdateres ved periodebytte,
når kortet åpnes, når appen kommer til forgrunnen, ved
lokalt døgn-/tidssoneskifte og når brukeren drar ned for å oppdatere.
Ingen bakgrunnslevering eller kontinuerlig overvåking. Skjuling, bakgrunn og
profilbytte fjerner visningens midlertidige tall og avviser sene svar.

HealthKit avslører ikke om lesetilgang er avslått. Et tomt resultat vises som
«Ingen skrittdata tilgjengelig», med forklaring om manglende registreringer
eller tilgang og veiledning om å kontrollere tillatelsene i Helse. Et faktisk
nulltall vises bare når kilden gir en sum på null. Lesefeil gir retry uten gamle
skrittall. Demomodus viser fiktive skritt-, vekt- og treningsdata for valgt
periode når kortene er synlige, med Demodata-merking ved tittelen. Eksempeldata
holdes bare i minnet; demomodus leser ikke ekte helsedata. Ingen skrittmål, kalorijustering eller nye helseberegninger.

Utvikling er valgfri og skal være nøytral. Den kan vise vektregistrering,
historikk og graf, men skal ikke bruke gratulasjoner, advarsler eller farge alene
til å vurdere vektendring. Sletting krever en tydelig bekreftelse.
Etter tilkobling viser Helse-kortet siste måling og tidligere målinger i valgt
periode. En eldre måling kan vises med dato når det ikke finnes en i perioden.
Helse-målingene ligger i minnet og følger reglene for skjuling, bakgrunn og
profilbytte. MatLogg-kortet i detaljene viser manuelle registreringer separat.
«Registrer vekt» åpner et avgrenset skjema i kortet. «Se alle registreringer» åpner
hele den lokale vekthistorikken med nyeste dato først, dato og kg-verdi samt
egen sletteknapp per registrering. Bekreftelsen identifiserer dato og vekt.

### Personvern og valg

Kort forklaring om databruk, dokumentlenker og delingsstatus vises som tre
separate kort med eksisterende komponenter. Dokumentlenker uten tilgjengelig
handling er deaktivert. Bruksstatistikk og krasjrapporter har én informativ
statusrad; utilgjengelige samtykkebrytere vises ikke. Kamerateksten dekker
både strekkodeskanning og frivillige produktbilder.

### Profil

Profil → Innstillinger har en «Utseende»-rad med ikon og valgt modus. Raden
åpner en lokal popup-meny med «Følg telefonen» (standard), «Lys modus»
og «Mørk modus». Valget gjelder hele appen umiddelbart og lagres på enheten
mellom oppstarter, uten nettverk eller synk.

Profil samler:

- personlige detaljer
- mål og visning av målstatus
- kildevisning
- personvernvalg og valgfrie samtykker
- eksport, innlogging og kontosletting
- lokal/synkronisert datastatus

«Hjelp og støtte» er siste rad i profilens menykort, under Innstillinger.
FAQ-spørsmål vises som lukkede, individuelt utvidbare rader. Trykk på et
spørsmål folder svaret ut eller inn; flere svar kan være åpne samtidig.
Siden viser lokale svar om logging, manglende matvarer, offlinebruk, lokal
lagring og eksport. Kontakt åpner brukerens e-postapp med mottaker og emne,
uten automatisk vedlegg eller personopplysninger. Kontakt vises i én rad med
«Send e-post» og adressen som undertekst. Langt trykk åpner deling av adressen,
med kopiering fra delingsarket; avvist e-poståpning viser en forklaring. «Om MatLogg» viser versjon
og buildnummer. Hjelpen krever verken konto eller nett; sending av e-post krever nett.

Profilkortet er den faste inngangen til Personlige detaljer; denne lenken
finnes ikke i Innstillinger. Innstillinger samler personvern, visning og
tilbakemelding, data og lagring samt konto. Personopplysninger og forklaringen
om målforslag ligger i Personlige detaljer, mens kalori- og makromål redigeres
i Daglige mål.
Profil viser «Daglige mål» som første rad i menyen, over Favoritter og
Innstillinger. Raden viser lagret kalorimål i kcal per dag, eller «Valgfritt ·
Sett opp mål» når mål mangler. Hele raden åpner Daglige mål; den detaljerte
kalori- og makrooversikten vises på målskjermen.
Personlige detaljer redigeres som et utkast med Avbryt/Lagre. Navn vises i
gruppen «Profil». Fødselsdato, kjønn, høyde, vekt og aktivitetsnivå
samles i kortet «Grunnlag for målforslag», med en kort formålsforklaring før
feltene og «Om opplysningene og målforslag» som utvidbar forklaring etter kortet.
Feltene bruker kompakte rader med verdi til høyre; ved tilgjengelighetsstørrelser
står verdien under feltnavnet. Fødselsdato har en fast rad med «Ikke oppgitt»
som tomtilstand. Dato velges som utkast i datovelgeren og bekreftes
med «Bruk dato». Arket bruker appens bakgrunn, kort og handlingsfarge, med norsk
datovelger og uten handling for å fjerne fødselsdato. Vektens skille fra vekthistorikken forklares under kortet.
Vekt og høyde åpner et ark med skyvbar, horisontal linjal og fast midtmarkør.
Skalaen bruker 0,1 kg (20–300 kg) og 1 cm (80–250 cm). Områdene gjelder bare
linjalen; direkte inntasting bevarer alle gyldige positive verdier og eksisterende
presisjon. Tomme felt starter velgeren på 70 kg eller 170 cm, uten å fylle inn
profilen automatisk. «Bruk verdi» oppdaterer profilutkastet, «Fjern opplysningen»
tømmer feltet, og Avbryt eller lukking forkaster arket. Profilens «Lagre» er
fortsatt eneste lagringshandling. VoiceOver kan justere skalaen med sveip
opp/ned; direkte inntasting er tilgjengelig ved alle tekststørrelser.
Alle opplysninger i Personlige detaljer, inkludert fødselsdato, er
valgfrie, og brukeren kan også sette mål selv.
Et valgfritt visningsnavn lagres per profil på enheten, uten synk, og vises i profilkortet
foran eventuelt navn fra kontoen. Eksisterende profiler uten fødselsdato
kan lagre nye detaljer uten å velge dato. En oppgitt dato i fremtiden og ugyldige tall avvises ved feltet, og lagringsfeil beholder
utkastet på skjermen. «Vekt brukt i målforslag» er beregningsgrunnlag, ikke en vektregistrering.
Utvikling bruker «Registrer vekt» for vekthistorikken.
Endrede opplysninger endrer ikke eksisterende mål automatisk. Målveiviseren
kan åpne Personlige detaljer når beregningsgrunnlaget mangler.

Innstillinger viser lokal lagringsstatus uten gjentatt forklaring når synk ikke
er tilgjengelig. Statusraden samler enhetsikon, lagringssted og offlineadferd.
«Eksporter data» har delingsikon og viser fremdrift under klargjøring.
Datasett og JSON-format samles under «Hva følger med?». Under kortet forklares
manglende skybackup i lokal modus og at eksporten ikke kan importeres tilbake.
Ved tilgjengelig synk beholdes status, feil og retry-handlinger, med synkforklaring
under kortet. I lokal modus har Konto ingen ekstra
lagringsstatusrad; en kort synlig tekst forklarer at konto er valgfritt og at
innlogging foreløpig ikke gir sikkerhetskopi eller synk mellom enheter.

Konto samler innloggingsmetode og e-postadresse i én rad, med e-post som
sekundær tekst. Apple-adresser med privat videresending merkes «Privat
e-postadresse fra Apple» og har et infoikon som åpner en forklaring.
«Logg ut» vises som en nøytral rad. Lagringsbegrensningen står under
kontokortet. «Fjern lokale data» og «Slett konto» ligger i en egen seksjon
«Sletting» for innloggede brukere, med eksisterende bekreftelser og konsekvenser.

Eksport under Innstillinger inneholder matlogg, vann, lagrede måltider,
gjeldende daglige mål, vekthistorikk, personlige detaljer og favoritter for
aktiv profileier. Den viser fremdrift og feil og beskrives som JSON-eksport
av disse datasettene, ikke som en gjenopprettbar sikkerhetskopi eller komplett
kontoeksport. Kontohandlinger og slettemekanismene endres ikke i denne flyten.

Destruktive handlinger skal forklare hva som slettes lokalt, hva som skjer på
serveren og eventuell retensjonsperiode før brukeren bekrefter.

## Kjerneflyter

### Gjenbruk av gårsdagens måltid

Et tomt måltidskort kan vise gårsdagens matvarer og mengder med «Loggfør»,
«Juster» og «Ikke nå». Lagret kcal vises sekundært for hver vare, også for
VoiceOver. Brukeren velger selv; appen skriver aldri automatisk. En kvittering
med «Angre» vises etter
atomisk lokal lagring. Forslaget fungerer uten nett. Detaljer og tilstander er
samlet
i [måltidsgjenbruk](meal-reuse.md).

### Lagrede måltider

Et registrert måltid kan lagres som en navngitt mal. Malen beholder matvarer,
mengder, næringsgrunnlag og kilde, men er uavhengig av historiske logger.
Brukeren kontrollerer alltid dato, måltidskategori og mengder før eksplisitt
logging. Forhåndsvisningen bruker en kompakt destinasjonsrad, mengder med synlig
enhet og en fast hovedhandling nederst; kilden er sekundær informasjon.
Enkeltlogger redigeres i samme visuelle mønster og bruker presentasjonsnavnet
«Kveldsmat». Alle nye logger lagres atomisk og kan angres samlet. Se [lagrede
måltider](saved-meals.md).

### Førstegangsbruk – kontrollert mot kode 2026-10-04

```text
Åpne appen
  → forsøk å gjenopprette eksisterende sesjon
  → opprett lokal profil automatisk når ingen konto er lagret
  → Første måltid: søk med fokus, Skann og Manuelt
  → velg matvare og kontroller mengde, enhet og måltid i produktkortet
  → loggfør lokalt
  → Hjem med bekreftelse og Angre
```

«Gå til Hjem» avslutter førstegangsvisningen uten logging. «Logg inn» er en
sekundær handling. Kort informasjon om lokal lagring og valgfrie konto/mål,
personvernlenke og informasjon om manglende skybackup følger søket. Ved feil
beholdes input slik at brukeren kan prøve igjen. Lokale treff og manuell
registrering fungerer uten nett; eksterne katalogoppslag krever nett.

Ingen introduksjons- eller målveiviser blokkerer første logging. Mål settes
valgfritt under Profil → Daglige mål; oppstart oppretter ikke et skjult mål.
Ved stor tekst stables søkehandlingene vertikalt, og innholdet kan rulles.
Søkeresultatets bilde og fremdriftsindikator ligger over teksten ved
tilgjengelighetsstørrelser, slik at navn, enhet og kilde får hele radbredden.
Detaljer om fullføring, gjenåpning og kjent konto finnes under
[Første logging](#første-logging-2026-10-02).

Lokal bruk er fullverdig og tidsubegrenset. Konto er et valgfritt valg på
førstegangsvisningen og i Profil. Konto skal ikke omtales som sikkerhetskopi eller
flerenhetssynk før servernedlasting og gjenoppretting er implementert. Hvis en
lokal profil med data logger inn, må brukeren bekrefte før dataene atomisk
knyttes til kontoen. Utlogging skjuler kontodataene på enheten; de blir ikke
synlige for en ny lokal profil.

Målberegninger skal merkes som veiledende. Førstegangsbruk skal ikke love medisinsk
effekt eller gjøre vekt obligatorisk når funksjonen kan fungere uten.

### Redigere daglige mål

Profil → Daglige mål åpner et skjema med lagrede kalorier og makromål i gram.
Verdiene beholdes nøyaktig, også ved lagring uten endringer. «Avbryt» forkaster
utkastet. «Lagre endringer» validerer feltene, lagrer lokalt og bekrefter
«Målene er lagret på enheten». Ved feil beholdes utkastet, og brukeren kan prøve
igjen. Under lagring er redigering og gjentatte lagretrykk deaktivert.

«Beregn nytt forslag» åpner en separat veiviser med måltype, tempo,
aktivitetsnivå og makrofordeling. Den bruker lagrede personopplysninger når
beregningsgrunnlaget er gyldig. Et automatisk forslag krever gyldig vekt,
høyde, alder 18+ og valg av kvinne- eller mannvarianten i voksenformelen.
Ved manglende eller annet formelgrunnlag skal appen ikke gjette et generelt
kaloritall; brukeren kan oppdatere Personlige detaljer eller angi eget mål.
Resultatet fremhever «ca.» kalorier med enhet, med makroer i kompakte rader.
Estimatforklaringen står under resultatkortet. «Bruk forslaget» er
primærhandlingen og endrer bare utkastet; vanlig lagring kreves etterpå. Veiviseren
oppdaterer ikke personopplysninger. Førstegangsbruk åpner logging direkte; mål settes valgfritt under Profil.

Forslaget omtales som et «estimert startpunkt», ikke som en anbefaling eller
fasit. Standardprofilene for makroer ligger innenfor NNR 2023-intervallene for
voksne: Balansert 15/50/35, Mer protein 20/45/35 og Mer karbohydrat 15/55/30
energiprosent for protein/karbohydrat/fett. Egendefinerte gramverdier beholdes.

Målskjermen viser alltid kalori- og makrofelt. Har brukeren ikke opprettet mål,
forklarer tomtilstanden at egne verdier eller et veiledende forslag kan brukes.
Ingen mål opprettes før brukeren eksplisitt lagrer.

Feltene har synlige etiketter og enheter, norsk desimaltegn og feil ved feltet.
Skjermen ruller ved tastatur og stor tekst. Eksisterende `CardContainer`,
`PrimaryButton`, typografi og semantiske farger brukes uten nye design-tokens.

### Logge en kjent matvare

```text
Trykk Loggfør eller åpne et måltid
  → bekreft måltid
  → søk, skann eller velg hurtigvalg
  → kontroller produkt, mengde, enhet, næringsverdi og kilde
  → trykk Legg til
  → lagre domenedata og synkhendelse lokalt
  → lukk produktarket og vis en kompakt bekreftelse med Angre
  → fortsett i opprinnelig kontekst; skanneren er klar for neste vare
```

Mengde foreslås når datagrunnlaget tillater det, men skal kunne redigeres. Ved
lagringsfeil beholdes mengde og måltid, og «Prøv igjen» vises ved handlingen.
Vellykket lagring bekreftes med vare, mengde, måltid og «Lagret på enheten».
Bekreftelsen er ikke-modal, forsvinner etter fire sekunder og tilbyr Angre.

### Skanning

```text
Start skanning
  → be om kameratilgang ved behov
  → les strekkode
  → gi diskret visuell/haptisk bekreftelse
  → slå opp lokalt og eksternt
  → åpne produktdetalj eller ukjent-produkt-flyt
```

Ved manglende kameratilgang forklares hvorfor tilgangen trengs, med vei til
Innstillinger og søk/manuell registrering som reelle alternativer.

### Ukjent produkt

```text
Ingen treff på strekkode
  → forklar at produktet ikke ble funnet
  → skann igjen, søk eller opprett manuelt
  → oppgi navn og dokumenterte næringsverdier
  → vis kilde som brukeroppgitt
  → lagre lokalt og fortsett til mengde
```

Manglende verdier skal ikke fylles med antakelser. Skjemaet skal skille mellom
påkrevd og valgfritt innhold og forklare feil ved feltet.

### Offline og synk

Den normative funksjonslisten, konfliktavgrensningen og statusmatrisen finnes i
[offline-adferd og synkstatus](offline-behavior.md).

Dagens lanseringsscope bruker `DomainUploadPolicy.localOnly`: data og
synkhendelse lagres atomisk lokalt, og status er «Lagret på denne enheten».
Nettforbindelse eller kontokobling starter ikke opplasting eller retry-timere.

Følgende flyt gjelder en framtidig, særskilt godkjent synkfunksjon:

```text
Bruker lagrer uten nett
  → lagre data og synkhendelse atomisk lokalt
  → bekreft at registreringen er lagret på enheten
  → vis diskret ventende synkstatus
  → forsøk synk når nett er tilbake
```

Synkstatus er sekundær så lenge brukeren kan fortsette. En serverfeil skal ikke
overskrive eller skjule en vellykket lokal lagring. «Alt synkronisert» skal ikke
brukes uten presisering så lenge kontrakten bare bekrefter denne enhetens
opplastingskø.

## Skjermtilstander

Alle nye eller vesentlig endrede skjermer skal definere:

| Tilstand | Krav |
| --- | --- |
| Loading | Behold skjermstruktur; ikke blink en tomtilstand først. |
| Tom | Forklar hva området er til for og tilby relevant neste handling. |
| Offline | Fortell hva som fortsatt virker, og hva som venter. |
| Feil | Forklar problemet uten skyld; behold input og tilby retry eller alternativ. |
| Suksess | Bekreft kort hva, mengde og måltid som ble lagret. |
| Deaktivert | Forklar årsaken når den ikke er åpenbar; bruk ikke bare redusert opacity. |
| Ekstreme data | Støtt lange navn, store verdier, manglende næringsstoffer og mange logger. |

## Næringsvisning uten mål

Kalorier og tilgjengelige makroverdier vises konsekvent. Brukere som velger kun
loggføring får næringsoversikt uten målprogresjon. Måltall, gjenstående-verdi og
progresjonskomponenter vises først når et mål er eksplisitt opprettet.

## UX-tekst

Bruk kort, konkret norsk og handling først:

- «Loggfør mat»
- «Logg til: Lunsj»
- «Lagret på denne enheten» (dagens lokale lagring)
- «Lagret på enheten – venter på synk» (framtidig godkjent synkfunksjon)
- «Vi fant ikke denne strekkoden»
- «Prøv igjen»
- «Ingen logget ennå»

Unngå:

- moralske vurderinger av matinntak eller kroppsvekt
- absolutte helseløfter
- «Du har feilet», «dårlig dag» eller «overskredet målet»
- å kalle estimater eller brukeroppgitte verdier dokumenterte fakta

## Tilgjengelighetskrav

- effektiv trykkflate på minst 44 × 44 pt
- Dynamic Type uten tap av kritisk informasjon eller handling
- Ved tilgjengelighetsstørrelser vises fanene over to rader med Loggfør på en egen rad mellom dem. Alle handlingene er synlige samtidig.
- logisk VoiceOver-rekkefølge og meningsfulle etiketter
- normal tekst minst 4,5:1 kontrast; stor tekst og meningsfulle UI-elementer
  minst 3:1
- status uttrykkes med tekst eller ikon i tillegg til farge
- redusert bevegelse respekteres; animasjon er aldri nødvendig for forståelse
- haptikk og lyd er tilleggssignaler og kan slås av

## Akseptansekriterier for varige UX-endringer

En ny eller endret flyt er ikke ferdig før:

- brukerbehov og primærhandling er dokumentert
- loading, tom, offline, feil og suksess er vurdert
- lokal lagring og eventuell synk er tydelig skilt
- kilde, måleenhet og manglende data håndteres uten gjetting
- synlige næringsverdier og tilgjengelighetstekst samsvarer
- varige nye mønstre eller tokens er dokumentert i designsystemet
- implementert status og relevante detaljspesifikasjoner er oppdatert

### Sletting av enkeltvarer i matloggen

Enkeltvarer slettes uten bekreftelsesdialog. En kompakt melding over bunnmenyen
tilbyr «Angre» i fire sekunder (åtte med VoiceOver). Flere raske slettinger
samles og kan gjenopprettes atomisk med samme mengde, enhet, næringsgrunnlag
og tidspunkter. Gjenoppretting bruker nye logg-ID-er for å tåle forsinkede
slettehendelser. Bekreftelser for større slettinger beholdes.

## Måltidsrommet

Dagsloggen viser alltid hele valgt dag, med samlet næring og antall varer
øverst og Frokost, Lunsj, Middag og Kveldsmat i samme liste. Tomme måltider
viser «Ingen mat registrert» og «Legg til». Måltidsknappene ruller til en
seksjon uten å skjule resten av dagen; de nullstiller et aktivt søk og setter
måltidskontekst for logging. Åpning fra et måltid på Hjem ruller til seksjonen.
Datobytte viser hele den nye dagen. «Velg frokost» og «Se hele dagen» er fjernet.
Produktbilder, navn og mengde prioriteres; næring per vare er sekundært.
Trykk eller VoiceOver-handlingen «Rediger» åpner eksisterende redigering;
sveiping tilbyr flytting og sletting med angre. «Legg til» ved seksjonen
bruker det måltidet og valgt dato. Søk gjelder hele dagen; dagsnæringen
summerer alle varer uavhengig av søk. Lasting skilles fra tom dag og ingen
søketreff. Måltidsmenyen kan lagre alle måltidets varer som en mal.
«Kopier hele dagen fra i går» beholder eksisterende dagsscope.

### Linjalvelger i eldre onboarding – historisk implementasjon

Den eldre målveiviseren (`MatLoggOnboardingFlowView`) er bevart i kode, men
har ingen aktiv inngang i dagens førstegangsflyt. Beskrivelsen nedenfor gjelder
denne veiviseren; aktiv redigering skjer under Profil.

Vekt og høyde bruker samme linjalvelger som Personlige detaljer, med tekst
tilpasset onboarding. «Bruk verdi» oppdaterer bare onboarding-utkastet.
Avbryt beholder tidligere input; tomme felt fylles ikke automatisk med
linjalens startverdi. Direkte inntasting og fjerning er tilgjengelig.
Eksisterende validering avgjør om opplysningene kan brukes i beregningen.

### Første logging (2026-10-02)

Etter forsøk på sesjonsgjenoppretting opprettes lokal profil automatisk ved
første åpning uten lagret konto. Mislykket gjenoppretting av en kjent konto
beholder eksplisitt innloggingsinngang, uten å bytte eier automatisk. Førstegangsvisningen åpner to korte, sveipbare introsider: «Matlogging gjort enkelt»
og «Oversikt på dine premisser». Lokalt bundlete fotografier viser en frokostskål og pizza. Native
SwiftUI-sidevisning følger fingeren under sveiping; hver side er rullbar. «Neste» åpner side 2, mens «Logg din første matvare»
og «Hopp over intro» åpner søk med fokus, skanning og manuell
registrering på samme flate. Kort informasjon om lokal lagring, valgfri konto
og mål samt personvernlenke følger søket. Innlogging er sekundær.

Introen krever to trykk før logging, eller ett med «Hopp over intro»; målberegning, separat personvernside og oppsummering inngår ikke i oppstarten. Måloppsett gjenbruker Profil → Daglige mål. Kamera etterspørres først
etter valgt skanning. Produktkortet beholder mengde, enhet, kilde og måltid.

Bekreftet lokal lagring åpner Hjem med eksisterende kvittering og Angre.
Kvitteringen har også en synlig «Lukk bekreftelse»-knapp, slik at brukeren
kan frigjøre de underliggende matradene uten å angre loggingen eller vente.
«Gå til Hjem» avslutter også førstegangsvisningen; ellers starter den på introen ved
neste åpning. Angre starter ikke onboarding på nytt. Tidligere fullført
onboarding bevares. Normalflyten har fire skjermer og fire trykk pluss tekstinntasting
for lokalt treff med passende foreslått mengde og måltid.

## Antall og porsjonslogging (2026-10-02)

Produktkortet har én mengdevelger med gram/ml og tilgjengelige porsjoner.
Porsjonsvalg viser antallsfelt, −/+, mengde per porsjon, kilde og beregnet total.
Desimalantall er tillatt, og næringsoversikten følger totalen. Første eksplisitte
porsjonsvalg starter på 1; senere enhetsbytter bevarer totalen. Sist brukte
antall gjenbrukes bare når porsjonsgrunnlaget fortsatt matcher.

Logg og redigering viser eksempelvis «2 Polarbrød · 75 g». Historisk grunnlag
bevares ved katalogoppdatering. Basismengde er alltid tilgjengelig. Ugyldig
input deaktiverer lagring, og mislykket redigering beholder utkastet for retry.
Pakkevekt vises som hel pakke; navn alene bestemmer ikke stykkvekt.
Ingen gram/ml-konvertering uten dokumentert grunnlag, og ingen porsjonseditor
inngår i denne versjonen. Produktkortet brukes likt fra skanning og søk.
Ved tilgjengelighetsstørrelser står enhetsvelgeren under etiketten og får
tilgjengelig bredde. Tallfelt og øk/reduser-kontroller skal ikke bli bredere
enn skjermen når Dynamic Type skalerer opp.

## Lokal lansering – 3. oktober 2026

Hjem og Profil bruker «Lagret på denne enheten» uavhengig av nettstatus eller
hvilende kø. Ingen ventende opplasting/retry presenteres i lokal modus.
Konto beskrives som innlogging uten skybackup, også ved bekreftet kontokobling.
Første logging viser kort informasjon om datatap og eksport i den scrollbare
listen, før søket er startet. Informasjonen skal ikke låses til bunnen og
fortrenge handlinger ved store tilgjengelighetsstørrelser. Profil → Innstillinger
har samme forklaring og «Eksporter data», med tydelig tekst om manglende import.
Eksisterende tokens, tabbar-clearance og systemdeling beholdes.

### Bearbeidingsgrad på produktkortet (2026-10-03)

OFF-produkter viser en kompakt, trykkbar NOVA-rad før måltidsvalget.
Gruppenavn og kildebasert status vises uten helsescore. Klassifiseringsraden
bruker dempet grønn/rød bakgrunn som beskrevet nedenfor.
Raden åpner et stort, rullbart forklaringsark med produktnavn, status,
tilgjengelig norsk grunnlag, ingredienser og produktlenke. Arket har Lukk
og støtter sveip for lukking. Mengde og måltid bevares. Ukjente markører
vises ikke som tekniske tagger; delvis forståelig grunnlag merkes. Manglende klassifisering og ingredienser beskrives eksplisitt.
Opplysningene følger produktcachen og fungerer offline; klassifiseringen er
gjeldende kataloginformasjon, ikke et historisk snapshot av matloggen.

### Nutri-Score og produktinformasjon (2026-10-03)

Ett produktinformasjonskort samler Nutri-Score og bearbeidingsgrad etter
næringsoversikten per 100 g og før måltidsvalget. Begge rader åpner egne
forklaringsark uten nye nettverkskall. Nutri-Score viser offisiell A–E-grafikk for kjente beregningsversjoner
(2021: original, 2023: «New calculation»). Bildene følger appen og virker
offline. Ved ukjent/manglende versjon vises tekstlig karakter. Kilde og
algoritmeversjon vises i arket; ingen lokal beregning eller poengoversikt.
Manglende karakter vises som «Ikke tilgjengelig». Mengde og måltid bevares.

Grafikken er hentet uendret fra Open Food Facts:
https://static.openfoodfacts.org/images/attributes/dist/nutriscore-{a-e}.svg
og `nutriscore-{a-e}-new-en.svg`. Bruk av offisiell merking følger
https://www.santepubliquefrance.fr/en/nutrition-and-physical-activity/nutri-score
og OFFs veiledning om offisielle assets.

### Forklaring av Nutri-Score (2026-10-03)

Kun Nutri-Score-arket viser kildeoppgitte komponenter og poeng fra samme
2023-beregning som karakteren. Plusspoeng/minuspoeng vises med verdier,
originale enheter og «x av y», uten egne poengberegninger. Estimater og
utelatt proteinbidrag forklares; manglende verdier blir aldri null. Ukjent
versjon eller karakteravvik gir generell forklaring uten beregningsdetaljer.

### Visuelle poengbidrag (2026-10-03)

Nutri-Score-arket viser kompakte komponentrader med navn/verdi, kildepoeng
og segmentbokser. Totalen står ved seksjonstittelen. Lange navn og stor
tilgjengelighetstekst får stablet layout; segmentene brytes etter tilgjengelig
bredde. Plussbidrag bruker grønn nutritionPositiveContribution, minusbidrag rød
nutritionNegativeContribution; farge er aldri eneste
forklaring. VoiceOver leser tekstverdiene, ikke hver boks. Bokser viser bidrag
til Nutri-Score, ikke daglige anbefalinger. Ugyldige/manglende poengtall
eller maksimum over 100 gir ingen segmentillustrasjon.

### Protein som ikke er medregnet

Ved utelatt proteinbidrag vises en proteinrad nederst i plusspoengkortet,
uten poengsegmenter eller nullpoeng. «Teller ikke med i Nutri-Score» åpner
en kort forklaring via infoikon. Mengden vises bare når dokumentert
næringsgrunnlag matcher beregningen og begge gjelder varen som solgt.
Plusspoengtotalen endres ikke.


### Tydeligere språk om ultraprosessering (2026-10-03)

Produktinformasjon viser næringsinnhold, Nutri-Score og «Bearbeidingsgrad»
på samme kortflate med konsekvente skillelinjer (oppdatert 2026-10-04).
Bearbeidingsgrad viser den konkrete gruppen og «NOVA 1–4» i en kompakt
brikke med mørk, halvfet tekst: «Minimalt
bearbeidet» (NOVA 1), «Bearbeidet matlagingsingrediens» (NOVA 2), «Bearbeidet»
(NOVA 3) og «Ultraprosessert» (NOVA 4). Ukjent/ugyldig gruppe viser «Ikke
tilgjengelig» i samme brikkeform med nøytral grå bakgrunn, uten NOVA-nummer. «Kilde: Open Food Facts» står under.
Brikken bruker svak rosa bakgrunn for NOVA 4 og svak grønn for NOVA 1–3,
med samme form og flerlinjestøtte. Selve raden har nøytral bakgrunn.
Nutri-Score beholder offisiell logo og får vertikal layout ved
tilgjengelighetsstørrelser. Kildelenke, hentetidspunkt og «Oppdater» samles i
kortets fot; hentestatus og feilmelding vises samme sted. Trykkflater er minst
44 pt høye, og radene har fleksibel høyde og full tekst.
Arket «Bearbeidingsgrad» viser produkt, status, gruppeforklaring, avgrensning
mot næringskvalitet, «Hva bygger vurderingen på?», ingredienser, utfellbar
NOVA-forklaring, kilde, hentetidspunkt og produktlenke. Markører knyttes til
aktuell gruppe; ukjent grunnlag gjettes aldri. Gyldig gruppe beholdes selv om
forklarende markører mangler. Åpning krever ingen IO og bevarer loggingstilstand.

### Samlet loggingkort på produktdetaljer (2026-10-03)

Måltid og mengde vises på én kortflate med tydelige deloverskrifter og en
diskret intern skillelinje. Måltidsvalg bruker fire knapper med lik bredde i
et rutenett med to kolonner, valgt måltid i dempet rosa. Dato vises under
Måltid. Mengdevelger, porsjonsgrunnlag, total mengde og «Næringsinnhold for
din mengde» følger under. Full tekst og fleksibel høyde beholdes ved stor
skrift. Den faste «Legg til»-knappen bruker fortsatt valgt måltid.

### Prioritering på produktdetaljer (2026-10-03)

Produktbilde (160 pt), fullt produktnavn og tilgjengelig merke kommer først.
Loggingkortet følger med mengde, næringsinnhold og deretter måltid/dato.
Valgt måltid har både rosa bakgrunn og hake. Produktinformasjon kommer etter
logging og samler utfellbart næringsinnhold per 100 g/ml, Nutri-Score og NOVA
(de to siste når OFF-metadata er tilgjengelige). Kilde, hentetid og
oppdateringshandling følger under. Den faste lagreknappen viser måltid og
total mengde. Eksisterende datagrunnlag, validering og lagring beholdes.

Mengdevelgeren har en ramme rundt valgt porsjon/enhet og nedoverpil.
Antall vises til venstre for en samlet kontroll med minus, tallfelt og pluss.
Ved tilgjengelighetsstørrelser vises etiketten over kontrollgruppen. Generisk
«portion» vises som «Porsjon»; råverdi og lagret porsjonsgrunnlag beholdes.

### Norske feilmeldinger (2026-10-03)

Konto- og lagringsmeldinger bruker norsk tekst fra feiltype/kode eller en
handlingsspesifikk fallback. Rå servertekst og systemfeil vises ikke direkte.
Ukjente feil lover ikke at en flertrinnshandling ble rullet tilbake.
Synkresultater skiller automatisk retry fra behov for oppfølging og omtaler
allerede lagrede hendelser som lokale data. Produksjonssynk aktiveres ikke.

### Redigering av matlogging

Redigeringsarket viser «Rediger logging», produktbilde/navn, eventuell merkevare og
loggingens dato. Mengde og lagret porsjonsgrunnlag kommer først, deretter en kompakt
næringsoppsummering beregnet fra loggingens opprinnelige næringssnapshot og måltidsvalg.
Det gjøres ikke nye katalogoppslag for å åpne arket. «Lagre endringer» er deaktivert
uten en gyldig, reell endring. Under lagring låses kontrollene og lukking; feil vises
ved lagreknappen og beholder utkastet. Stor tekst bruker full arkhøyde.
For tilgjengelige matvarer viser arket et hjerte øverst til høyre. Trykk legger
varen til i eller fjerner den fra favoritter med en gang, uavhengig av om
endringer i loggingen lagres. Et fylt hjerte viser at varen er en favoritt.

Hjems overskrift erstattes av «God morgen» kl. 05–11, «God ettermiddag» kl. 11–17,
«God kveld» kl. 17–23 og «Hei» kl. 23–05, basert på enhetens lokale tid.
Hilsenen oppdateres ved gjenåpning og hvert minutt mens skjermen vises. Andre
valgte datoer viser «Dagsoversikt». Samme plassering og typografi beholdes;
ingen ekstra tekstlinje eller animasjon legges til.

### Samlet detalj og redigering av lagrede måltider

Et lagret måltid åpnes i én detaljflate. «Rediger» bytter samme flate til
redigeringsmodus; sveipehandlingen «Rediger» åpner denne modusen direkte. Navn, bilde,
mengder og fjerning av matvarer redigeres i en kladd. Dato og måltidskategori
skjules under redigering. «Lagre endringer» lagrer lokalt og går tilbake til
oppdatert visning. Feil beholder kladden. «Avbryt» eller lukk ber om bekreftelse
før endrede verdier forkastes. Sveip for å lukke er deaktivert under redigering.
Mengdejustering før logging gjelder bare aktuell loggføring; redigeringskladden
starter alltid fra den lagrede malen. Tidligere loggføringer påvirkes ikke.
Nye matvarer kan legges til i redigeringskladden.

Detaljflaten beholder måltidsnavnet som tittel i begge moduser. «Rediger»/
«Avbryt» ligger fast over scrollinnholdet sammen med modusmarkeringen.
Navn og næringsoppsummering samles i ett kort øverst. Navnet vises som
tekst før logging og som redigerbart felt i redigeringsmodus. Eksisterende bilde har
samme høyde (180 pt) i begge moduser; redigering viser kompakte bildehandlinger.
«Mengdene gjelder denne loggføringen» vises bare før logging. Loggdestinasjonen
samler måltid og dato i ett kort; matvarene ligger i ett eget innholdskort.
Modusmarkeringen skiller «Loggfør lagret måltid» fra «Rediger lagret måltid».
Matvarenes handlingsmeny ligger ved produktnavnet, med reservert plass også
utenfor redigeringsmodus, slik at radstruktur og navnebryting beholdes.

I redigeringsmodus tilbyr måltidsdetaljen «Legg til matvare». Søk og mengdevalg
legger varen i kladden uten logging. Eksisterende vare får oppdatert mengde;
hele kladden lagres først med «Lagre endringer» og forkastes ved avbryt.

### Kildeinformasjon på produktkortet (2026-10-04)

Produktinformasjon samler næringsinnhold per 100 g/ml og vurderingene i ett
kort. En kort næringskilde vises når kildevisning er aktiv eller varen bruker
Open Food Facts. «Kilde og oppdatering» samler næringskilde, eventuell annen
bildekilde og tilgjengelig oppdateringsdato fra kilden i en utvidbar del.
Oppdateringsmeldinger vises også når delen er lukket. Open Food Facts-lenken åpner produktet når gyldig
strekkode finnes, ellers katalogens forside. Hentetidspunkt og Oppdater beholdes.
Det separate Kilder-arket og info-knappen er fjernet. Datakilder, forbehold og
Open Food Facts-lisenser finnes under Hjelp og støtte → Om MatLogg → Datakilder
og lisenser. Kildedata og datoer beholdes i lagringen.

«Legg til matvare» i lagret måltid bruker Loggfør-valgflaten i kladdkontekst,
med søk, skanning og manuell registrering. Dato, kategori og måltidsgjenbruk
skjules. Alle produkter går til kladdens mengdevalg, uten å opprette matlogger.


### Loggerekke på Hjem

Hjem viser en diskret flamme og antall sammenhengende dager med minst én
matregistrering til høyre for hilsenen. Ved stor tekst kan telleren stå under
hilsenen. VoiceOver leser «Mat logget N dager på rad». Null vises dempet;
lasting eller lesefeil viser ingen teller fremfor en uriktig null.

Rekken gjelder dagens dato uavhengig av valgt dato i dagsoversikten.
Registreringens `loggedDate` og enhetens gjeldende kalender/tidssone brukes.
Flere registreringer samme dag teller én gang. En rekke som slutter i går
beholdes til dagen er over; en hel manglende dag bryter rekken. Fremtidige
registreringer teller ikke ennå. Etterregistrering kan reparere et hull;
sletting og Angre beregner rekken på nytt. Vann inngår ikke.

Beregningen er lokal og avgrenset til aktiv profileier, uten nye lagrede
verdier, synkhendelser, premier, varsler eller pressende budskap.


### Onboardingfoto (2026-10-05)

Bildene er lokalt bundlet (1000 px bredde), uten nettverkskall.
- OnboardingBreakfast: Livilla Latini, [Pexels](https://www.pexels.com/photo/a-bowl-of-oatmeal-with-berries-and-raspberries-27850094/).
- OnboardingMeal: ROMAN ODINTSOV, [Pexels](https://www.pexels.com/photo/a-whole-pizza-on-a-wooden-table-5902953/).
- Bruksgrunnlag: [Pexels License](https://www.pexels.com/license/), kontrollert 2026-10-05.

### Gjenoppretting av manuell logging (2026-10-07)

Manuell produktregistrering og påfølgende mengdevalg har ett lokalt utkast per
profil, også uten konto. Hjem, Søk og Loggfør viser Fortsett/Forkast. Et nytt
manuelt forsøk tilbyr først å fortsette eller forkaste et eksisterende utkast.
Lukk beholder utkastet; Forkast krever bekreftelse og sletter ikke et allerede
lagret produkt. Første logging og ukjent strekkode bruker samme flyt. Manuell
oppretting som del av bygging av en måltidsmal beholder eksisterende adferd.

Tekst, næringsgrunnlag, porsjon, ferdig importert bilde og registreringskontekst
lagres etter omtrent 300 ms uten nye endringer. Bakgrunnslegging og Lukk forsøker
å lagre straks. Fortsett gjenoppretter siste vellykkede lokale lagring og riktig
steg. Mengdeskjermen viser opprinnelig dato og eksplisitt dato-/måltidsvalg.
Siste ikke-lagrede endringer kan gå tapt ved brå terminering. Utkast er ikke backup.

Bruk eksisterende komponenter og semantiske tokens, Dynamic Type, VoiceOver og
44-punkters touchflater. Ingen automatisk åpning av utkast over onboarding eller
innlogging. Ved lagringsfeil beholdes input og brukeren kan prøve igjen.

## Landingsside (2026-10-08)

Landingssiden bruker den varme paletten, store ekte appbilder og korte
budskap om bruk uten konto, lokal logging og valgfrie mål. Toppseksjonen har
et telefonbilde og små forklarende kort. Alle appbilder har en diskret mørk
telefonramme som bevarer hele skjermbildet. En samlet måltidsseksjon viser gjenbruk av lagrede måltider med én forklaring,
kompakte yoghurt- og lakseillustrasjoner og et ekte appbilde.
Oversiktsseksjonen har en mørk kontrastflate med egne lyse teksttokens;
lokal logging vises på en varm, lys flate. Måltidsbilder merkes som
AI-genererte illustrasjoner. Primærhandlingen er «Se demoen» så lenge betapåmelding ikke er
åpnet. Den lover ikke tilgang eller samler inn kontaktopplysninger.

Forsiden prioriterer matlogging uten konto, norske matvarer og lokal lagring.
To utfyllende funksjonskort erstatter den lengre funksjonslisten. FAQ på forsiden
begrenser seg til tilgjengelighet, konto og lagring, inkludert manglende skybackup.
«Se demoen» er den gjennomgående primærhandlingen fram til tilgjengelighet er avklart.
Navnebyttet forklares kort nær toppen: «MatLogg heter nå Spor Mat. Samme app, nytt navn.»
Bildedemoen viser søk → mengde → logg og åpner med mengdebildet. Brukeren velger steg manuelt;
ingen automatisk avspilling eller spillknapp vises. Ved redusert bevegelse
er CSS-animasjoner slått av. Appbilder beholder original tekst, tall og
merking som demodata.

### Flervalg i dagsloggen (9. oktober 2026)

«Velg» aktiverer valgmodus for registreringer på valgt dato. Trykk på hele
vareraden markerer eller fjerner markering; vanlig redigering og sveiping er
utilgjengelig i valgmodus. Brukeren kan velge alle varer eller en måltidsgruppe,
se antall valgte og avslutte med «Avbryt». Valget følger logg-ID, ikke produkt-ID,
og nullstilles ved dato-/profilbytte eller når dagboken lukkes.

I valgmodus erstattes den vanlige bunnmenyen midlertidig av én valgmeny i
samme avrundede flate: antall valgte, «Lagre måltid» og «Slett» (variant C).
«Avbryt», datobytte eller fullført handling gjenoppretter vanlig bunnmeny.
Listen holder klaring over valgmenyen uten et ekstra handlingsfelt eller
avstand for begge menyer. Ved stor tekst vises antallet over handlingsraden.
Begge menyer deler samme vert og bunnplass. Overgangen kryssfades kort, og
markeringer/antall får korte overganger. «Reduser bevegelse» slår av disse
animasjonene. Måltidslagring bruker bare utvalget og
beholder mengder/enheter/porsjoner og eksisterende næringsgrunnlag. Ved blandede
måltidsgrupper kan foreslått kategori velges i arket. Måltidsmalen har fortsatt
grense på 1–50 varer; sletting har ikke denne grensen.

Samlet sletting bekreftes med antall registreringer og lagres atomisk lokalt
sammen med synkhendelser. Én Angre-operasjon gjenoppretter batchen med nye ID-er.
Ved feil beholdes utvalget; avbrutt måltidslagring beholder også valget.

### Manuell inntasting av strekkode

«Skriv inn strekkode» finnes på skanneskjermen, også uten kameratilgang.
Et ark tar imot GTIN med 8, 12, 13 eller 14 sifre, støtter innliming og
validerer kontrollsiffer før eksplisitt «Finn produkt». Innledende nuller
bevares; GTIN-14 normaliseres som ved eksisterende Data Matrix-oppslag.
Kameradeteksjon pauses under inntasting og oppslag. Samme lokale/eksterne
produktoppslag og produktkort brukes, med valgt måltid og dato beholdt.
Feil beholder input og tilbyr nytt oppslag, navnesøk eller manuell
produktregistrering med strekkoden videreført. Lokale treff fungerer uten
nett; ukjente eksterne produkter krever nett.

## Logging av tilberedt produkt (2026-10-12)

Mengdevelgeren viser «Gram tilberedt mat» eller «Milliliter tilberedt mat»,
og «Næringsverdiene gjelder ferdig tilberedt mat. Oppgi vekten etter tilberedning.»
Næringsgrunnlaget vises også i produktinformasjonen. Historiske mengder merkes
«tilberedt», og redigering og lagrede måltider bruker snapshotets status.
Tidligere mengdepreferanser gjenbrukes ikke for tilberedte katalogprodukter,
siden preferansene ikke dokumenterer tilberedningsgrunnlag. Standard 100 g/ml
er kun et redigerbart per-100-utgangspunkt, ikke en dokumentert porsjon.
Hurtiglogging og oppdatering på et åpent produktkort skal ikke tolke om en
gammel mengde når tilberedningsgrunnlaget endres. Manuell registrering fra
emballasjen er alternativet ved ufullstendige data.

### Deling av lagrede måltider

«Del måltid» i måltidsforhåndsvisningen åpner et eget ark med et stort kort,
velgerne Lys/Mørk/Foto og «Del kortet» nederst. Stilene kan også sveipes.
Valget markeres med hake og huskes lokalt. Eksporten bruker gjeldende mengder,
uten å lagre eller loggføre måltidet. Kortet har fast 9:16-format, mens kontrollene
følger Dynamic Type. Ingen profil-, mål- eller vektopplysninger inngår.
Se [lagrede måltider](saved-meals.md#del-måltidskort) for feiltilstander og innhold.


### Apple Helse-eksport – versjon 2.0, 16. november 2026

I Release fra versjon 2.0, og i Debug med `--enable-healthkit-export`, viser Apple Helse-innstillingene
«Del til Apple Helse». Skjermen bruker eksisterende Form, semantiske tokens og
bunnmenyklaring. To brytere velger alle tilgjengelige næringsverdier og manuelt registrert vekt;
«Lagre valg og be om tilgang» innhenter bare valgt skrivetilgang. Dagens
lesebrytere er uavhengige. Nye/endrede registreringer deles, uten automatisk
historikkeksport. Status skiller ventende overføring fra sist fullførte overføring;
feil skal bekrefte at maten fortsatt er lagret lokalt. «Prøv overføring nå»
prøver igjen uten ny tilgangsdialog. «Stopp all deling» stopper nye forsøk og
beholder allerede delte data. Separat sletting krever bekreftelse og gjelder
bare profilens egne overføringer. Native Dynamic Type og VoiceOver brukes;
tilgjengelighet med største tekststørrelse må verifiseres før release.


### Brukerinitiert Helse-historikk – 16. november 2026

Under Apple Helse → Del til Apple Helse finnes «Del tidligere registreringer»
når profilen har aktiv deling. Egen skjerm velger hele historikken (standard), siste 7 eller 30 kalenderdager
(inkludert i dag), eller fra/til og med. Fremtidige dager og omvendt periode
kan ikke overføres. Bare aktivt delte datagrupper kan velges: matlogger med
tilgjengelige næringsverdier og manuelt registrert vekt, aldri Helse-leste målinger.
«Vis oversikt» viser periode, antall mat-/vektregistreringer og antall
Helse-verdier som allerede er delt eller kølagt uten endringer. Antall Helse-verdier per matlogg avhenger av tilgjengelig næringsgrunnlag. Tom periode har deaktivert delingsknapp.
En separat bekreftelse kreves før «Del til Apple Helse». Historikken leses på
nytt atomisk ved kølegging; endret/slettet grunnlag krever ny oversikt.
Resultatet skiller overførte fra ventende verdier. Retry bruker eksisterende
«Prøv igjen». Å lukke skjermen angrer ikke kølegging; allerede delte verdier
kan slettes med eksisterende profilomfattende Helse-sletting. Ingen ny
batch-angreknapp eller automatisk historikk ved aktivering.


### Utvidet næringseksport – 19. november 2026

«Alle tilgjengelige næringsverdier» omfatter de 39 kostholdsdatatypene i
HealthKit når registreringen har gyldig datagrunnlag. Kalorier, makroer,
fiber, sukker, fettsyregrupper, kolesterol, vitaminer, mineraler, koffein og
vannvolum har eksplisitt type/enhet. Ingen manglende verdi fylles med null.
Matvaretabellens vannmasse og appens glass uten volum blir ikke tolket som ml.
Enheter som IU, RAE, RE og mg-ATE uten avklart mapping utelates; ingen
konvertering fra vitaminforløpere eller aktivitetsenheter gjettes.

«Lagre valg og be om tilgang» ber også eksisterende brukere om nye typer.
Bekreftet historikkdeling gjør det samme før kølegging; avslåtte typer forblir
ventende uten å blokkere øvrige typer. Ingen historikk overføres automatisk.
«Hele historikken» velger alle tilgjengelige lokale dager til og med i dag.
Forhåndsvisningen skiller eldre logger med rekonstruert detaljnæring fra logger
uten detaljgrunnlag. Rekonstruksjon bruker kun kjent kilde, samsvarende mengdeenhet,
tilberedning og eksisterende makroverdier. Oppdatert produkt etter logging
avvises når kildens oppdateringsdato er kjent. Udatert produktgrunnlag omtales
som rekonstruksjon, ikke som opprinnelig snapshot. Brukeren bekrefter oversikten.
Ved bekreftelse lagres det ekstra grunnlaget og rekonstruert-opphav lokalt for senere redigering og gjenbruk. Opprinnelig dato, mengde, kalorier og makroer endres ikke. Bekreftelsen leser grunnlaget
på nytt; endringer krever ny oversikt. Samme registrering/næringsstoff beholder
identitet også ved etterfylling av historikk.

## Spor-maskot – 25. november 2026

Den eksisterende tosiders introduksjonen beholder handlinger og tekster, med
Spor som illustrasjon. Første side kan spille en kort hilsen én gang per
visningslevetid. Hjem viser en liten Spor ved hilsenen, uten nytt kort.
Andre datoer bruker stillfigur. Tomme favoritter og lagrede måltider beholder
forklaringer og handlinger med Spor over teksten.

Hjem-hilsen kan starte én gang per lokal kalenderdag, bare på dagens dato og
når Hjem er valgt uten onboarding eller overliggende loggførings-/kameraflyt.
Siste faktiske start lagres per installasjon, separat fra domenedata og synkkø.
Introen teller ikke som Hjem-hilsen. Bakgrunn og navigasjon bort stopper
avspillingen; retur samme dag gjentar den ikke. Reduser bevegelse og feil gir
stillbilde. Ingen konto/nettverk eller ernæringsstyrte reaksjoner introduseres.

Fysisk kontroll avdekket først en tom 3D-flate ved tidlig rendereroppretting.
Utsatt oppretting etter gyldig ressurslasting gjenopprettet synlig vinking på
iPhone 17. Animasjonen er aktivert på maskotbranchen; se
[plan og kontrollstatus](plans/spor-mascot-app-integration.md).

### Trykkhilsen på Hjem – 25. november 2026

På dagens Hjem kan brukeren trykke på Spor for én kort hilsen. Automatiske
hilsener beholder dagsgrensen; manuelle trykk bruker ikke opp eller endrer den.
Trykk ignoreres mens en hilsen lastes eller spilles. Etterpå kan brukeren trykke
igjen. Navigasjon bort, bakgrunn og overliggende flyt stopper avspillingen.

Reduser bevegelse sperrer fortsatt automatisk avspilling. Den eksplisitte
handlingen «La Spor vinke» kan spille en hilsen også med innstillingen på,
som et bevisst valg om å spille animasjonen. VoiceOver leser knappen og
status «Klar», «Laster» eller «Vinker». Andre illustrasjoner er dekorative.
Ved tilgjengelighetsstørrelser legges figuren på egen rad under hilsenen,
slik at 72 pt-knappen er tilgjengelig uten å klemme teksten. Andre datoer,
lastingsfeil eller deaktivert maskotfunksjon beholder stillbilde.

### Tom dagslogg og forberedt skannehistorikk – 26. november 2026

Dagsloggen vises på Hjem og bruker Spor som allerede står ved hilsenen.
En vellykket tom dag viser «Ingen mat registrert denne dagen» og «Legg til
mat», koblet til eksisterende logging for valgt dato. Ingen ekstra figur
legges i dagsoversikten. Lasting og lesefeil beholder egne tilstander.

Den eksisterende, foreløpig utilgjengelige `ScanHistoryView` er klargjort med
120 pt stillfigur, «Ingen nylige skanninger», forklaring og «Skann strekkode».
Innholdet kan rulle ved stor tekst. Ingen ny inngang er lagt til. Stillfiguren
har ingen animasjon eller egen tilgjengelighetshandling. Se
[implementeringsplan og kontrollstatus](plans/spor-empty-states.md).
