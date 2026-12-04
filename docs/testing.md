# Testing

MatLogg bruker risikobasert testing. Datatap, feil ernæringsberegning,
auth/eierskap, synk/idempotens, sletting og personvernvalg prioriteres foran ren
visuell dekning.

## Varige krav til lese- og kandidatverifisering

Bruk feilkontrakten i [arkitekturprinsippene](architecture-principles.md).
Ved endrede lesegrenser velges målrettede kontroller for tomt lager, manglende
valgfri rad, SQL-/dekodingsfeil og avvisning av delresultater. Test også at
retry kan lykkes, samme konteksts innhold beholdes ved oppdateringsfeil, og
profil-/datobytte samt utdaterte svar ikke viser feil data. Omfanget følger
endringen; listen er ikke krav om full suite for hver rettelse.

Registrer kodecommit, eventuelle lokale endringer, scheme/konfigurasjon,
plattform/OS og faktisk resultat. Skill build-for-testing, macOS-harness,
iOS-runtime, UI-smoke og manuell tilgjengelighetskontroll. Historiske tester
gjelder sitt opprinnelige scope. Fysisk QA som skriver data bruker egne
bundle-ID-er og isolert datacontainer/nøkkelring med syntetiske testdata.
Rå logger, store snapshots, skjermbilder og xcresult-pakker holdes utenfor
repoet; behold regresjonstestene og korte, kandidatbundne resultatreferanser her.

## Måling av testdekning

Kjør fra repo-roten med Deno 2.5.4 og en dedikert QA-simulator:

```bash
npm run functions:coverage
bash scripts/measure-test-coverage.sh ios 'platform=iOS Simulator,name=<QA-simulator>'
```

Hver kjøring får en ny mappe under ignorert `build/coverage/`, med commit,
arbeidstrestatus, verktøyversjon og testlogg. iOS kjører hele `MatLoggTests`
med kode-dekning og skriver `tests.xcresult`, `report.json` og `report.txt`.
Rapporter app-targetet `MatLogg.app` separat fra avhengigheter og testkode.
Deno skriver linje-/grendekning, LCOV og HTML under `profiles/`. Dekningen
omfatter bare lastede moduler; dagens tester laster `_shared/sync-contract.ts`
og `_shared/account-deletion.ts`, ikke HTTP-handlerne eller `_shared/client.ts`.

Supabase CI lagrer rapportene som artifacts, kjører hele iOS-enhetstesttargetet
og fire UI-tester for første logging, redigering med omstart, samlet
sletting/Angre og vannlogging med omstart. Testfeil stopper jobben; det er
foreløpig ingen prosentbasert gate. pgTAP og HTTP-/integrasjonstester
rapporteres som beståtte scenarioer, ikke som en felles kode-dekningsprosent.

Måling 2026-10-12 med Deno 2.5.4:

| Område | Linjer | Grener | Resultat |
| --- | --- | --- | --- |
| Delte Edge-moduler før nye tester | 89,8 % | 76,3 % | 15 tester bestod |
| Delte Edge-moduler etter nye tester | 97,1 % | 93,3 % | 19 tester bestod |
| iOS app-target, enhetstester | 32,57 % | Ikke grenmålt | 380 tester bestod |
| iOS Services + ViewModels | 82,33 % | Ikke grenmålt | Delmengde av app-targetet |
| PostgreSQL/RLS | Ikke linjemålt | Ikke grenmålt | 101 kontroller i 8 filer bestod |
| Legacy `backend/src`, vanlig `npm test` | 28,27 % | 70,51 % | 6 testskript bestod |

Databasemålingen brukte en ny lokal instans med prosjekt-ID
`matlogg-coverage-qa`, nye migrasjoner og syntetiske testdata på port 56322.
Eksisterende lokale instanser ble ikke endret. Legacy ble målt med Node 24,
V8-profiler og c8 10.1.3 (`--all --src backend/src --include 'backend/src/**/*.ts'`).
Legacy-tallet inkluderer umålte filer som 0 % og utelater egne Apple- og
database-/HTTP-integrasjonstester; det er ikke dekningen av hele backend-testpakken.
Kontoslettingens eksisterende ende-til-ende-test bestod mot samme lokale instans:
Auth-sletting, nektet innlogging, produktsletting, eierskapsisolasjon og gjentatt purge.

Første lokale iOS-kjøring fant to feil i migrasjonstestgrunnlagene: de beholdt
`food_logging_drafts` da de ble merket som eldre skjema. Testgrunnlagene ble
rettet uten endring i produksjonsmigrasjonene. Lokal Xcode 27.0 / iOS 26.5
hang under testavslutning; verifiseringen ble derfor flyttet til et rent CI-miljø.

[CI-kjøring 38217326998](https://github.com/Nithusan2002/MatLogg/actions/runs/38217326998)
på testcommit `1908c67` med Xcode 26.2 er grønn: alle 380 enhetstester i 46
suiter, fire UI-tester, 101 databasekontroller, kontosletting ende-til-ende og
19 Deno-tester bestod.
Dekningsartifactene ble lastet opp og iOS-rapporten lest tilbake.
App-targetet har 14 060 av 43 164 kjørbare linjer dekket. Gruppen Services +
ViewModels er definert som filer under disse to mappene: 9 765 av 11 861
linjer. Dette er en avgrenset gruppe, ikke en prosent for alle typer
kjernelogikk. Enhetstestene gir lav dekning av SwiftUI-visninger, som inngår i
app-targetets total. UI-testresultatene holdes separat fra denne baseline.

UI-kjøringene avdekket to faktiske feil: en gammel loggbekreftelse i app-skallet
kunne dekke slettingskvitteringens Angre, og appen krasjet ved redigeringslagring
med `EXC_BAD_ACCESS` i callbacken som overførte valgfri `PortionSelection`.
Tidligere loggbekreftelser lukkes nå når valgmodus starter. Redigeringen bruker
én uforanderlig `LogEditRequest` og en eksplisitt `@MainActor`-callback på begge
inngangene. Mengde, måltid og historisk porsjon overføres videre til samme
ViewModel/repository; lagring, synkformat og næringsberegning endres ikke.
UI-testen trykker Angre straks, kontrollerer opprinnelig antall og nye ID-er
etter gjenoppretting, og ruller fram rader før de undersøkes. Kontrollen av
samme logg-ID, dato og valgt måltid etter redigering og omstart beholdes.

Workflowen kjører enhetstester/dekning (`iOS auth and sync gate`) og de åtte
UI-smoke-testene (`iOS UI smoke`) i uavhengige jobber. Hver jobb oppretter egen
QA-simulator og har 30 minutters tidsramme. UI-jobben bruker `xcodebuild test`
med eget bygg. Den lange måltidstesten er delt mellom logging/redigering og
redigering/omstart med eksisterende syntetisk demohistorikk. Begge inngår i CI;
kontroll av samme logg-ID, dato og lagret måltid etter omstart beholdes.
Tidsgrensene per test er uendret. Dette hindrer at
bygg og enhetstester bruker opp UI-testenes jobbgrense. Oppdelingen er innført
etter at PR #9 traff den tidligere felles jobbgrensen; tidligere grønne
kjøringer verifiserer ikke den nye jobboppdelingen.
CI oppretter en egen iPhone 16 Pro via `scripts/create-qa-simulator.sh` fra
nyeste tilgjengelige iOS-runtime som støttes av valgt SDK, og bruker dens ID.
Dette erstatter antakelsen om hvilke simulatornavn runneren har ferdig opprettet.
CI-verifiseringen gjelder testgrenen, og omfatter ikke øvrige lokale
arbeidsendringer som ikke er med i dens commit.
Måleskriptene er syntakskontrollert med `bash -n`, og egen diff med
`git diff --check`. Simulatorhjelperens kommandoargumenter ble også kontrollert
med erstatninger ved CLI-grensen: kontrollen fanget en feil før retting og
returnerte bare simulator-ID etter retting. Ingen arkitekturavvik er innført:
presentasjonstilstand håndteres i UI, redigeringsstate og input i ViewModel,
og eksisterende repository-/transaksjonsgrenser er bevart.

Supabase-transport og varig retry (2026-10-12):

Verifisert på commit `b8d9273` i [grønn CI-kjøring](https://github.com/Nithusan2002/MatLogg/actions/runs/38223522816):
392 iOS-enhetstester i 48 suites, alle fire UI-tester og serverjobben bestod.
Ny linjedekning med samme målemetode:

| Filomfang | Linjer | Dekning |
| --- | --- | --- |
| Hele iOS-app-targetet | 14 193 / 43 168 | 32,88 % |
| `Services/` + `ViewModels/` | 9 898 / 11 865 | 83,42 % |
| `SupabaseService.swift` | 84 / 190 | 44,21 % |
| `SyncEngine.swift` | 153 / 183 | 83,61 % |
| `LocalStore.swift` | 2 718 / 3 085 | 88,10 % |

Dette erstatter iOS-tallene fra baseline ovenfor for den testede committen.
Deno-modulenes måleomfang er uendret; HTTP-integrasjonstesten måles ikke med Deno-dekning.
Lokal `xcodebuild build-for-testing` for iOS Simulator, shell-syntakskontroll,
Python-kompilering og `git diff --check` bestod også.

- `SupabaseTransportTests` bruker den ekte Swift-SDK-en med injisert URLSession
  og isolert HTTP-stub. Den kontrollerer wire-format/base64, batch-/payloadgrenser,
  delvise svar, 401/503/429/502, relay-feil, timeout og ugyldige suksessvar.
- `SupabaseQueueIntegrationTests` kobler transporten til `SyncEngine`,
  `DatabaseService` og en faktisk SQLite-fil. Den kontrollerer offline-lagring,
  delvis ACK, vedvarende backoff, omstart, in-flight-gjenoppretting og ny levering
  med samme event-ID/payload uten tap av lokale logger. Retry gjøres klar eksplisitt
  i testen; dette er ingen måling av automatisk ventetid.
- `bash supabase/tests/run-sync-http-e2e.sh <disponibel-lokal-workdir>` tester
  ekte lokal Auth → Edge Function → PostgreSQL/RLS. Den kontrollerer manglende,
  ugyldig og utløpt token, deaktivert synk, metode/JSON/envelope-validering,
  delvis batch, ukjent schema, replay etter antatt tapt ACK, eierskap og 51-eventsgrensen.
  Kun loopback godtas. Testen oppretter syntetiske brukere, gjenoppretter
  `sync_enabled` og sletter testbrukerne etterpå. Bruk kun disponibelt QA-prosjekt.
  Kontrollen inngår i Supabase CI og bestod også lokalt på port 56321.

`SupabaseService` kan nå få SDK-klienten injisert. Produksjonsinitializer,
auth-oppsett, wire-kontrakt og domenelagring er uendret. Ingen arkitekturavvik:
IO-grensen er injiserbar, og eksisterende repository-/transaksjonsgrenser beholdes.

Samlet iOS → lokal Supabase (2026-10-12):

`LiveSupabaseSyncTests` og `scripts/run-live-sync-e2e.py` bestod med to separate
iOS-testprosesser på Xcode 27.0 / iOS 26.5. Hver prosess kjørte nøyaktig én test;
helperen avviser en grønn kjøring med null utførte tester.

Første prosess logger et syntetisk produkt og en matlogg lokalt før opplasting,
og kontrollerer at serveren ennå ikke har loggen. Den bruker ekte Supabase Auth,
Swift-SDK, Edge Function og PostgreSQL. En testadapter holder det mottatte ACK-et
ved transportgrensen, slik at SyncEngine ikke får lagre det lokalt. Køen står
som in-flight når testverten avsluttes. Andre prosess krever en ny prosess-ID,
åpner samme SQLite-fil, kontrollerer identiske event-ID-er/payloads og leverer
på nytt gjennom SyncEngine. Resultatet er én matlogg og to inbox-rader (produkt
og logg) på serveren, bevart mengde/enhet/kcal og ingen ubekreftede lokale events.
Dette tester kontrollert prosessavslutning ved ACK-grensen, ikke fysisk nettutfall
eller vilkårlig krasj. Nedlasting og flerenhetskonflikter inngår ikke.

Testene er deaktivert i vanlig enhetstestkjøring. Helperen injiserer runtime-oppsett
via en midlertidig xctestrun-fil som slettes etterpå. Den godtar bare loopback og
QA-prosjekt-ID `matlogg-coverage-qa` eller `matlogg-live-sync-qa`, oppretter en syntetisk
bruker og rydder egne serverdata/bruker og gjenoppretter serverflagget også ved feil.
Den vanlige klientens produksjonsflagg endres ikke. Start kun en disponibel QA-database.

```bash
xcodebuild build-for-testing -project MatLogg.xcodeproj -scheme MatLogg \
  -destination 'platform=iOS Simulator,id=<QA-ID>' CODE_SIGNING_ALLOWED=NO
python3 scripts/run-live-sync-e2e.py \
  --workdir <disponibel-lokal-QA-workdir> \
  --xctestrun '<DerivedData/MatLogg-.../Build/Products/MatLogg_...xctestrun>' \
  --simulator <QA-ID>
```

Suksessrapport og begge xcresult-bundler ligger lokalt under
`build/coverage/live-sync.gx2lk_a4/`. Denne kjøringen gjelder lokal arbeidskopi;
den er ikke kjørt i GitHub CI. CI har separate iOS-/serverjobber og mangler den
samlede testens lokale Docker-backend. Ingen produksjonskode, kontrakt eller
arkitekturgrenser er endret i denne runden; kun testkode, testhelper og dokumentasjon.

Midlertidige RPC-feil og automatisk retry (2026-10-12):

HTTP-handleren ligger nå i `_shared/sync-handler.ts` med en injiserbar RPC-grense;
`sync-events/index.ts` kobler fortsatt til de samme ekte auth-/Supabase-klientene.
Deno-testene fremprovoserer returnerte RPC-feil fra `is_sync_enabled`,
`consume_sync_quota_v1` og `apply_sync_event_v1`. De kontrollerer 500 før
apply ved config/quota-feil, delvis 201/`SERVER_ERROR` ved apply-feil og vellykket
ny levering med samme event-ID når feilen fjernes. Dette er feilinjeksjon ved
RPC-grensen, ikke faktiske driftsavbrudd i PostgreSQL.

`AutomaticSyncRetryTests` kobler ekte Supabase Swift-SDK, HTTP-stub, SyncEngine
og SQLite. Tre feilforløp bruker vanlig timer og Backoff (10–15 sekunder),
uten manuell retry, endring av køen eller akselerert klokke. De kontrollerer
utsatt retry, samme event-ID/payload, bevart lokal logg, ACK etter gjenopprettet
HTTP-svar og vedvarende ferdig kø etter gjenåpning.

Verifisert lokalt: 3 nye Deno-handler-tester, 13 synkkontrakttester, Deno check/lint,
10 iOS-tester i transport-/retry-suitene (inkludert tre retry-cases, totalt 44,67 s)
3 SQLite-/transport-integrasjonstester og HTTP-regresjon mot ekte disponibel Supabase. Resultatbundle:
`build/coverage/automatic-retry.xcresult`. Ingen API-kontrakt, autorisering,
produksjonsflagg eller databasemigrasjon er endret. Avhengigheter injiseres ved
IO-grensen; local-first-transaksjoner og eierkontroll beholdes uten arkitekturavvik.

Gjenværende oppfølging:

1. Legacy-integrasjonstester vurderes separat så lenge cutover trenger dem.
   Øk ikke legacy-dekningen bare for å forbedre et samlet prosenttall.

Risikospesifikasjonens mål om over 60 % kjernelogikk kan først brukes som gate
når filomfang og målemetode er definert. Kritiske feilscenarioer skal være
testet uansett prosent. Produksjonssynk holdes fortsatt deaktivert.

## Forutsetninger

- Xcode med en kompatibel iOS-simulator
- Node.js og npm for Supabase CLI og legacy-backend
- Docker når tester krever lokal Supabase/PostgreSQL
- backend-avhengigheter installert med `npm install` i `backend/`

## iOS

### Release-størrelse

Kjør `bash scripts/measure-app-size.sh` for et lokalt, signert Release-arkiv
og eksport med alle enhetsvarianter. Krever lokal Apple Development-identitet
og gyldig provisioningprofil. Ingen opplasting utføres.

Resultater lagres under ignorert `build/app-size/`: `bundle-size.json` viser
arkivets ukomprimerte appfiler, `build-context.txt` viser commit, lokale endringer
og Xcode-versjon, og `export/App Thinning Size Report.txt` viser komprimerte og
ukomprimerte enhetsvarianter. Eksporten bruker development-signering; endelig
App Store-størrelse må bekreftes i App Store Connect. Sammenlign samme variant,
Xcode-versjon og eksportmetode ved senere målinger. Skriptet kan også få en
egen outputmappe som første argument; bruk en ny mappe for hver kjøring.

Baseline 2026-10-01: Xcode 27.0 (27A266a), commit `dd4503c` med lokale
arbeidsendringer. Signert Release-arkiv: 8 767 696 byte totalt, hvorav kjørbar
kode 6 385 312 byte, `Assets.car` 1 852 472 byte og matvaretabell 480 672 byte.
Universal development-eksport: 4,4 MB komprimert / 8,8 MB ukomprimert.
iPhone- og iPad-variantene: 3,5 MB komprimert / 7,9 MB ukomprimert.
Rårapporter og eksakt arbeidskontekst finnes lokalt i
`build/app-size/baseline-2026-10-01-verified/`; arkiver og signerte eksportfiler
skal ikke sjekkes inn i Git. Dette er en størrelsesreferanse, ikke en releasegodkjenning.

List schemes og tilgjengelige simulatorer:

```bash
xcodebuild -list -project MatLogg.xcodeproj
xcrun simctl list devices available
```

Bygg appen uten signering:

```bash
xcodebuild build \
  -project MatLogg.xcodeproj \
  -scheme MatLogg \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

Kjør enhets- og integrasjonstestene med navnet på en installert simulator:

```bash
xcodebuild test \
  -project MatLogg.xcodeproj \
  -scheme MatLogg \
  -destination 'platform=iOS Simulator,name=<simulatornavn>' \
  CODE_SIGNING_ALLOWED=NO
```

Eksisterende iOS-tester dekker blant annet:

- stabil fanerekkefølge og canonical måltidsverdier
- kalorimål og grenseverdier
- ViewModel→repository ved logging og sletting
- opprettelse av synkhendelser
- reset av in-flight-hendelser og retry/backoff

`DailyGoalsTests` dekker presis bevaring av mål, feltvalidering, avbryt,
lagringsfeil/retry, gjentatte lagretrykk, bakoverkompatibel dekoding, forslag og
gjenåpning av lokal database med tilhørende synkhendelse. `DailyGoalsUITests`
dekker målredigering med omstart, ugyldig input, avbryt, eksplisitt bruk av
forslag, eldre visningspreferanser og svært stor tekst. Øvrige kritiske
brukerflyter trenger fortsatt
utvidet UI-dekning før release.

Målrettet kjøring for daglige mål (legg til en installert simulator):

```bash
xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg \
  -destination 'platform=iOS Simulator,name=<simulatornavn>' \
  -only-testing:MatLoggTests/DailyGoalsTests \
  -only-testing:MatLoggUITests/DailyGoalsUITests \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

### Første logging

For manuell kontroll på iPhone, velg **Onboarding QA** og telefonen i Xcode
og trykk ⌘R. Schemet installerer **Spor Mat Onboarding QA** med separat
bundle-ID, datacontainer og nøkkelring. Det bruker en syntetisk
kontokonfigurasjon og registrerer ingen innloggingslenker. En fersk
QA-installasjon starter i introen. For å gjenta første oppstart etter
fullført onboarding kan du slette QA-appen og kjøre schemet igjen.

Kjør på en dedikert QA-simulator. UI-testene overstyrer lokal profiloppslag
ved første launch for å opprette en ny testprofil; ved gjenåpning fjernes
overstyringen og den lagrede profilen brukes. De sletter ikke domeneinnhold.

```bash
xcodebuild test -project MatLogg.xcodeproj -scheme 'Onboarding QA' \
  -destination 'platform=iOS Simulator,name=<QA-simulator>' \
  -derivedDataPath /tmp/MatLoggFirstLogQA \
  -only-testing:MatLoggTests/AuthViewModelTests \
  -only-testing:MatLoggUITests/MatLoggUITests/testFirstLoggingWithoutAccountAndRelaunch \
  -only-testing:MatLoggUITests/MatLoggUITests/testOnboardingReturnsUntilHomeIsChosen \
  -only-testing:MatLoggUITests/MatLoggUITests/testOpeningSearchCompletesOnboardingWithoutLogging \
  -only-testing:MatLoggUITests/MatLoggUITests/testOnboardingOpensRegularSearchWithLargeText \
  -only-testing:MatLoggUITests/MatLoggUITests/testOnboardingActionsReachableInLandscapeAtLargestText \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

Testene dekker direkte valg av Søk og Hjem fra introen, fullføring før første
logg, lokal logging med Angre og tilgjengelighet med stor tekst.

#### Én introskjerm – fysisk QA 30. november 2026

Kandidat: `01b876c` med lokale endringer (SHA-256 av
`git diff --binary -- MatLogg MatLoggTests MatLoggUITests MatLogg.xcodeproj`:
`9d97c291708c6521e04f029a6cfcd8afb701832f6f0c81cfd89bcb6d7967aa7c`).
Xcode 27.2, iPhone 17 / iOS 27.3, syntetisk Debug-konfigurasjon med separat
app-ID og egne testbundle-ID-er.

- Første logging med Angre og omstart, direkte til Hjem etter avbrutt flyt,
  retur fra innlogging, stor tekst og ViewModel-overgangen bestod (5/5).
  Resultat under `/tmp/MatLoggOnboardingPhoneQA/Logs/Test/`.
- Begge handlingene var tilgjengelige med største tekststørrelse i liggende
  visning, og «Gå til Hjem» åpnet Hjem (1/1).
  Resultat: `/tmp/MatLoggSingleIntroLandscape.xcresult`.
- Automatisert VoiceOver bekreftet opplesing av begge handlingene i riktig
  rekkefølge (1/1). Resultat: `/tmp/MatLoggSingleIntroVoiceOver.xcresult`.
  Manuell VoiceOver og full visuell inspeksjon i liggende visning gjenstår.
- `Onboarding QA` bestod `build-for-testing` mot generisk iOS Simulator.
  Logg: `/tmp/MatLoggSingleIntroScheme-final.log`.
Sesjonstestene dekker også mislykket gjenoppretting av kjent konto, bevart
lokal profil ved innloggingsfeil og valgfri innlogging før første logging.

#### Oppdatert intro og måloppsett – fysisk QA 30. november 2026

På iPhone 17 bestod begge inngangene fra introen og kontrollen av at et forslag
må velges eksplisitt, med `Onboarding QA` på `c5a6c45`. Med lokale endringer
bare i UI-testen bestod også inntasting og draing av alder, gjenåpning av
forslagsarket og eksplisitt lagring av manuelle mål. Resultater ligger i
`/tmp/MatLoggOnboardingPhysical.AosnUH/`, `/tmp/MatLoggOnboardingPhysicalRetry.AjCIS3/`
og `/tmp/MatLoggOnboardingPhysicalSave.qaj893/`. Visuell kontroll av
dagskortet og hvor jevnt linjalene beveger seg, gjenstår.

## Supabase

Fra repo-roten:

```bash
npm ci
npm run supabase:start
npm run supabase:reset
npm run supabase:lint
npm run supabase:test
npm run functions:test
```

`.github/workflows/supabase-ci.yml` kjører database-reset, lint, pgTAP,
Deno check/lint/test og målrettet iOS-bygg/test. pgTAP dekker blant annet RLS,
grants, `auth.uid()`, kryssbrukerangrep, slettet profil og purge.

## Legacy-backend under cutover

Fra `backend/`:

```bash
npm install
npm run build
npm test
```

Pull requests som berører `backend/` kjører også `.github/workflows/backend-ci.yml`:
låst installasjon, Prisma-generering, build, enhets-/kontrakttester, migrasjoner
og alle PostgreSQL-integrasjonstestene, kritisk dependency-audit og bygging av
produksjonscontaineren.

Gjeldende `npm test` kjører kontrakttesten i
`backend/test/sync-contract.test.ts`. Den validerer schema-versjon,
batch-/payloadgrenser, event-typer og utvalgte payload-skjemaer.

Ved endringer i Prisma-skjemaet:

```bash
npm run prisma:generate
npm run prisma:migrate
```

Migrasjoner skal valideres mot en ikke-produksjonsdatabase. Ikke test
destruktive migrasjoner mot eneste kopi av data.

## Manuell kontroll per endringstype

### UI og brukerflyt

- normal-, loading-, tom-, offline-, feil- og deaktivert tilstand
- Dynamic Type, VoiceOver, kontrast og touchflater
- tastatur, modalpresentasjon og tilbake-navigasjon
- næringsverdier samsvarer mellom synlig UI og tilgjengelighetstre
- raske kontekstskifter (for eksempel dato eller søk) der svar kan komme ute av
  rekkefølge; bare resultatet for siste valgte kontekst skal publiseres
- profiler hyppige flyter med SwiftUI Instruments ved ytelsesrelevante endringer:
  søk mens det skrives, mengdeinntasting, fanebytte og lange lister
- kontroller at `body` ikke utløser repository-/SQLite-kall, og at lister bruker
  batchlastede presentasjonsdata fremfor N+1-oppslag
- kontroller stabile `ForEach`-ID-er med duplikater, innsetting, sletting og
  omorganisering; bruk ikke `.id()` som generell kur mot re-rendering
- kontroller at hurtig lokal state bare invalidiserer den relevante delvisningen
  når skjermen også inneholder diagrammer, bilder eller store lister

### Ernæring og mål

- råverdi, enhet, porsjonsgrunnlag og kilde bevares
- manglende verdier blir ikke gjettet
- avrunding skjer bare ved visning der kontrakten tillater det
- ekstreme input og ikke-stigmatiserende tekst kontrolleres

### Local-first og synk

- brukerhandlingen lykkes uten nett
- domenedata og event skrives atomisk
- offline→online sender ventende hendelser
- timeout og prosessavbrudd mister ikke eventet
- samme `eventId` kan leveres flere ganger uten dobbel domeneskriving
- ukjent type/schema og delvis batch-feil håndteres eksplisitt
- to enheter og klokkeavvik følger dokumentert konfliktstrategi

### Backend, auth og personvern

- ugyldig input gir stabil, maskinlesbar feil
- identitet kommer fra verifisert token, ikke klientens `userId`
- bruker kan ikke lese, endre eller slette en annen brukers data
- tokens, persondata og produksjonsdata finnes ikke i logger eller fixtures
- sletting og eksport samsvarer med brukergrensesnitt og juridisk tekst
- ugyldige base-URL-er og annen runtime-konfigurasjon gir typede feil uten
  force unwrap eller prosesskrasj

## Krav før synk aktiveres

`FeatureFlags.backendSyncEnabled` skal forbli `false` til følgende er grønt:

- iOS bygger og relevante tester består
- backend bygger og kontrakttester består
- ende-til-ende-test mot PostgreSQL består
- retry, duplikatlevering og delvis feil er testet
- eierskap og autentisering er testet
- klient/server-kompatibilitet og utrullekkefølge er vurdert
- observability og en trygg rollback er definert

## Rapportering

Ved kodeendringer skal ferdigrapporten oppgi:

- kommandoer og testmiljø
- hva som bestod eller feilet
- hva som ikke ble testet
- gjenværende risiko
- go/no-go når endringen gjelder pilot eller release


### Strekkodecache og katalogoppdatering

Målrettet kontroll (velg en installert simulator):

```bash
xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg \
  -destination 'platform=iOS Simulator,name=<simulatornavn>' \
  -only-testing:MatLoggTests/ProductSearchTests \
  -only-testing:MatLoggTests/BarcodeCatalogStorageTests \
  -only-testing:MatLoggUITests/MatLoggUITests/testSearchTabSupportsLocalSearchAndProductOpening \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

Testene dekker ferskhetsgrensen, automatisk retry-pause, manuell oppdatering,
delte forespørsler, `Retry-After`, separate feiltilstander, forkasting av gamle
skanneresultater, endret måleenhet og beskyttelse av private varer/historiske
loggverdier. API-tester bruker syntetiske svar, ikke live leverandørdata.
Fysisk skanning, VoiceOver og faktisk varedekning kontrolleres før pilot.

### Måltidsrommet

Målrettet verifisering: `MatLoggTests/LogViewModelTests` dekker måltidstotaler,
separate søketreff, datoer, redigering og sletting/angre.
`MatLoggUITests/MatLoggUITests/testMealRoomOpensMealAndKeepsSelectionAcrossDates`
dekker inngang fra Hjem, måltidsvalg og datobytte med stor tekst.
`MatLoggUITests/MatLoggUITests/testMealRoomLogsAndEditsFoodForSelectedPastDay`
dekker registrering på tidligere dato og flytting til et annet måltid.
Begge UI-testene lagrer skjermbilder i testresultatet.

### Navigasjonsforenkling

`QuickLogTests` dekker lokal henting av gjenloggingsgrunnlag uten katalog-
eller nettsøk, retry og forkasting av et profilsvar etter reset. Testene dekker
også lokal manuell produktlagring, mengdevalg etter at skjemaet er lukket,
og forkasting av ventende produktvalg ved profilreset.
`testQuickLogManualOpensDirectlyAndCancelReturnsToQuickMenu` dekker direkte
åpning uten søkeskjerm, avbryt til hurtigmenyen og bevart dato.
`testDailyLogIsDirectAndSavedMealsRemainDiscoverable` dekker direkte dagslogg
uten filter, bytte mellom gjenbrukslistene og bibliotekinngangen fra bunnmenyen.
`testQuickLogManualRegistrationAndDirectHomeEditingKeepPastDate` dekker
manuell produktregistrering fra Loggfør, logging på tidligere dato og direkte
redigering fra Hjem med kontroll av flytting til Lunsj.
Testene bruker egne kontroll-ID-er slik at favoritt- og lagreknapper ikke
forveksles. Fysisk skanning og VoiceOver kontrolleres før pilot.

### Loggfør igjen i hurtigmenyen

`RepeatFoodTests` dekker profilfiltrering, framtidige registreringer, stabil
sortering, eksakt g/ml, gjeldende næringsdata, porsjonssnapshot og kontroll ved
endret grunnlag. Testene dekker også atomisk rollback ved hendelsesfeil,
retry, raske dobbelttrykk, kontekst-/profilbytte og Angre med eksakt logg-ID.
`RepeatFoodUITests/testRepeatPortionAndUndoKeepsOriginalLog` kontrollerer
kompakte nylige varer i Søk, synlig mengde/destinasjon i Loggfør-menyen,
direkte gjenlogging og bevart original etter Angre
med største tilgjengelighetstekst.

Målrettet kjøring: `xcodebuild test` med scheme `MatLogg`, en egen QA-simulator,
`-only-testing:MatLoggTests/RepeatFoodTests`,
`-only-testing:MatLoggTests/FoodSearchTests`,
`-only-testing:MatLoggTests/QuickLogTests`,
`-only-testing:MatLoggTests/LogViewModelTests` og
`-only-testing:MatLoggUITests/RepeatFoodUITests`.

### Porsjonslogging

`PortionLoggingTests` og `PortionImportTests` dekker antall/desimaler, nøyaktig
omregning, enhetsbytte, inkompatible og eldre heuristiske porsjoner, cache-ID-er,
historisk snapshot, JSON-bakoverkompatibilitet, atomisk rollback/retry, angre,
kopiering, måltidsgjenbruk, lagrede måltider, sist brukt og eksport.
`PortionLoggingUITests` logger to brød, gjenåpner appen og redigerer til tre med
stor tekst. Det syntetiske produktet aktiveres bare i Debug med `--portion-qa`.

Målrettet iOS-kjøring, med en installert QA-simulator:

```sh
xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg \
  -destination 'platform=iOS Simulator,name=<QA-simulator>' \
  -only-testing:MatLoggTests/PortionLoggingTests \
  -only-testing:MatLoggTests/PortionImportTests \
  -only-testing:MatLoggTests/ProductSearchTests \
  -only-testing:MatLoggTests/LogViewModelTests \
  -only-testing:MatLoggTests/MealReuseTests \
  -only-testing:MatLoggTests/SavedMealsTests \
  -only-testing:MatLoggTests/SavedMealStorageTests \
  -only-testing:MatLoggUITests/PortionLoggingUITests \
  -only-testing:MatLoggUITests/MatLoggUITests/testMealRoomLogsAndEditsFoodForSelectedPastDay \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

Backend: `functions:test` og `supabase:test` dekker porsjonssnapshot, UTF-8,
legacy/null-semantikk, logg og måltid, eierskap, retry og rollback.
Bruk en separat lokal testdatabase for migrasjonsreset; ikke reset utviklerens
eller staging-/produksjonsdata. Migrasjon og Edge Function må være på plass
før klienten sender det nye valgfrie v1-feltet. Produksjonssynk forblir av.

### Tidsmåling med Instruments

`PerformanceSignposts` sender intervaller også i optimaliserte Release/Profile-
bygg. Bruk Product → Profile på fysisk enhet, velg Time Profiler og legg til
os_signpost-instrumentet. Filtrer på subsystem `com.nithusan.MatLogg` og
kategori `Performance`. Intervallene inneholder bare statiske kodenavn.

- `Database.Total` / `Database.Execute`: total ventetid og utførelse på IO-køen.
  Metadata `operation` identifiserer repository-kallet. Differansen inkluderer
  køventing og gjenopptakelse av den ventende tasken.
  `Database.QueueWait` måler fra innsending til IO-closure-en starter;
  `Database.ResumeWait` måler fra rett før continuation.resume til tasken
  fortsetter etter await, også ved feil. ResumeWait inkluderer selve resume-
  kallet og executor-planlegging; det beviser ikke alene at MainActor blokkeres.
  Bruk metadata `operation=latestGoal(userId:)` for å undersøke målhenting.
- `Store.Summaries.*`, `Store.Products.*` og `Store.Transaction.*`: indre SQL/
  dekoding, aggregering og transaksjon, adskilt fra total tid med køventing.
  Transaksjonsintervallet inkluderer commit eller rollback.
- `Home.*` og `Log.*`: lasting av hjemoversikt og lokal matlogging. Oversikten
  kan oppdateres i en separat task etter logging; disse intervallene skal derfor
  undersøkes sammen, ikke summeres som én sekvens.
- `Search.FirstLocal`, `Search.Load`, `Search.ResultsToState`, `Search.Index`:
  første lokale state, full lasting, task frem til publisering og faktisk
  søkeberegning inne i actor-en. Første lokale state kan publiseres før den
  asynkrone treffberegningen er ferdig.
- `Catalog.*` og `Search.Remote*`: filinnlesing, parsing, projisering,
  sammenslåing, leverandør/cache, faktisk API-kall, filtrering og lokal cache.
  `Store.Open`, `Store.Migrate` og `Store.ResetInFlight` dekker databaseoppstart.

Gjenta kald oppstart, åpning av søk, tastetrykk, matlogging og datobytte.
Sammenlign første og senere kjøringer. Marker samme tidsområde i Time Profiler
for å finne CPU-arbeidet. Signpost-varighet er forløpt tid, inkludert venting;
intervaller kan overlappe og skal ikke summeres ukritisk. Intervallene avsluttes
også ved feil, kansellering og forkastede resultater. Slutten betyr derfor ikke
alltid at data ble publisert, og måler aldri ferdig tegnet skjerm.

Oppstart og UI: `Startup.RestoreContext`, `Startup.Compose`,
`Startup.RestoreSession` og `Startup.LoadHealthProfile` måler koordinering og
oppsett. `Startup.*Changed` og `Startup.ContentAppeared` er enkeltmarkører uten
brukerdata. `UI.AppRootBody`, `UI.RootBody`, `UI.TabBody` og `UI.HomeBody` måler
bare evaluering av view-verdier. De inkluderer ikke underliggende body-kall,
layout eller rendering. Bruk SwiftUI-instrumentet sammen med Time Profiler for
å se view-grafarbeid mellom intervallene og antall gjentatte evalueringer.
`Startup.Compose` dekker initializer-arbeid, men StateObject kan opprette
objektene senere; intervallet dekker derfor ikke hele objektinitialiseringen.

## Kontosletting og lokal opprydding

Målrettede iOS-suiter: `AuthViewModelTests`, `AuthServiceTests` og
`ProfileTests`. Kontroller at xcresult faktisk inneholder kjørte tester;
en vellykket testkommando med null tester er ikke verifisering.
`account_deletion.test.sql`, `account_deletion_access.test.sql` og
`002_sync_security.test.sql` dekker purge,
produkter, rate-limit-rader, alle domenekategorier, eierisolasjon og retry.

`bash supabase/tests/run-account-deletion-e2e.sh <lokalt-supabase-prosjekt>`
setter opp en midlertidig cron-secret og functions-server, kjører HTTP-testen
og rydder egne prosesser/hemmeligheter. Samme kontroll inngår i Supabase CI.

For manuell lokal ende-til-ende-kontroll må Supabase være startet med migrasjonene,
og funksjonene må serves med en lokal `PURGE_CRON_SECRET` i en ignorert eller
midlertidig env-fil. Kjør:

```sh
python3 supabase/tests/account-deletion-e2e.py \
  --workdir <lokalt-supabase-prosjekt> --env-file <lokal-env-fil>
```

Testen godtar bare localhost, leser lokale CLI-nøkler uten å skrive dem ut,
og oppretter/rydder syntetiske kontoer og produkter. Den tester innlogging,
serverbekreftelse, sperret innlogging, umiddelbar lesesperring med gammelt
token, purge, Auth hard-delete og eierisolasjon.
Bruk et isolert lokalt prosjekt: purge behandler alle forfalte kontoer i
testmiljøet. Hosted tester skal avgrenses til staging og syntetiske kontoer;
kontroller at ingen andre kontoer forfaller før en bulk-purge kjøres.

### Registreringsutkast

Målrettet verifisering på en dedikert simulator:

```bash
xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg \
  -destination 'platform=iOS Simulator,name=MatLogg Draft QA' \
  -derivedDataPath /tmp/MatLoggDraftQA \
  -only-testing:MatLoggTests/LoggingDraftTests \
  -only-testing:MatLoggTests/MatLoggTests/schemaVersionSixMigratesAndReopensWithoutDeletingDrafts \
  -only-testing:MatLoggUITests/LoggingDraftUITests \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

Testene bruker syntetiske data. UI-testen bruker debugprofilen på dedikert
simulator og forkaster eventuelt et tidligere utkast der, beholder et
syntetisk produkt og logger én testregistrering. Fysisk systemterminering og
VoiceOver må vurderes separat; UI-testen modellerer prosessavbrudd.

### Skjermbilder til landingssiden

`LandingCaptureUITests/testCaptureLandingScreens` er et eksplisitt opptaksverktøy.
Bruk en dedikert simulator og sett `TEST_RUNNER_MATLOGG_LANDING_CAPTURE=1`
foran `xcodebuild test` med `-only-testing:MatLoggUITests/LandingCaptureUITests`.
Testen tilbakestiller bare demoen og lagrer åtte navngitte `landing-*`-bilder
i xcresult. Utvikling-bildet viser Dag med mat, skritt, vekt og treningsøkter aktivert.
Helse-kortene bruker fiktive demodata i minnet uten systemtilgang. Opptaket bruker
tekststørrelse Medium for å vise alle fire kortene i telefonrammen. Testen logger 60 g havregryn til dagens frokost én gang. Alle bildene tas uten
tastatur. Søkebildet bruker et presist produktsøk; et eget dagbokbilde tas
etter at bekreftelsen har lukket seg automatisk. Opptaket venter på at den
forsvinner, siden den kan utløpe mens forrige skjermbilde tas. Mengdebildet tas ved å åpne produktet igjen med den huskede
mengden på 60 g, uten å fokusere feltet eller logge en ekstra registrering.
Eksporter vedlegg med `xcrun xcresulttool export attachments` og kontroller
bildene visuelt før de erstatter `matlogg-web/public/screenshots/`.

### Historikktreff i matsøk

`FoodSearchTests` dekker tregrensen, presise søkeord, stabil rekkefølge,
deduplisering og tømming ved søke-/profilbytte. `RepeatFoodTests` dekker lokalt
historikkgrunnlag utover seks nylige varer, siste loggføring per produkt,
framtidige registreringer, eierskap, sletting og uendret synkkø ved lesing.
`FoodSearchLoadingTests` kontrollerer bevart lokal/katalog-lastestruktur.
`RepeatFoodUITests/testRepeatPortionAndUndoKeepsOriginalLog` kontrollerer også
«Tidligere logget», unik produktrad og åpning av produktkort med største tekst.
Kjør disse målrettet på en dedikert QA-simulator.

### Flervalg i dagsloggen

Målrettet kontroll: `LogViewModelTests`, `RenderPresentationTests`,
`SavedMealsTests` og `MealBatchStorageTests`. Disse dekker valg per logg-ID,
måltidsgrupper/dato, 50-varegrense, uavhengig batchkvittering, feil og
atomisk sletting/gjenoppretting med synkhendelser.

På en ledig dedikert QA-simulator kjøres også
`MatLoggUITests/testDiarySelectionDeletesAndRestoresWholeBatch` og
`MatLoggUITests/testDiarySelectionSavesOnlyChosenEntryWithLargeText`.
Testene oppretter syntetiske porsjonslogger med `--portion-qa`, kontrollerer
Angre og avbrutt/vellykket måltidslagring, og lagrer skjermbilder. VoiceOver
må fortsatt kontrolleres manuelt; UI-testene verifiserer ikke opplesning.


## Databasekvote og staging-prøve – 2026-10-12

Kodecommit `1edbbeb` måler 14 201 / 43 169 linjer (32,90 %) i hele app-targetet,
og 9 906 / 11 866 (83,48 %) i Services + ViewModels. iOS-enhetstargetet bestod
med 395 registrerte tester i 50 suiter; de to LiveSupabaseSyncTests er eksplisitt
skippet i vanlig CI og har separat lokal verifisering ovenfor. RATE_LIMITED i
et delvis svar prøves igjen etter 60 sekunder med samme event-ID.

`bash scripts/rehearse-staging-migrations.sh` lager en disponibel lokal database
fra de åtte observerte staging-migrasjonene, oppgraderer med manglende migrasjoner,
kontrollerer bevaring av syntetiske næringsverdier og batchteller og kjører pgTAP
og schema-lint. Serverjobben bestod 115 pgTAP-kontroller på ferskt skjema og
115 etter oppgraderingen, Auth-/HTTP-regresjoner og 22 Deno-tester.
Resultater: [CI på den testede kodecommitten](https://github.com/Nithusan2002/MatLogg/actions/runs/38280707469).
Etter brukergodkjenning ble de samme migrasjonene og Edge-koden deployet på
staging. Syntetiske kvote-/replay-/eierskaps-/nødstoppkontroller bestod med
rollback; etterkontrollen bekreftet null testrester og avslått synkflagg.
Utrulling og verifiseringsgrenser finnes i
[production-readiness.md](production-readiness.md#klargjort-staging-oppgradering--2026-10-12).

### Manuell strekkodeinntasting

Målrettede suiter: `ProductBarcodeParserTests` og `ProductSearchTests`.
UI: `MatLoggUITests/testManualBarcodeEntryWithoutCameraValidatesAndCancels`
kontrollerer inngangen med største tekststørrelse, ugyldig kontrollsiffer og
avbryt uten kameratilgang.
`MatLoggUITests/testManualBarcodeFindsLocalDemoProductAndLogs` bruker lokale
demodata for inntasting → produktkort → loggføring. Kjør på egen QA-simulator.
Pause/gjenopptakelse av kameradeteksjon og VoiceOver må også kontrolleres på
fysisk iPhone.

## Tilberedt næringsgrunnlag

Målrettede iOS-suiter: `ProductSearchTests`, `PortionLoggingTests`,
`LoggingDraftTests`, `SavedMealsTests`, `MealReuseTests`, `APIServiceTests`.
Regresjonen `preparedNutritionDoesNotUseDryPackageWeight()` skal avvise varen
uten prepared-fallback og godta tilberedte verdier med fallback, uten tørr
pakkeporsjon. UI-test: `testPreparedProductUsesCookedWeightAndLogs`.
Debug-argumentet `--prepared-nutrition-qa` legger inn en syntetisk lokal vare
med strekkode `1000000000009`, uten behov for ekstern produktforespørsel.
Kontraktstest: `supabase/functions/tests/nutrition_preparation_test.ts`.
Databasetest: `supabase/tests/database/nutrition_preparation.test.sql`;
kjøres bare mot bekreftet lokal/disponibel Supabase.

## Fysisk iPhone – 2026-10-14

Sju kritiske UI-flyter ble verifisert på iPhone 17 med iOS 27.2, bygget med
Xcode 27.0. En ignorert QA-xcconfig ga app og testkjører egne bundle-ID-er og
«MatLogg QA» som appnavn; vanlig installasjon, datacontainer og nøkkelring ble
ikke brukt. Klientens `backendSyncEnabled` forble false.

Første kjøring bestod 1/7 og viste rotasjon til liggende modus. De sju
portrettscenarioene velger nå `.portrait` før appstart. Neste kjøring bestod
5/7: første logging/omstart, måltidsredigering på tidligere dag, batchsletting/
angre, tilberedt næringsgrunnlag og vannlagring/korreksjon.

Fysisk talltastatur viste ikke SwiftUIs keyboard-toolbar i strekkodearket.
Eksisterende «Ferdig» ble flyttet til navigasjonslinjen når feltet har fokus.
Regresjonen bekrefter tilgjengelig knapp, lukket tastatur, uendret input,
kontrollsiffervalidering og avbryt med største tekststørrelse. Det andre
strekkodetreffet viste riktig havregrynprodukt med annen bokstavstørrelse;
testen krever fortsatt samme produktnavn og loggkvittering, men sammenligner
navnet uten hensyn til store/små bokstaver og venter på presentasjonen.
Begge berørte strekkodetester ble kjørt på nytt og bestod (2/2).

Resultatbundler under ignorert `build/physical-qa-20261014/`:
`physical-ui-portrait.xcresult` (5/7 før strekkoderetting) og
`physical-barcode-final.xcresult` (2/2 etter retting). Skjermbilder av tilberedt
grunnlag og strekkodevalidering ble inspisert. Ingen full unit-suite eller ny
dekningsmåling ble kjørt; endringen gjelder fokus/UI og testforutsetninger.
Faktisk kameradeteksjon/pause/gjenopptakelse, VoiceOver, Apple-innlogging og
en Release-/TestFlight-kandidat inngikk ikke i denne kontrollen.

### Supplerende eksport- og kontokontroll – 2026-10-14

På samme fysiske iPhone og med isolert QA-konfigurasjon bestod 22 tester i
`ProfileTests` og `CameraAuthorizationViewModelTests`, samt to UI-tester:
`testLocalStorageInformationInProfile` og
`testPilotAccountOffersAppleWithoutEmailForms`. `xcodebuild test` avsluttet
med `TEST SUCCEEDED`. Resultat: `build/physical-qa-20261014/remaining-gates.xcresult`;
kjørelogg: `build/physical-qa-20261014/remaining-gates.log` (ignorert).

Eksporttestene dekker syntetisk eksportinnhold og eierisolasjon, feil/retry,
profilbytte under eksport og opprydding. UI-kontrollen bekrefter tilgjengelig
eksportknapp og lokal lagringsinformasjon; den åpner ikke delingsarket og
verifiserer ikke faktisk lagring av JSON via Filer. Kontotesten bekrefter
Apple-knapp og fravær av e-posthandlinger, ikke ekte autentisering.

Brukeren valgte å utsette ekte kameraskanning, VoiceOver og Apple-inn-/utlogging
i denne runden. Disse punktene og ende-til-ende-eksport via delingsarket står
fortsatt åpne. Ingen appkode, auth-konfigurasjon eller synkflagg ble endret.
Skills: ios-swiftui og qa-release. Arkitektur: ingen implementeringsendring;
avhengighetsretning, local-first, eierskap og transaksjonsgrenser er uendret.
Resultatet gir ikke samlet pilot-/releasegodkjenning.

### Delbare måltidskort

Målrettede suiter: `MealShareTests`, `SavedMealNutritionPreviewTests` og
`SavedMealDetailTests`. Kontroller justerte mengder, ugyldig grunnlag,
stilpreferanse, feil/retry, profilreset under eksport, bilde uten lesbare data
og 1080 × 1920-eksport av alle stiler med og uten bilde.
`MealShareUITests` bruker demo på en dedikert QA-simulator og kontrollerer
stilvalg, avbryt og største tekststørrelse, med skjermbilder som vedlegg.
VoiceOver og faktisk overføring til en sosial app krever separat fysisk kontroll.

Kontroll 2026-10-18: 13 målrettede enhetstester bestod, og vanlig UI-flyt
bestod med alle tre stilvalg, åpning/lukking av systemdelingsarket og avbryt
uten loggføring. Siste kodeversjon bestod `build-for-testing`. Etter opplåsing
av Mac-en bestod også `testStyleControlsWithLargestText`, med alle tre stilvalg
og avbryt. Testen bruker små rullebevegelser og krever at hele stilvalget ligger
mellom navigasjonslinjen og eksportknappen før trykk. Skjermbilder med største
tekststørrelse ble inspisert. Resultat: `build/meal-share-qa/large-scroll-fix.xcresult`.
VoiceOver og faktisk overføring til en sosial app på fysisk iPhone er ikke kontrollert.

Finpuss av måltidskort 2026-10-18: `MealShareTests` bestod 6 tester, inkludert
12 renderkombinasjoner (tre stiler med stående, liggende, kvadratisk og manglende
bilde) og en pikselkontroll av at Foto beholder lysstyrken mellom tekstområdene.
Eksportbilder med langt navn og uten bilde ble inspisert. Vanlig delingsflyt
bestod på nytt etter at avslutning av systemarket ble koblet eksplisitt til
presentasjonstilstanden. UI-testen krever også at alle stilvalgene er synlige
med minst 12 pt klaring over deleknappen ved vanlig tekststørrelse. Største
tekststørrelse bestod i separat kjøring på samme dedikerte QA-simulator.
Resultater: `build/meal-share-qa/polish-unit.xcresult`, `polish-close.xcresult`
og `polish-large.xcresult` i samme mappe. Skjermbilder er vedlagt resultatene.

Valgfritt næringsinnhold 2026-10-18: `MealShareTests` bestod 7 tester, inkludert
fem parameteriserte tilfeller som bekrefter at endringer i skjulte næringsverdier
ikke påvirker eksportpikslene i noen av de tre stilene. Preferanselagring,
gjenåpning, standardvalg og ugyldig preferansedata er kontrollert. Vanlig UI-flyt
bestod med alle fire brytere, gjenåpning med lagrede valg, eksport uten
næringsverdier og synlig tilpasningsrad over deleknappen uten rulling.
Resultat: `build/meal-share-qa/custom-content-clearance.xcresult`.
Skjermbilder er inspisert. Største tekststørrelse, VoiceOver og fysisk
overføring til sosiale apper ble ikke kjørt på nytt for denne utvidelsen.

Valgfri MatLogg-logo 2026-10-18: Tre målrettede enhetstester bestod for lagring,
bevaring av eldre næringsvalg og eksport i alle tre stiler med og uten bilde.
Eksportbilder uten logo ble inspisert. Resultat:
`build/meal-share-qa/optional-logo-targeted.xcresult`. UI-testen er utvidet med
logobryteren, men ble ikke kjørt på nytt for denne lille utvidelsen.

Direkte lagring i Bilder 2026-10-18: Tre målrettede enhetstester bestod for
avvist tilgang, lagringsfeil/retry, riktige innholdsvalg, overlappende handlinger
og profilreset under ventende tilgang/eksport. `testSaveMealCardToPhotos` bestod
på dedikert QA-simulator med `photos-add` gitt på forhånd. En ny PNG i simulatorens
Bilder-bibliotek ble bekreftet som 1080 × 1920 piksler, og knappene ble visuelt
kontrollert. Resultat: `build/meal-share-qa/save-photos.xcresult`.
Debug- og Release-plist er validert; begrunnelsen finnes også i bygget Debug-app.
En ekstra kjøring etter reset av `photos-add` stoppet i Simulator ved systemdialogen
og ble avbrutt. Førstegangsdialog, native «Lagre bilde» i systemdelingsarket,
VoiceOver og svært stor tekst gjenstår som fysisk kontroll.

For å kjøre lagringsintegrasjonen: start den dedikerte QA-simulatoren og bruk
`xcrun simctl privacy <QA-UUID> grant photos-add com.nithusan.MatLogg` før testen.
Bruk aldri denne testen mot en simulator med personlige data. Avvist tilgang
kontrolleres uten ekte bildebibliotek gjennom den injiserte testdoblingen.

Formatvalg 2026-10-18: `build-for-testing` mot generisk iOS Simulator bestod
for appen og testmålene. Tester er utvidet for lokal formatpreferanse, format
ved lagring/deling, låsing under behandling og 18 eksportkombinasjoner (to
formater, tre stiler, fullt/minimalt innhold og manglende bilde). En kort UI-test
dekker formatbytte og gjenåpning. Den målrettede kjøringen startet ingen tester:
Xcode fant ingen tilgjengelig simulator, og `simctl` svarte ikke på statusforespørsel.
Kjøretidstester og visuell kontroll av begge formater gjenstår. Bygglogg:
`/tmp/matlogg-share-format-build.log`; blokkeringslogg:
`/tmp/matlogg-share-format-tests.log`.

## Utvikling-hub (2026-11-06)

På `codex/utvikling-hub` bestod 24 målrettede Swift Testing-tester i fire suiter
og tre UI-tester på iPhone 16 Pro / iOS 26.5 i den dedikerte simulatoren
`MatLogg Hub QA` (`2C8D196B-DA78-4FEE-8543-1A72C7477AE8`). QA bruker syntetiske
demodata og isolerte midlertidige databaser/UserDefaults-suiter.

```bash
xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg \
  -destination 'platform=iOS Simulator,id=2C8D196B-DA78-4FEE-8543-1A72C7477AE8' \
  -derivedDataPath build/hub-qa \
  -only-testing:MatLoggTests/ProgressHubTests \
  -only-testing:MatLoggTests/LoadingStateTests \
  -only-testing:MatLoggTests/HealthProfileViewModelTests \
  -only-testing:MatLoggTests/RenderPresentationTests \
  -only-testing:MatLoggUITests/ProgressHubUITests \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

Dekker standardoppsett, lagre/avbryt, omstart, gyldig tomt oppsett,
normalisering av innstillinger, profilisolasjon, feil/retry, profiloverføring,
eksport, sletting og reset. Eksisterende lastetester kontrollerer utdaterte
asynkrone svar og lokale ukesdata. UI-testene kontrollerer bryterverdier,
rekkefølge, alle kort skjult, gjenoppretting, stor tekst/mørk modus og
registrering/sletting av en konkret vekt med dato og kg-verdi.

Den første UI-kjøringen avdekket et uklart treffområde for brytere og en
slettetest som etter sletting traff en annen historisk rad med samme vekt.
Bryterne har nå eget treffområde, og slettetesten identifiserer dato og verdi.
Flyttehandlingene stables ved tilgjengelighetsstørrelser. Regresjonskontrollene
bestod etter retting; ingen tester ble svekket.

Den nye arbeidskopien manglet det ignorerte lokale Xcode-skjemaet; eksisterende
skjema ble kopiert inn for verifisering. Testoppstart med feilsøker hang lokalt;
sluttkjøringen brukte et lokalt skjema uten feilsøker. Ingen av disse lokale
oppsettsendringene inngår i produktkoden. Ingen backend-/synkkontrakter er endret,
og full testpakke eller produksjonsutrulling er ikke kjørt. Manuell VoiceOver-
gjennomgang og fysisk iPhone er ikke verifisert i denne leveransen.

Arkitekturgjennomgang: nye visningsvalg går gjennom feature-ViewModel og injisert
repository ved app-roten. Profilbytte tømmer hub- og helsestate. Eksisterende
transaksjoner for mat/vekt og deaktivert opplasting beholdes. Ingen kjente
arkitekturavvik. `git diff --check` bestod.

Resultatpakken er `build/hub-qa/Logs/Test/Test-MatLogg-2026.11.06_14-35-21-+0100.xcresult`
med 27 beståtte, null feilede og null hoppede tester (`TEST SUCCEEDED`).
Skjermbilder i `artifacts/utvikling-hub/` viser normalvisning, vekt først,
tom oversikt og tilpasning med største tekststørrelse. Bildene ble inspisert.
Kjøringen registrerte fortsatt én SwiftUI-advarsel om ugyldig rammestørrelse
under vektflyten. Testene bestod, men opprinnelsen er ikke lokalisert; dette
står som et verifiseringshull før eventuell release.

## Apple Helse – dagens skritt (2026-11-06)

Sluttkjøringen bestod med **30 målrettede tester**: ti `StepCountTests`, åtte
`ProgressHubTests`, seks `LoadingStateTests` og seks UI-tester i
`HealthStepsUITests`/`ProgressHubUITests`. iPhone 16 Pro / iOS 26.5 i dedikert
MatLogg Hub QA. Resultat: `TEST SUCCEEDED`, ingen feilede eller hoppede tester.

```bash
xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg \
  -destination 'platform=iOS Simulator,id=2C8D196B-DA78-4FEE-8543-1A72C7477AE8' \
  -derivedDataPath build/hub-qa \
  -only-testing:MatLoggTests/StepCountTests \
  -only-testing:MatLoggTests/ProgressHubTests \
  -only-testing:MatLoggTests/LoadingStateTests \
  -only-testing:MatLoggUITests/HealthStepsUITests \
  -only-testing:MatLoggUITests/ProgressHubUITests \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

Resultatpakke:
`build/hub-qa/Logs/Test/Test-MatLogg-2026.11.06_15-58-21-+0100.xcresult`.
`plutil -lint` for prosjekt/entitlements og `git diff --check` bestod. Generert
Debug-Info.plist ble kontrollert for norsk `NSHealthShareUsageDescription`;
begge konfigurasjoner har formålsteksten og targetet har HealthKit-capability.

Verifisert: ingen lesing/forespørsel før eksplisitt tilkobling, ekte null kontra
manglende data, lesefeil/retry uten gamle tall, dagens hentetid, sene svar etter
profilbytte/frakobling/skjuling, bakgrunn/suspendering, ikke-overlappende
publisering ved samtidige oppdateringer og tilbakekomst fra tilgangsforespørsel.
Tilkoblingsvalgets profilisolasjon, omstart, eksport, overføring og sletting er
kontrollert mot isolert lokal database og UserDefaults-suite. Eksisterende
hub-, uke- og vektflyter bestod fortsatt.

UI bruker eksplisitt DEBUG-fixture `--steps-qa` (eventuelt
`--steps-qa-no-data`), med «QA – eksempeldata» på visningen. Ingen ekte Helse-
data eller systemtillatelser inngår i disse testene. Vanlig demomodus uten QA-
flagget er verifisert uten tilbud om ekte Helse-tilkobling. Skjermbilder med
skritt og stor tekst er inspisert og lagret i `artifacts/utvikling-hub/`.
Den første talltesten ble korrigert for norsk tusenskille, med samme forventede
antall og enhet. Ingen produksjonslogikk ble endret for å få den testen grønn.

Arkitektur: feature-ViewModel går gjennom injiserte repositories, HealthKit-
spørringen er asynkron, og bare en lokal visnings-/tilkoblingspreferanse skrives.
Skrittall kommer ikke inn i SQLite, synkkø, målberegning eller eksport. Ingen
nye backendkontrakter, migrasjoner, eksterne mottakere eller arkitekturavvik.
Personvern-/databrukstekster er oppdatert lokalt; ingen publisering er utført.

**Før release:** verifiser signert HealthKit-entitlement og native forespørsel
på fysisk iPhone, at bare Skritt forespørres som lesetype og ingen skrivetyper,
og sammenlign dagens tall med Helse. Prøv avslag, tilbaketrekking i Helse,
frakobling, døgn-/tidssoneskifte og VoiceOver på enheten. Simulatorens fixtures
beviser ikke native autorisasjon, HealthKit-kildesummering eller signering.
Den tidligere registrerte SwiftUI-advarselen om ugyldig rammestørrelse finnes
fortsatt i vektregistreringstesten; ingen nye runtime-advarsler ble registrert
for skritt-testene. Dette er ikke en produksjonsgodkjenning.

## Kompakt Utvikling etter visuell referanse (2026-11-06)

Det faktiske UI-et er sammenlignet med brukerens valgte prototype. Ny
skjermtest kontrollerer at næringskortet er under en halv skjerm høyt, at
Aktivitet/Vekt ligger på samme rad i riktig rekkefølge og er tilgjengelige,
og at Dag/Uke/Måned, pilnavigasjon og detaljvisning fungerer. Skjermbildet
`artifacts/utvikling-hub/kompakt-prototype-faktisk-app.png` er fra appen med
syntetiske data og er inspisert visuelt; ingen nye genererte mockuper er brukt.

Verifisert i avgrensede kjøringer på MatLogg Hub QA / iOS 26.5:

- Første berørte kontroll: 31 enhetstester og sju UI-tester bestod. Resultat:
  `Test-MatLogg-2026.11.06_19-51-57-+0100.xcresult` i `build/hub-qa/Logs/Test/`.
- Periode-/preferansekontroll etter v2-normalisering og aksejustering: 16
  enhetstester og prototype-skjermtesten bestod, ingen runtime-advarsler.
  Resultat: `Test-MatLogg-2026.11.06_20-04-22-+0100.xcresult`.
- Siste navigasjonskontroll: 17 enhetstester (`ProgressPeriodTests` og
  `StepCountTests`) samt tre UI-tester for prototype/periode, vektregistrering/
  sletting og skritt med omstart/frakobling bestod. Resultat:
  `Test-MatLogg-2026.11.06_20-08-29-+0100.xcresult`. Detaljsidene laster egne data
  slik at avbrutt henting fra oversikten ikke etterlater fastlåst loading.

Periodetestene dekker mandag–søndag, månedslengde/skuddår, norsk DST-uke,
reelle nullverdier versus uloggede dager, registrerte dagsgjennomsnitt,
årsskifte, eldre svar etter periodebytte og profilavgrensede vektpunkter.
Preferansetestene dekker v1- og v2-valg, inkludert at alle områder er skjult.
Alle 16 synlighetskombinasjoner testes med fast rekkefølge i Dag, Uke og Måned.
Den første kontrollen bekreftet også tilpasning, alle kort skjult, mørk modus,
stor tekst og eksisterende lokal data-/Helse-adferd gjennom de berørte suitene.

`git diff --check` bestod. Ingen ekstra backend-/SQL-kontroller er kjørt:
endringen leser eksisterende lokale data og endrer ikke database, synkformat,
HealthKit-lesetyper eller lagrede næringsverdier. Arkitekturgjennomgangen
bekrefter at periode og avledede tall eies av feature-ViewModel, med injisert
repository ved IO-grensen. NavigationStack nullstilles per profil. Ingen
arkitekturavvik. Fysisk HealthKit/VoiceOver er fortsatt en separat releaseport;
treningsøkter og historisk skrittgraf er ikke implementert som del av denne
visuelle korrigeringen.

Siste navigasjonskjøring registrerte fortsatt den tidligere rapporterte
SwiftUI-advarselen om ugyldig rammestørrelse i vektflyten. De 20 testene bestod;
advarselen er ikke presentert som løst av den visuelle korrigeringen.

### Profilisolasjon og synkrekkefølge – 2026-11-06

Målrettede suiter: `ProfileTests`, `AuthViewModelTests`, `AuthServiceTests`,
`SyncRetryTests` og `AutomaticSyncRetryTests`. De dekker eksplisitt tilordning
av eldre personopplysninger, profilbytte, bevaring av eksisterende/ugyldige
data, avbrutt og allerede utført kontoflytting, feil ved avbryt og retry av
samme ressurs etter delvis ACK og omstart. Testene bruker egne SQLite-filer
og isolerte defaults; ingen ekte kontoer kreves.

UI-regresjoner på dedikert QA-simulator:
`MatLoggUITests/testPendingAccountLinkResumesAfterRestartAndPreservesLog` og
`MatLoggUITests/testLegacyDetailsRequireExplicitRecovery`. Debug-argumentet
`--local-link-qa` bruker egen database/defaults og en injisert syntetisk
kontotjeneste. `--local-link-qa-reset` tilbakestiller bare dette testoppsettet.
Første test avslutter appen før bekreftelse og etter fullført kobling, og
kontrollerer at loggen fortsatt vises. Andre test kontrollerer avbryt og
bekreftet gjenoppretting med største tekststørrelse. Mac-en må være ulåst.

`supabase/tests/database/ordered_sync_replay.test.sql` har åtte
transaksjonelle pgTAP-kontroller mot en bekreftet lokal QA-database: siste
mengde, sletting og inbox bevares ved replay. Alle testendringer rulles
tilbake, inkludert et eventuelt midlertidig pgTAP-oppsett. Dette tester
serverens deduplisering; klientens leveringsrekkefølge kontrolleres i
`SyncRetryTests`. Wire-format, schema-versjon og produksjonsflagg endres ikke.


Verifisering 2026-11-06: `build-for-testing` bestod. De fem målrettede
suitene ovenfor bestod med 76 tester på MatLogg Privacy QA / iOS 26.5
(`build/remediation-qa`; resultat `/tmp/MatLoggRemediation-current-unit.xcresult`).
De tre første regresjonene feilet mot opprinnelig implementasjon før retting.
Åtte pgTAP-kontroller bestod mot den bekreftede lokale `matlogg-nutrients-qa`-
databasen, med rollback og etterkontroll av avslått synkflagg og null testrester.
Separate kjøringer av faktisk Swift-lagrings-/køkode bestod også uten simulator.
Etter opplåsing bestod begge UI-kontrollene (2/2, null feil): kontokobling
før og etter omstart med bevart logg, og eksplisitt gjenoppretting/avbryt med
største tekststørrelse. Resultat: `/tmp/MatLoggRemediation-ui-unlocked-final.xcresult`.
Skjermbildene er inspisert og eksportert til
`build/remediation-qa/ui-attachments/`. Den gjenopprettede verdien og den
bevarte loggen vises riktig. Ved aller største tekststørrelse blir teksten i
den eksisterende bunnmenyen klippet eller overlappet. Feilen ble rettet
separat 7. november, se kontrollen nedenfor.
Testoppsettet bruker samme app-rot og injiserer også nødvendig demokontekst;
kun testoppsettet ble justert etter den grønne enhetstestkjøringen. Ingen
fysisk Apple-innlogging, VoiceOver eller releasekontroll er utført i denne
endringen. Dette gir ingen produksjonsgodkjenning.

### Bunnmeny ved største tekststørrelse – 2026-11-07

`testBottomBarKeepsEveryActionVisibleWithLargestText` feilet før rettingen
fordi Utvikling gikk utenfor skjermen. Testen bestod etter rettingen på
MatLogg Privacy QA med iOS 26.5. Alle fem knappene ligger innenfor skjermen,
har minst 44 × 44 pt trykkflate og kan brukes uten å rulle menyen.
`testDebugSessionShowsHomeAndPrimaryNavigation` og
`testLegacyDetailsRequireExplicitRecovery` bestod også (3/3 totalt).
Skjermbildet bekrefter at hele «Loggfør» får plass på egen rad.
Resultat: `/tmp/MatLoggTabBar-verified.xcresult`. Skjermbilder ligger i
`build/remediation-qa/tab-bar-final-attachments/`.

### Matgruppeikoner

Målrettede iOS-suiter: `FoodGroupTests`, `ProductSearchTests`,
`ProductImageTests` og `ManualProductViewModelTests`. `FoodGroupUITests`
kontrollerer kategorivalg, manuell logging og stor tekst med skjermbilder på
QA-simulator. Testene bruker syntetiske produkter.

Backend: `npx deno test --allow-env supabase/functions/tests/food_group_test.ts`
og `supabase/tests/database/product_food_group.test.sql` etter migrasjonen i
lokal QA-database. Databasetesten kontrollerer lagring, fravær/null, validering,
replay, inbox og eierskap og ruller testdata tilbake.

### Apple Helse-eksport – 2026-11-14

På branchen `codex/apple-health-integration` bestod 38 målrettede tester på
«Spor Mat Health Export QA» (iPhone 16, iOS 18.6 Simulator, Xcode 27.2):
`HealthExportTests`, `HealthExportMigrationTests`, `PortionLoggingTests`,
`LoggingDraftTests` og `HealthExportUITests`. Kjørt med `xcodebuild test`,
scheme MatLogg, egen DerivedData `/tmp/spor-health-export-build`,
`-parallel-testing-enabled NO` og `CODE_SIGNING_ALLOWED=NO`.
Resultat: `/tmp/health-export-verified.xcresult` (lokalt, ikke i Git).
Etter siste trådisoleringsretting bestod alle 12 eksport-/migrasjonstester
på nytt; `/tmp/health-export-actor-check.xcresult`.

Testene bruker disponible SQLite-filer og en injisert HealthKit-testklient.
De dekker opt-in uten historikk, avslått eksportflagg, revisjon/ACK etter nyere
redigering, persistent retry, sletting/angre, atomisk rollback, stabil vekt-ID,
delvis avslått tilgang, frakobling/opprydding, profilbytte under native skriving,
kontokobling med flere eksportnavnerom, ViewModel-state og oppgradering 8→9.
UI-testen kontrollerer separat eksportskjerm med største tekststørrelse og at
demoøkten ikke kan aktivere ekte skriving. Skjermbildet er visuelt gjennomgått.
Den genererte appens NSHealthUpdateUsageDescription er kontrollert.

Arkitekturkontroll: View → ViewModel → repository → injisert HealthKit-klient /
egen lagringsactor; domenedata, synkhendelse og eksportjobb er atomiske.
Ingen opplasting eller aktivering av produksjonssynk. Ingen arkitekturavvik.
Native tillatelsesdialog, faktisk HealthKit-deduplisering, oppdatering/sletting,
låst telefon, tilbaketrukket tilgang og VoiceOver krever fysisk QA før Release.
Utviklingsversjonen aktiveres med `--enable-healthkit-export`.


### Fysisk Apple Helse-QA – brukerrapport 2026-11-14

Brukeren testet QA-appen på fysisk iPhone. Skjermbilder bekrefter native
skrivetilgangsdialog og en energipost i Helse med Spor Mat som kilde og samme
energiverdi som matloggen. Brukeren bekreftet deretter at redigering uten
duplikat, sletting og angre fungerte for energiposten.

Etter en samlet kontrolliste bekreftet brukeren også at makroverdier,
registrering/redigering av manuell vekt uten duplikat, lokal logging ved
avslått skrivetillatelse med mulighet for nytt forsøk, og stopp av nye
overføringer ved stopp av deling fungerte. Dette er brukerbekreftet manuell
QA; det foreligger ikke separate målelogger/skjermbilder for hvert av disse
punktene, og eksakt enhetsmodell/iOS-versjon ble ikke registrert.

Fysisk kontroll med låst telefon, VoiceOver og separat sletting av alle
profilens delte data fra Helse er fortsatt ikke bekreftet. Release-arkiv og
release-go/no-go gjenstår; Debug-gaten er beholdt. Ingen produksjonsutrulling.

Etter fysisk QA er skjermteksten kortet ned, stoppforklaringen flyttet til
seksjonsfotnoten og gamle MatLogg-referanser i eksportstatus rettet. Ingen
logikkendring. `swiftc -frontend -parse` på de tre berørte Swift-filene og
`git diff --check` bestod; automatiske runtime-tester ble ikke gjentatt for
rene tekstendringer. Prosjektets design-/personvern-skills brukt; ingen
endring av avhengighetsretning, local-first, transaksjoner eller eierskap.

### PR #7 – review-regresjoner og CI, 2026-11-14

Nye tester for tidligere loggdag og bevart næringskilde ble kjørt før retting:
begge feilet (tre assertions totalt). Etter retting bestod 114 målrettede
tester i ni suiter på samme dedikerte simulator/DerivedData som ovenfor:
HealthExportTests, HealthExportMigrationTests, MatLoggTests, DemoModeTests,
PortionLoggingTests, LoggingDraftTests, RepeatFoodTests, MealReuseTests og
SavedMealsTests. Resultat: `/tmp/pr7-fixed-targeted.xcresult`.

Migrasjonsfixturene fjerner nå skjema-9-tabellene før databasen merkes med en
eldre versjon. Demotesten kontrollerer stabil eksisterende vekt-ID og at den
nye verdien faktisk er bevart etter gjenåpning/avvist reset. Kravene til
produktbevaring, atomiske writes og isolasjon mellom demo/vanlig data beholdes.
Kilde-/datotestene dekker også manglende historisk kilde, uendret synkformat,
JSON-gjenåpning og native metadatakonvertering samt dato ved sommertidsskifte.
Fysisk kontroll av eksport på en tidligere loggdag gjenstår etter rettingen.

Backend CI feiler i npm audit, med én kritisk proxy-addr-sårbarhet ved ny
`npm audit --package-lock-only --omit=dev --audit-level=critical`.
backend/package-lock.json og backend-CI-workflow er byte-identiske med main;
dette er en eksisterende avhengighetsblokkering, ikke en ny backendendring i
PR #7. Avhengigheter og CI-porter er ikke endret eller omgått her. Separat
backendoppfølging kreves før samlet CI kan bli grønn.

En ekstra test kontrollerer at kilde og historiske næringsverdier overlever
katalogendring, redigering, kopiering til tidligere dag, sletting og angre.
Alle 16 HealthExportTests bestod etterpå; `/tmp/pr7-source-lifecycle.xcresult`.
Arkitekturkontroll: eksisterende lagdeling og atomiske transaksjoner beholdes;
ingen domeneopplasting, authendring eller produksjonsaktivering. Ingen avvik.


### Samlet Hjem/dagslogg (14. november 2026)

Navigasjonstestene bruker nå Hjem direkte. `testHomeShowsAllMealRowsAndCanCollapseWithoutLosingAddAction`
dekker mer enn tre registreringer, sammenfolding, utviding og måltidskontekst fra
«Legg til». Testen for lagring av utvalg med stor tekst kontrollerer også at
avbrytknappen ligger innenfor skjermen; mengder i kildeoversikten skal kunne
brytes og stables uten å utvide arkets bredde. Kjør også `LogViewModelTests`,
`testDiarySelectionDeletesAndRestoresWholeBatch`,
`testDiarySelectionSavesOnlyChosenEntryWithLargeText` og
`testMealRoomLogsAndEditsFoodForSelectedPastDay` ved endringer i denne flyten.
VoiceOver, Reduser bevegelse og visuell bunnmenyklaring kontrolleres manuelt.


`testHomeCanNavigateAcrossPastAndFutureDates` og
`testReturnToTodaySupportsLargestText` kontrollerer «I dag» under datovelgeren:
synlig fra tidligere/framtidig dato, skjult på dagens dato, minst 44 pt
trykkflate og plassering innenfor skjermen også med største tekststørrelse.


Angre etter kopiering av hele dagen dekkes av `LogViewModelTests`: bare nye
kopi-ID-er slettes, annen eier avvises, feil kan prøves igjen, lukking sletter
ikke data og dobbelttrykk/profilreset håndteres. `PortionLoggingTests` dekker
bevaring av mengdegrunnlag; `MealBatchStorageTests` dekker atomiske batches.


### Sluttkontroll av samlet Hjem – 15. november 2026

80 målrettede enhetstester i åtte suiter og 12 målrettede UI-tester bestod på
iOS 18.6-simulator med Xcode 27.2. Kontrollene dekker lokal batch/angre,
mengdegrunnlag, presentasjonsstate, gjenbruk, logging, datobytte, sammenfolding,
flervalg, favoritter og tilgang til lagrede måltider. En isolert DerivedData-mappe
ble brukt etter at tidligere kjøringer viste gammel testkode. Testene ble
rettet til å skille arkets avbrytknapp fra flervalgsknappen på Hjem og til å
rulle mot skjermhodet via «Velg» fremfor •••-menyens upålitelige hittable-status.
Simulatorbilder av vanlig og stor tekst er gjennomgått. Manuell VoiceOver og
Reduser bevegelse er ikke utført og gjenstår før release. Ingen backendendring,
migrasjon, synkaktivering eller produksjonsutrulling inngår i denne kontrollen.


### Release-aktivering av Helse-eksport – 2026-11-16

18 tester i HealthExportTests og HealthExportMigrationTests bestod på
«Spor Mat Health Release QA» (iPhone 16, iOS 18.6, Xcode 27.2), Debug,
med xcodebuild test og dedikert DerivedData /tmp/MatLoggHealthReleaseQA.
Ny test kontrollerer profilens avslåtte delingsstandarder og sperret serversynk.
Release-appen ble kompilert, og generert Info.plist viste 2.0 (1) med
NSHealthUpdateUsageDescription. Separat kjøring av FeatureFlags.swift uten
DEBUG bekreftet aktivert Helse-funksjon og avslått backendSyncEnabled.
Release-testmålet kunne ikke kompileres fordi eksisterende synktester bruker
DomainUploadPolicy.integrationTesting, som bare finnes i Debug; ingen tester
ble svekket. Nettsidens oppdaterte personverntekst bestod npm run build.
Arkitekturkontroll: bare tilgjengelighetsflagget endres; MVVM, eksplisitt
profilvalg, local-first, transaksjoner og eierskap er uendret. Ingen avvik.
Ny native Release-/TestFlight-kontroll og tidligere dokumenterte fysiske
QA-hull er fortsatt åpne. Ingen opplasting eller publisering ble utført.


### Valgt Helse-historikk – 2026-11-16

På `codex/health-history-export` bestod 27 tester i HealthExportTests og
HealthExportMigrationTests på «Spor Mat Health Release QA» (iPhone 16,
iOS 18.6, Xcode 27.2), med xcodebuild test, egen DerivedData
/tmp/MatLoggHealthReleaseQA, ingen parallell testing og CODE_SIGNING_ALLOWED=NO.
De ni nye testene dekker periode/eier/vekter, uendret domene og synkkø,
identiske pending/completed-jobber etter omstart, foreldet oversikt etter
redigering/sletting/opt-out, atomisk rollback ved SQLite-feil, retry etter
kansellert revisjon, delvis native tilgang, profilbytte under skriving,
kompatibel dekoding uten fingeravtrykk og kalenderdager over sommertid.

Tre HealthExportUITests bestod: eksisterende lesing/eksport-separasjon samt
historikkflyt med normal og største tekst. Historikkens dedikerte
`--health-history-qa`-inngang oppretter syntetisk mat/vekt i disponibel database
og bruker en klient uten native Helse-tilgang. Testen går gjennom oversikt,
egen bekreftelse, resultat og ny oversikt med fem uendrede Helse-verdier.
Resultat: /tmp/MatLoggHealthReleaseQA/Logs/Test/Test-MatLogg-2026.11.16_14-41-43-+0100.xcresult.
Skjermbilder er visuelt kontrollert. Siste målrettede unit-kjøring etter
valideringstekst: /tmp/MatLoggHistory-validated-final.log (27/27).
Release-appbuild og `npm --prefix matlogg-web run build` bestod også.

Arkitekturkontroll: View → feature-ViewModel → repository → storage-actor →
LocalStore, ingen IO i views. Historikk og aktive delingsvalg revalideres før
atomisk kølegging, uten domeneskriving eller serversynkhendelser. Ingen
arkitekturavvik, SQL-migrasjon eller canonical kontraktsendring.
Fysisk iPhone var utilgjengelig ved kontroll. Native historikkdatoer,
gjentatt overføring og siste Release-/TestFlight-kandidat er derfor ikke
verifisert på fysisk enhet. Ingen publisering eller opplasting ble utført.


### Native Helse-historikk på fysisk iPhone – 2026-11-16

På brukerens iPhone 17 med iOS 27.3 bestod
HealthHistoryDeviceTests/testNativeHistoryDatesRepeatAndCleanup med Xcode
27.2 og separat «MatLogg QA»-identitet. Testen bruker disponibel SQLite og
AppleHealthKitClient mot ekte HealthKit. Én syntetisk matlogg (fire verdier)
og én manuell vekt ble opprettet tre dager tilbake, før deling ble aktivert.
Den eksplisitte historikkflyten overførte fem verdier. Eierskapsavgrensede
HealthKit-spørringer bekreftet dato/klokkeslett, verdier/enheter og fem native
poster. Ny eksport beholdt nøyaktig de samme fem UUID-ene. Profilavgrenset
opprydding og etterfølgende spørringer bekreftet at alle testpostene var fjernet.
Vanlig matlogg og andre Helse-poster ble ikke brukt eller slettet.

Testen finnes kun med DEBUG og det eksplisitte byggeflagget
HEALTH_HISTORY_NATIVE_QA. Kommandoen bruker fysisk destinasjon,
-xcconfig build/physical-qa-20261014/PhysicalQA.xcconfig,
-derivedDataPath /tmp/MatLoggPhysicalHomeQA,
-only-testing:MatLoggTests/HealthHistoryDeviceTests,
'OTHER_SWIFT_FLAGS=$(inherited) -D HEALTH_HISTORY_NATIVE_QA',
-parallel-testing-enabled NO og -allowProvisioningUpdates.
Helse-dialogen må godkjennes på telefonen. Lesespørringene er begrenset til
QA-kildens egne testidentiteter; ingen ekte målinger føres i logger.
Disponibel testdatabase beholdes ved oppryddingsfeil slik at identitetene
ikke mistes. Resultat: /tmp/MatLoggNativeHistory-final-20261116.xcresult,
TEST SUCCEEDED (1/1). Første native kjøring bestod også før forbedringen av
feilopprydding: /tmp/MatLoggNativeHistory-20261116.xcresult.

UI-flyten med simulert klient bestod separat på samme fysiske iPhone:
HealthExportUITests/testHistoryPreviewConfirmationAndRepeatAvoidsNewValues,
/tmp/MatLoggHistoryPhysicalUI-20261116.xcresult, TEST SUCCEEDED (1/1).
Første UI-kjøring fant flere elementer med bekreftelsesknappens identifikator
på iOS 27.3. Testen bruker nå første treff innen samme eksakte identifikator;
kravene til oversikt, overføring og gjentatt eksport er beholdt.

Skills: ios-swiftui, nutrition-privacy og qa-release. Ingen produktkode,
arkitektur, transaksjoner, delingsstandarder eller serversynk ble endret.
Native historikkdatoer, gjentatt eksport og opprydding er nå fysisk verifisert.
Dette var Debug-QA, ikke en kontroll av et nytt distribuert TestFlight-bygg.
VoiceOver og låst telefon er ikke dekket av denne kjøringen.


### Stabil strekkodedemo og kandidat 2.0 (3) – 2026-11-16

CI-feilen ved product-hero-image skyldtes at demoens pakkebilde kunne bli
byttet ut ved automatisk eksternt katalogoppslag. Demomodus bruker nå
DemoBarcodeLookupRepository med pakket katalog for cached/fetch/refresh,
uten eksterne strekkodeoppslag. Ordinær modus bruker fortsatt samme
DefaultBarcodeLookupRepository og API som før. Ukjent demostrekkode gir
notFound. Fem DemoModeTests samt
MatLoggUITests/testManualBarcodeFindsLocalDemoProductAndLogs bestod på
«Spor Mat Health Release QA», iOS 18.6, Xcode 27.2. Logg:
/tmp/MatLoggDemoBarcodeFix.log. Testens krav til bilde, riktig produkt og
lagringskvittering er beholdt. Ingen domeneskriving eller synkendring fra
rettingen. Buildnummeret er satt til 3 for neste 2.0-kandidat.

## Matsøk: relevans og pakningsvisning – 18. november 2026

Permanente regresjoner ligger i FoodSearchTests, FoodSearchLoadingTests,
FoodPackageMetadataTests og ProductSearchTests. De dekker ord-/merketreff,
favoritter/historikk, profilbytte, cache, deduplisering, valgfri pakningstekst,
eldre JSON, kilde/enhet og at visningen ikke oppretter synkhendelser.
20 faste katalogsøk gikk fra 17/20 til 20/20 relevante treff blant de fem første.
Nye regresjoner fanget feilene før retting og bestod etterpå.

Etter arkivering bestod 38 permanente søke- og metadatatester uten råfilene.
To UI-tester bestod tidligere på iOS 18.6 QA-simulator:
`testSearchDistinguishesPackagesAndGenericFoods` og
`testSearchMetadataSupportsLargestText`. Vanlig tekst og Accessibility XXXL
er visuelt kontrollert; stor tekst krever rulling på liten skjerm.

Målrettet kjøring: `xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg`
med installert QA-simulator, `-only-testing:MatLoggTests/<suite>` eller
`-only-testing:MatLoggUITests/MatLoggUITests/<test>`,
`-parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO`.
Bruk en egen QA-profil/simulator.

På fysisk iPhone 17 med iOS 27.3 bestod begge metadatatestene og
`testSearchTabSupportsLocalSearchAndProductOpening` samme dag (3 tester,
0 feil), i separat QA-app med syntetiske/lokale data. Skjermbilder av vanlig
tekst, Accessibility XXXL og mengdevalg er visuelt gjennomgått; ved største
tekst kan metadata rulles frem over bunnmenyen. Søk, mengdevalg, favoritt,
logging og nylig brukt er kontrollert. Manuell VoiceOver gjenstår.

Rå API-svar, detaljerte kjørerapporter og engangs-replay er arkivert utenfor
repoet og er ikke testavhengigheter. Den offentlige kontrollen ga 17/20
kontrollerbare merkevaresøk, alle med relevant produktfamilie i topp fem.
Ved ny kontroll svarte Sørlandschips; Stabburet makrell og Freia melkesjokolade
ga fortsatt HTTP 503. Dette må ikke tolkes som manglende varedekning.

Arkitekturkontroll: ingen IO i views, nye IO-grenser, SQL-migrasjoner eller
canonical synkendringer. Local-first, transaksjonsgrenser, eierskap,
næringsgrunnlag og localOnly-policy er bevart. Ingen nye arkitekturavvik.

## Historikklesing – teknisk gjeld, 25. november 2026

Kodekandidat `b9b8eb7`: 25 målrettede tester bestod i en midlertidig macOS
SwiftPM-harness med prosjektets faktiske Swift-kilder, Swift 5-språkmodus,
MainActor-isolasjon for app-kildene og NonisolatedNonsendingByDefault.
Harnessen tok med LocalStore, modeller og berørte ViewModels; urelaterte
hjelpetyper ble hentet fra prosjektets egne deklarasjoner.
Ni nye tester og 16 eksisterende MealReuseTests ble kjørt. Den ekstra
`unavailableDatabasePropagatesThroughRepository` er iOS-only og ble kun
kompilert i Xcode. Resultatene er ikke en iOS-runtime-, full app- eller UI-kontroll.

Baseline ble kjørt med main-versjonen av LocalStore og navneadaptere til de
nye load-metodene: tre feiltester ga sju forventede feilutslag; normal
lesing bestod. Etter retting bestod alle fire lagringstestene. Midlertidig
harness og rå logger ligger utenfor repoet under `/tmp/matlogg-debt-*` og er
ikke varige releasebevis.

`xcodebuild build-for-testing -project MatLogg.xcodeproj -scheme MatLogg
-destination 'generic/platform=iOS Simulator' -derivedDataPath
/tmp/matlogg-debt-build CODE_SIGNING_ALLOWED=NO` bestod med Xcode 27.2 for
appen og begge testtargetene. Kompilering ble brukt fordi ingen tilgjengelig
iOS-simulatorruntime var installert. Kamerauttrekkingens kodekropper ble
sammenlignet med main og var identiske. `git diff --check` bestod.

Neste målrettede runtime-kontroll på dedikert QA-simulator:

```bash
xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg \
  -destination 'platform=iOS Simulator,name=<QA-simulator>' \
  -only-testing:MatLoggTests/HistoryReadFailureTests \
  -only-testing:MatLoggTests/HistoryReadViewModelTests \
  -only-testing:MatLoggTests/MealReuseTests \
  -only-testing:MatLoggTests/RenderPresentationTests \
  -only-testing:MatLoggTests/MealBatchStorageTests \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

Kontroller også første lesefeil, bevart innhold ved retry-feil, vellykket
retry og bruker-/datobytte i måltidsrommet, med stor tekst og VoiceOver.
Kjør relevant kamera-smoke på fysisk QA-enhet. Disse kontrollene er ikke kjørt.

### Fysisk oppfølging – 25. november 2026

Samme kodekandidat `b9b8eb7` er nå kjørt på brukerautorisert fysisk iPhone 17,
iOS 27.3, med Xcode 27.2. Separat «MatLogg QA»-app og testkjører brukte
`com.nithusan.MatLogg.qa20261014.$(TARGET_NAME)`, etter prosjektets eksisterende
QA-oppsett. Vanlig app/datacontainer ble ikke brukt. Telefonen måtte låses
opp før Xcode kunne starte testene.

- **41/41 tester bestod, ingen skippet:** HistoryReadFailureTests (4),
  HistoryReadViewModelTests (6, inkludert faktisk DatabaseService-grense),
  MealReuseTests, RenderPresentationTests og MealBatchStorageTests.
- **3/3 UI-tester bestod:** testManualBarcodeEntryWithoutCameraValidatesAndCancels,
  testManualBarcodeFindsLocalDemoProductAndLogs og
  testMealRoomLogsAndEditsFoodForSelectedPastDay. Siste test bekreftet bevart
  logg-ID, dato og flytting til Lunsj etter omstart. Første test brukte største
  tilgjengelighetstekst og kontrollerte tastaturlukking, validering og avbryt.
- Resultatpakker: `/tmp/MatLoggDebtPhysicalQA-unit-20261125.xcresult` og
  `/tmp/MatLoggDebtPhysicalQA-ui-20261125.xcresult`. Xcodes summary bekrefter
  41/41 og 3/3 uten feil eller skips. Rå logger og eksporterte skjermbilder
  beholdes utenfor repoet; disse lokale filene er ikke varige CI-artifacts.
- Skjermbilder av validering med stor tekst og måltidslisten er gjennomgått.
  De viser scrollposisjonen i flytene, ikke en komplett visuell skjermdekning.
  Manuell VoiceOver, visuell feil/retry og faktisk kameradeteksjon av en fysisk
  strekkode er ikke verifisert av disse testene.

Kjøringen brukte `xcodebuild test`, scheme MatLogg, fysisk iOS-destinasjon,
`-xcconfig /tmp/MatLoggDebtPhysicalQA.xcconfig`,
`-derivedDataPath /tmp/MatLoggDebtPhysicalQA`, de fem eksplisitte
`-only-testing:MatLoggTests/<suite>`-valgene, `-parallel-testing-enabled NO`
og `-allowProvisioningUpdates`. UI-kjøringen brukte `test-without-building`
med samme konfigurasjon og de tre eksplisitte testvalgene. Ingen native
HealthKit-test, kontoinnlogging, produksjonsdeploy eller synkaktivering inngikk.

Arkitekturkontroll: denne oppfølgingen endrer bare dokumentasjon. Kandidatens
avhengighetsretning, transaksjonsgrenser, eierskap og localOnly er uendret.
Go for lokal sammenslåing av utbedringen; øvrige releaseporter står åpne.
Skills: ios-swiftui og qa-release.

## Runde 2 – lesefeil og ansvarsdeling, 25. november 2026

Kodekandidat **`c86bb83`**, basert på `14e861a`, på
`codex/technical-debt-followup`. Ingen ny iOS-runtimekjøring er bekreftet.

**Utført og bestått:**

- **72 tester i ti suiter** i midlertidig macOS SwiftPM-harness med faktiske
  modeller, LocalStore og de tre uttrukne filene, SQLiteReadStatement,
  DatabaseService, nødvendige repository-kontrakter, eksport og berørte
  ViewModels. Swift 5-språkmodus, MainActor-isolasjon og
  NonisolatedNonsendingByDefault brukes; dette er ikke iOS-appens runtime.
- Hele HistoryReadFailureTests, HistoryReadViewModelTests, DomainReadFailureTests,
  DomainReadFlowTests, MealReuseTests, MealBatchStorageTests, SavedMealStorageTests,
  DailyGoalsTests og HealthExportMigrationTests. Den tiende suiten består av
  ti uendrede, lokale lagringsregresjoner hentet fra HealthExportTests:
  optInDoesNotExportHistoryOrOtherOwners,
  editUsesStableIdentityAndOldAcknowledgementCannotLoseNewEdit,
  deletionAndUndoReuseIdentitiesWithIncreasingRevisions,
  failingMealRollsBackDomainSyncAndHealthTogether,
  sameDayWeightEditKeepsExportIdentity,
  historyUsesSelectedOwnerDatesAndDoesNotChangeDomainOrSync,
  repeatedHistoryKeepsPendingAndCompletedIdentitiesAndEvents,
  historyRejectsChangedOrDeletedEntriesAndRevokedChoices,
  historyBatchRollsBackOnDatabaseFailure og
  canceledUnconfirmedRevisionCanBeExportedFromHistoryAgain.
- Nye lagerregresjoner ble kontrollert mot `14e861a` før retting: tolv
  forventede feilutslag for manglende tabeller og korrupte nødvendige rader.
  Baseline bruker disponibelt lager; testfixture for saved_meals inkluderer
  påkrevd navn, slik at fixturefeil ikke telles som funn.
- **Signert iOS build-for-testing bestod** etter siste kodeendring, med Xcode
  27.2, Debug, generic iOS, separat QA-xcconfig og derived data under
  `/tmp/MatLoggDebtPhysicalQA`. App og begge testtargeter er kompilert. Dette
  inkluderer den nye katalogfallback-testen i ProductSearchTests, som ikke
  er kjørt i macOS-utvalget.
- 23 flyttede metodekropper ble sammenlignet byte-identisk før/etter uttrekking.
  db/kø er fortsatt private. Legacy-CI er identisk når bare kommentarer fjernes.
  Ingen migrasjon, backend-implementering eller synkpolicy er endret.

Harness, manifest og rå logger ligger utenfor repoet under
`/tmp/matlogg-debt-core`, `/tmp/matlogg-r2-final-core.log` og
`/tmp/matlogg-r2-final-device-build.log`. Midlertidig harness utelater urelaterte
konformanser til nettverks-/katalogklasser den ikke laster; den er ikke full
appdekning, CI eller et varig releaseartifact. Regresjonene som skal vedlikeholdes
finnes i MatLoggTests. Ingen ekte bruker-, konto- eller Helse-data er brukt.

**Åpent:** iPhonen var utilgjengelig for Xcode; `simctl list runtimes` viste
heller ingen installert runtime. Fysisk iOS-/UI-kjøring, visuell kontroll av
feil/retry, stor tekst og VoiceOver for de endrede skjermene gjenstår.
Fysiske 41+3-resultater fra runde 1 gjelder ikke ny kode.

Når QA-iPhonen er tilkoblet og ulåst, kjør følgende berørte suiter i separat
QA-app. Bredden skyldes endringer i delte repository-kontrakter, lagerlesing og
migrerte testdobler; dette er ikke en full backend-/releasekjøring.

```bash
xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg \
  -xcconfig /tmp/MatLoggDebtPhysicalQA.xcconfig \
  -destination 'platform=iOS,id=<QA-iPhone-UDID>' \
  -derivedDataPath /tmp/MatLoggDebtPhysicalQA \
  -only-testing:MatLoggTests/DomainReadFailureTests \
  -only-testing:MatLoggTests/DomainReadFlowTests \
  -only-testing:MatLoggTests/HistoryReadFailureTests \
  -only-testing:MatLoggTests/HistoryReadViewModelTests \
  -only-testing:MatLoggTests/DailyGoalsTests \
  -only-testing:MatLoggTests/ProfileTests \
  -only-testing:MatLoggTests/HealthProfileViewModelTests \
  -only-testing:MatLoggTests/LogViewModelTests \
  -only-testing:MatLoggTests/HomeOverviewViewModelTests \
  -only-testing:MatLoggTests/FoodSearchTests \
  -only-testing:MatLoggTests/FoodSearchLoadingTests \
  -only-testing:MatLoggTests/ProductSearchTests \
  -only-testing:MatLoggTests/BarcodeCatalogStorageTests \
  -only-testing:MatLoggTests/LoadingStateTests \
  -only-testing:MatLoggTests/SavedMealsTests \
  -only-testing:MatLoggTests/SavedMealStorageTests \
  -only-testing:MatLoggTests/MealReuseTests \
  -only-testing:MatLoggTests/MealBatchStorageTests \
  -only-testing:MatLoggTests/HealthExportTests \
  -only-testing:MatLoggTests/HealthExportMigrationTests \
  -only-testing:MatLoggTests/PortionLoggingTests \
  -only-testing:MatLoggTests/LoggingDraftTests \
  -only-testing:MatLoggTests/RenderPresentationTests \
  -only-testing:MatLoggTests/PerformanceWorkerTests \
  -only-testing:MatLoggTests/WaterLoggingTests \
  -parallel-testing-enabled NO -allowProvisioningUpdates
```

QA-xcconfig skal opprettes/gjenbrukes med egne bundle-ID-er som beskrevet i
fysisk QA-oppskrift over; den midlertidige filstien er ikke en del av repoet.
Kjør relevante UI-smoker for profil/mål/vekt, favoritter, logging og omstart
etterpå. Kontroller at lesefeil ikke blir en tomtilstand, at gammel konteksts
innhold forsvinner ved profilbytte, og at retry bevarer brukerens redigering
eller sperrer redigering inntil nødvendig kilde kan leses.

Arkitekturkontroll: ingen IO er flyttet til views. Repository-feil håndteres i
ViewModels; views viser feil og sender retry-intensjon. Ingen schema-/event-
endring, endret ernæringsgrunnlag eller opplasting. Lokal domene-/synk-/Helse-
outbox-transaksjon er bevart og rollback-/gjenåpningstestene består.
Skills: offline-sync, backend-api, ios-swiftui, nutrition-privacy, product-design
og qa-release. Backend-build/-tester er ikke kjørt for README-/kommentarendringer.


## Runde 2 – fysisk oppfølging 26. november 2026

Kodekandidat `91e3a01`, basert på `2d7a483` og lokal main `14e861a`.
Xcode 27.2, iPhone 17 / iOS 27.3, Debug, separat bundle-ID
`com.nithusan.MatLogg.qa20261014.MatLogg` og QA-lager. Vanlig app er ikke brukt.

- `2d7a483`: 271/271 tester i de 25 suitene i oppskriften over bestod,
  ingen hoppet over. Resultat: `/tmp/MatLoggR2-final-unit-20261126.xcresult`.
- Endelig `91e3a01`: **277/277 tester i 26 suiter bestod**, ingen hoppet over,
  med samme oppskrift pluss `-only-testing:MatLoggTests/MeasurementPickerTests`
  og `test-without-building` etter signert bygg. Resultat:
  `/tmp/MatLoggR2-final277-20261126.xcresult`.
- Målefelt: ny regresjon `duplicateManualCommitKeepsValidationError` feilet
  før rettelsen og bestod etterpå. Alle seks MeasurementPickerTests bestod
  på iPhone etter rettelsen. Uendret tekstbinding bevarer valideringsfeilen;
  en faktisk tekstendring nullstiller den. Ingen beregnings-/lagringsendring.
- Åtte UI-tester ble først kjørt samlet: sju bestod, målefeltets feilvisning
  feilet. Diagnosen krevde både enhetstestrettelsen over og korrekt fysisk
  betjening i UI-testen: avslutt tastatur med rulling før Apply, og rull over
  bunnmenyen for å nå høyderaden ved største tekst. Ingen assertions er fjernet.
- Følgende ni distinkte UI-tester har nå bestått over målrettede kjøringer:
  `DailyGoalsUITests/testEditSaveAndRelaunchPreservesCustomMacros`,
  `DailyGoalsUITests/testLargeTextKeepsFieldsAndSaveReachable`,
  `DomainReadFailureUITests/testFavoritesReadFailureShowsErrorAndRetryRecoversWithLargeText`,
  `MatLoggUITests/testLogEditorTogglesFavoriteFromHomeAndDiary`,
  `MatLoggUITests/testMealRoomLogsAndEditsFoodForSelectedPastDay`,
  `ProfileUITests/testProfileNavigationWithLargeText`,
  `ProgressHubUITests/testWeightRegistrationAndDeletionFromHub`,
  `ProfileUITests/testMeasurementPickerValidatesInputAndCancelDiscardsDraft` og
  `ProfileUITests/testMeasurementRulerAdjustsAndSheetCancelKeepsOriginalValue`.
  De sju første gjelder `2d7a483`; de to siste gjelder målefeltrettelsen i
  `91e3a01`. Tidligere grønne flyter ble ikke endret av den rettelsen.
- UI-resultater: `/tmp/MatLoggR2-ui-20261126.xcresult` (sju av åtte),
  `/tmp/MatLoggR2-picker-scroll-20261126.xcresult` (validering bestod),
  `/tmp/MatLoggR2-ruler-gesture-20261126.xcresult` (skala/avbryt bestod).
  Skjermbilder er inspisert for favorittfeil/retry og mål ved største tekst,
  samt synlig nullvalidering og høydevelger. Rå resultater ligger utenfor repoet.

Debug-fixturen `--favorite-read-failure-qa` feiler første favorittlesing og
bruker deretter det reelle QA-lageret. Den skriver ikke korrupte brukerdata.
Injeksjon og fixture er utelatt i Release. UI-testen krever feil og retry,
ikke falsk tomtilstand, og vellykket lesing etter retry.

Arkitekturkontroll: validering forblir i ViewModel; ingen ny IO, endring i
schema/synkkontrakt, dataeierskap eller localOnly. Atomiske transaksjoner
bevares. Native HealthKit-skriving er ikke aktivert i denne kjøringen.
Manuell VoiceOver, faktisk kameradeteksjon og separat release-go/no-go gjenstår.
Ingen backenddeploy, auth-endring, legacyavvikling eller opplasting inngår.
Skills brukt: offline-sync, backend-api, ios-swiftui, nutrition-privacy,
product-design og qa-release.


## IN2000 — fysisk QA 26. november 2026

Kandidat: main `068f24d` + lokale endringer i LoggingDraftTests og
IN2000-plandokumentene. Xcode 27.0; iPhone 17 / iOS 27.3 (24C5049f).
Separat QA-identitet fra `/tmp/MatLoggDebtPhysicalQA.xcconfig`:
`com.nithusan.MatLogg.qa20261014.MatLogg`. Ingen ordinære appdata endret.

- `LoggingDraftTests`: 13 testmetoder bestod, 14 parameteriserte utførelser,
  null feil. Inkluderer nye kontroller for forsinket resultat/feil etter
  profilbytte og samtidige innganger med eksplisitt retry.
  Resultat: `/tmp/MatLoggIN2000-unit-20261126.xcresult`.
- `DomainReadFailureUITests/testFavoritesReadFailureShowsErrorAndRetryRecoversWithLargeText`:
  bestod fysisk. Resultat: `/tmp/MatLoggIN2000-ui-20261126.xcresult`.
- `LoggingDraftUITests/testRecoveryWithLargestTextAndAccessibilityAudit`:
  feilet under feltinntasting/fokus, før gjenopprettingskontrollen. Opptaket
  viste sveipeskriving når testens scroll traff tastaturet. Forsøksvise,
  avgrensede testjusteringer av scrolling/fokus løste ikke hele testen;
  et siste forsøk stoppet ved hittability under opprydding av QA-utkast.
  Forsøksendringene i UI-testen er fjernet; produksjonskode er urørt.
  Retestresultater: `/tmp/MatLoggIN2000-ui-retry-20261126.xcresult`,
  `...-ui-final-20261126.xcresult`, `...-ui-form-20261126.xcresult`,
  `...-ui-center-20261126.xcresult`, `...-ui-focus-20261126.xcresult`.
  Dette dokumenterer en ustabil automatisert kontroll, ikke at hele
  gjenopprettingsflyten eller tilgjengeligheten er bekreftet.

Neste steg: gjennomfør utkastflyten manuelt ved største tekst på QA-appen,
og avklar faktisk feltbetjening før UI-testen endres videre. Manuell VoiceOver
og brukertesting med deltakere gjenstår. Ingen commit/push eller releasegodkjenning.

## Synkkøens administrative lesinger — 26. november 2026

Grunnlag: `068f24d` / etterfølgende IN2000-commit `0d0773a`, med lokale
køstatusendringer. Xcode 27.2 (27B52), separat QA-app
`com.nithusan.MatLogg.qa20261014.MatLogg`, iPhone 17 / iOS 27.3.
Ingen produksjonssynk eller backendendring.

- Før retting ga `SyncDiagnosticsReadTests/missingQueueMustNotLookEmpty`
  tre forventede feilutslag: manglende køtabell ga tom status/feilliste/null.
  Baseline: `/tmp/in2000-queue-baseline.log`.
- Etter retting bestod 81 tester i 12 suiter i eksisterende macOS-harness,
  med oppdaterte faktiske lagringskilder og tester. Harness har tidligere
  dokumenterte plattformtilpasninger og laster ikke AppState/SwiftUI.
  Resultat: `/tmp/queue-core-tests.log`.
- Fysisk iPhone: 39 testmetoder i SyncDiagnosticsReadTests, SyncRetryTests,
  MealBatchStorageTests og LoggingDraftTests bestod. Resultat:
  `/tmp/MatLoggQueueAdmin-retry-20261126.xcresult`.
- Første fysiske kjøring av den nye AppState-testen feilet fordi testen
  undersøkte status før init-/profilbytteoppgavene var ferdige. Testen venter
  nå på publisert status før feil injiseres. Assertions er beholdt.
- Testens egen opprydding av en fortsatt åpen SQLite-fil ga advarsel.
  AppState-testen lar nå den lille syntetiske filen ryddes med QA-containeren;
  ordinære brukerdata berøres ikke. Siste målrettede retest føres nedenfor.

Køstatus, feilliste og karantenetelling har nå throwing kontrakter gjennom
DatabaseService. AppState publiserer et samlet resultat etter vellykkede
lesinger, beholder samme eiers status ved feil, tømmer ved eierbytte og
avviser utdaterte svar. Profilens eksisterende synkflate viser lesefeil og
nytt forsøk når synkflaten er tilgjengelig. Release forblir localOnly;
den latente synkflaten er kompilert, ikke visuelt eller med VoiceOver testet
ved å åpne opplastingspolicyen.

Egenreview: ingen endret transaksjonsgrense, hendelsesformat, skjema,
eierskap eller domeneopplasting. Views gjør fortsatt ingen IO. Kun eksisterende
appomfattende statuskoordineringsansvar er endret i AppState.
Det er ikke gjort en full revisjon av køskriving, transportuttak eller retry-
timerens neste-dato-lesing. Manuell utkast-/VoiceOver-QA forblir utsatt.

Sluttkontroll: `/tmp/MatLoggQueueAdmin-state-suite-20261126.xcresult`
bekrefter 16 beståtte testmetoder / 19 parameteriserte utførelser i
SyncRetryTests, inkludert diagnosticsFailureRetainsSameOwnerAndRetryClearsError.
Den nye status-testfilen gir ikke lenger unlink-advarselen. Suiten logger
fortsatt en tilsvarende advarsel fra den uendrede localOnly-testens local.sqlite;
dette er testopprydding, ikke påvist skade på brukerdata, og er ikke rettet her.
En tidligere enkelttestkjøring (`...-state-final-20261126.xcresult`) valgte
null tester og regnes uttrykkelig ikke som verifisering.

Skills: offline-sync, ios-swiftui, product-design og qa-release for status/
feilpresentasjon; backend-api for legacy-beslutningsgrunnlaget. Ingen ny
produktfunksjon, auth-endring, produksjonshemmelighet eller utrulling.

## Tilbakeføring på unified-logging – 27. november 2026

Kandidat: `cbc25dd` med lokale endringer. Opprinnelig navigasjon er gjenopprettet;
samlet Loggfør beholdes og lukkes etter logging. Seks navigasjonsfiler er
kontrollert byte for byte mot `cbc25dd^`. `git diff --check` bestod.
`xcodebuild build-for-testing -project MatLogg.xcodeproj -scheme MatLogg
-destination 'generic/platform=iOS Simulator' -derivedDataPath
/private/tmp/unified-reversal-build CODE_SIGNING_ALLOWED=NO` bestod.
Dette er kompilering av app og tester, ikke kjørte tester. Ingen tilgjengelig
iOS-simulator-runtime; UI-smoke, visuell kontroll og VoiceOver gjenstår.
Berørte UI-tester bruker samlet skjerm med de opprinnelige fanene og lukking
etter logging. Ingen produksjonsutrulling eller endring av lagring/synk.

## Fysisk kontroll av tilbakeført navigasjon – 27. november 2026

Kandidat: `codex/unified-logging`, `cbc25dd` med lokale tilbakeføringsendringer,
`nonisolated`-retting av `HistoryValue.fingerprint` og oppdaterte UI-tester.
Debug på brukerens tilkoblede iPhone 17, iOS 27.3. Separat QA-identitet:
`com.nithusan.MatLogg.loggingqa20261127.MatLogg`, separate testbundle-ID-er,
appnavn «Spor Mat Loggfør QA». Signert application-identifier kontrollert;
ingen delte keychain-access-groups eller Helse-entitlements i dette QA-bygget.
Vanlig app og dens data ble ikke brukt. Bare syntetiske QA-data.

Målrettet `xcodebuild test`, fysisk destinasjon, xcconfig
`/private/tmp/UnifiedLoggingPhysicalQA.xcconfig`, DerivedData
`/private/tmp/UnifiedLoggingPhysicalQA`, parallel testing NO.
Resultatbundler i `/private/tmp/`: `unified-physical-20261127.xcresult`,
`unified-physical-recheck-20261127.xcresult`,
`unified-physical-final-20261127.xcresult`,
`unified-physical-cancel-20261127.xcresult`.

Bestått på telefonen:
- Alle fem menyhandlinger synlige, trykkbare og navigerbare ved største tekst.
- Samlet Loggfør viser søk, skanning, manuell registrering og gjenbruk.
- Direkte gjenlogging lukker arket; Angre gjennomføres på Hjem.
- Manuell Lukk returnerer til samlet skjerm og valgt dato på Hjem.
- Manuell lagring beholder valgt tidligere dato; inngang fra frokostkortet
  ble også kjørt fram til lagring og kontroll av dato/ny rad.

Fulltesten for manuell logging OG direkte redigering bestod én gang, men
stoppet ved åpning av `log-editor-scroll` i andre kjøringer (også fra kort).
Årsak ikke fastslått; dette er et ustabilt resultat, ikke full grønn QA.
Testoppsettet er rettet for Lukk/Ferdig, eksisterende QA-utkast og entydig
valg av trykkbar Forkast-knapp. Assertions for redigering er beholdt.
Skjermbilder av samlet Loggfør og største tekst er visuelt inspisert.
Faktisk kameradekoding, manuell VoiceOver og Helse-integrasjon er ikke testet.
Ingen commit, push eller produksjonsutrulling i denne kontrollen.

### Undersøkelse av ustabil redigeringsåpning – 27. november 2026

Samme kandidat (`cbc25dd` med lokale tilbakeføringsendringer og fingerprint-
retting), samme isolerte iPhone-QA-app og iOS 27.3 som ovenfor. Kun test-
diagnostikk ble lagt til i denne undersøkelsen; ingen appkode ble endret.

`testQuickLogManualRegistrationAndDirectHomeEditingKeepPastDate` bestod
først én diagnostisk kjøring, deretter tre repetisjoner med `-test-iterations 3`.
Repetisjonene har ingen skjermbildeinnsamling eller ekstra venting før trykket.
Alle åpnet redigering ved første trykk, flyttet varen til lunsj og beholdt dato.
Resultater: `/private/tmp/unified-edit-diagnosis-20261127.xcresult` og
`/private/tmp/unified-edit-repeat-20261127.xcresult` (3/3, TEST SUCCEEDED).
Før-trykk-skjermbildet fra første kjøring viste varen synlig over bunnmenyen;
dette utelukker ikke annen geometri/timing i de tidligere feilede kjøringene.

Testen lagrer nå skjermbilde etter første trykk og hierarki hvis redigering
ikke åpnes. Et diagnostisk andretrykk endrer ikke beståttkravet: første trykk
må fortsatt åpne redigering. Ingen assertions er fjernet eller svekket.

Konklusjon: tidligere feil ble ikke reprodusert i fire nye kjøringer.
Årsaken er fortsatt uavklart; timing/automatisering er en hypotese, ikke en
bekreftet forklaring eller dokumentert feilretting. Ingen spekulativ endring
av presentasjonsmodellen. Tidligere feilede resultater ovenfor beholdes.

## Main inn i unified-logging – 27. november 2026

Grunnlag: tilbakeføring `1ea9f57` og `origin/main` `dc10200`, med lokale
mergeoppløsninger og datorettingen nedenfor. Samme separate iPhone 17 /
iOS 27.3 QA-identitet og syntetiske data som fysisk kontroll ovenfor.
Lokalt prosjektoppsett for QA holdes utenfor committen; ordinære entitlements
endres ikke. Første signeringsforsøk med ordinært oppsett stoppet før tester.

60 tester i sju suiter bestod: FoodSearchTests, FoodSearchLoadingTests,
FoodPackageMetadataTests, DomainReadFailureTests, DomainReadFlowTests,
HistoryReadFailureTests og HistoryReadViewModelTests. Resultat:
`/private/tmp/unified-main-merge-qa-20261127.xcresult`.
Samme kjøring bekreftet paknings-/generisk matsøk og manuell logging/redigering.

UI-kontrollen avdekket en reell datonullstilling ved retur fra Profil til Hjem.
Dato nullstilles nå ved profilbytte, ikke hver gang Hjem blir synlig.
Profiltesten feilet før retting på datoassertionen. En senere testfeil traff
Søk under den store bunnmenyen; testhelperen krever nå at hele kontrollen er
synlig over den faktisk målte bunnmenyen. Manuelltesten venter på lukket
kvittering og synlig rad før første trykk. Første-trykk-assertionen er beholdt;
årsaken til historiske tapte trykk er fortsatt ikke endelig bevist.

Beståtte kontroller av sammenslått kandidat, etter relevante rettinger:
- Samlet Loggfør, lukking og Angre:
  `/private/tmp/unified-main-merge-final-20261127.xcresult`.
- Paknings-/generisk søk:
  `/private/tmp/unified-main-merge-qa-20261127.xcresult`.
- Profil → lagrede måltider → Hjem med bevart dato ved største tekst, samt
  manuell logging fra tidligere dags frokostkort, første-trykk-redigering og
  flytting til lunsj: `/private/tmp/unified-main-viewport-20261127.xcresult`
  (2/2, TEST SUCCEEDED).

Samlet målrettet resultat: 60 enhetstester og fire UI-flyter bestod på fysisk
iPhone over de avgrensede kjøringene. Hele testpakken, manuell VoiceOver,
faktisk kameradekoding og Helse-integrasjon er ikke kontrollert på kandidaten.
Ingen utrulling eller synkaktivering. `git diff --check` bestod.

## PR-forhåndskontroll – 27. november 2026

PR #10 sammenligner codex/unified-logging med main. Utvidet fysisk kontroll
startet CI sine åtte UI-smoketester samt gjenbruk, utkast og to porsjonstester.
Resultatlogg: `/private/tmp/unified-pr-preflight-20261127.log`.

Før telefonen ble utilgjengelig, fant kjøringen foreldede forventninger:
Lukk i det tidligere valgarket, Ferdig for tastatur i samlet Loggfør, eksakt
kort utkastetikett og gammel plassering av Forkast. Manuell strekkodevalidering
og lokal demostrekkode med logging bestod i denne kjøringen. Resterende
scenarioer kan ikke oppgis som bestått; enhetskommunikasjonen ble brutt.

Rettelsene beholder Ferdig som tastaturhandling i ordinært søk/onboarding,
bruker Skjul tastatur i samlet Loggfør, tilpasser testene til menyen for
utkastvalg og lukking etter gjenlogging, og bruker Hjems radidentiteter og
frokostkort i porsjonstestene. Funksjonelle assertions for mengde, opprinnelig
registrering, persistens og Angre beholdes.

`xcodebuild build-for-testing` med generic/platform=iOS, samme separate
QA-xcconfig og DerivedData som ovenfor bestod etter hovedrettelsene.
Logg: `/private/tmp/unified-pr-final-build-20261127.log`.
PR-en står som utkast mens CI og de siste runtime-kontrollene avklares.
Historiske grønne resultater erstatter ikke kontroll av de nye testendringene.

## PR #10 – øvre synlighetsgrense i UI-smoke, 27. november 2026

CI-run `46036510669` på `b5f9c9e` kjørte åtte UI-tester: sju bestod, mens
`testMealRoomLogsAndEditsFoodForSelectedPastDay` feilet i revealDiaryElement.
Loggen viser gjentatte forsøk på å rulle fram `day-navigation-date` før
assertionen på linje 572 feilet. Hjelperen krevde minY >= 100, selv for
Hjems datoheader som normalt ligger høyere. Dette kunne ikke løses ved rulling.
CI-resultatpakken ble hentet til `/private/tmp/pr10-ci-ui-smoke`; ingen
feilvedlegg kunne eksporteres, så det foreligger ikke CI-skjermbildebevis.

Øvre grense følger nå tilgjengelig statuslinjes nedre kant (44 pt fallback),
mens isHittable og kravet om at hele kontrollen ligger over faktisk bunnmeny
beholdes. Appkode, lagring og funksjonelle testassertions er uendret.
`xcodebuild build-for-testing` mot generic iOS med separat QA-oppsett bestod;
logg `/private/tmp/pr10-visibility-build.log`. Ingen lokal simulator-runtime
eller tilkoblet iPhone var tilgjengelig for runtime. Ny CI-kjøring kreves for
å bekrefte rettelsen; tidligere feilresultat er beholdt.

## Siste review av PR #10 – lesefeil i Nylig brukt, 27. november 2026

Siste gjennomgang fant at samlet Loggfør ikke viste QuickLogViewModel sin
errorMessage eller ga retry for loadQuickChoices. Den automatiske reviewen
på `6a9fd01` rapporterte samme P1-funn i discussion_r4722493498.

Samlet Nylig brukt viser nå modellens loading/feil og en retry som laster
hurtigvalgene fra riktig kilde. Tomtilstanden vises bare etter vellykket
fullført lesing. Eksisterende innhold for samme kontekst kan beholdes sammen
med synlig feilstatus; ViewModel-eierskap, request-ID og lagring er uendret.

En DEBUG-fixture injiseres bare i QuickLogViewModel med eksplisitt
`--quick-choices-read-failure-qa`. Ordinær søkemodell bruker fortsatt den
virkelige repository-implementasjonen. Fixturen feiler første hurtiglesing,
bruker deretter ekte QA-lager og endrer ikke lagrede data.
`DomainReadFailureUITests/testUnifiedRecentReadFailureShowsErrorAndRetryRecovers`
kontrollerer synlig feil, fravær av falsk tomtilstand og recovery med retry,
og er lagt til UI-smoke i CI. Ingen regresjonsassertions er fjernet.

App og testmål kompilerer med build-for-testing generic iOS i separat
QA-konfigurasjon: `/private/tmp/pr10-recent-read-build.log`, TEST BUILD SUCCEEDED.
Ny runtime-verifisering i CI gjenstår før sammenslåing. Verken lokal simulator-
runtime eller fysisk iPhone var tilgjengelig for en før/etter-UI-kjøring.

## Build 4-regresjoner og Release-sperre – 27. november 2026

Kandidat: codex/fix-release-account-config, basert på main 48b9c73, med lokale
endringer. Ingen ekte konto-, nøkkelring- eller domenedata kopieres til repoet.

Utført før CI/runtime:
- Seks Python-regresjoner bestod: manglende/tomme/uutvidede verdier,
  HTTPS/callback, offentlig anon/publishable kontra servernøkkel, Debug versus
  Release, ferdig plist og fravær av nøkkelverdier i validatorens utdata.
- Validatoren avviser det faktiske utløpte build 4-arkivet og godtar build 3.
- Et faktisk xcodebuild Release-build med tom kontokonfigurasjon feilet i den
  nye byggfasen med eksplisitte feil for URL/nøkkel. Ikke bare testet som script.
  Logg: /private/tmp/ReleaseGuard-missing-build.log.
- Samme Release-build med eksisterende korrekt lokalt oppsett bestod.
  Logg: /private/tmp/ReleaseGuard-valid-build.log. Ingen arkivering eller opplasting.
- Debug-app og testmål kompilerte i separat QA-prosjekt.
  Logg: /private/tmp/ReleaseGuard-Debug-build.log.

Nye runtime-regresjoner:
- AuthViewModelTests/missingConfigurationDoesNotCreateLocalProfile: manglende
  kontooppsett gir feil uten ny profil/onboarding.
- AuthViewModelTests/misconfiguredUpgradePreservesAccountMarkersAndStoredLogs:
  ekte disponibel UserDefaults-suite og SQLite bevarer konto-ID, fullført
  onboarding og matlogg over feilkonfigurert oppstart og korrigert gjenåpning.
- MatLoggUITests/testMisconfiguredUpgradeDoesNotReplaceExistingData: oppretter
  en syntetisk rad i QA-appen, avslutter, starter med manglende kontooppsett,
  krever stoppmelding uten onboarding/logging, og bekrefter samme rad/innhold
  etter korrigert oppstart. Inngår i CI-smoke. Dette er simulert oppdatering
  over appstarter; ikke distribusjon av to faktisk signerte TestFlight-binarier.

Et forsøk på lokal før-rettelse-runtime kunne ikke starte fordi QA-iPhonen
var utilgjengelig; ingen før/etter-runtime er derfor påstått. CI må bekrefte de
nye runtime-testene. Simulator-runtime er ikke installert lokalt. Ekte build 3
og brukerens data på telefonen er ikke endret av testene.

CI bruker Config/Supabase-QA.xcconfig med syntetisk offentlig nøkkel og reservert
.invalid-vert. Dette unngår ekte kontotjenester under Debug-onboardingtester;
Release-validatoren avviser den konfigurasjonen. View → ViewModel → Repository,
eierskap, lokale transaksjoner og localOnly-policy er bevart.

## Avgrenset retry i navnesøk – 28. november 2026

Kandidat: `codex/fix-product-search`, base `39aa309` med lokale endringer.
`ProductNameSearchRetryTests` dekker maksimalt tre forespørsler, 1/3-sekunders
backoff, HTTP-/transportfeil, `Retry-After` (sekunder og HTTP-dato), tidsbudsjett
og avbrytelse under venting. `FoodSearchRequestLifecycleTests` dekker gjentatte
trykk, utdaterte feil og nullstilling av status når skjermen forlates.
`FoodSearchLoadingTests` har også regresjon for at siste avbrutte konsument
stopper providerarbeidet; eksisterende test for delt søk beholdes.

Utført: 12 tester i de to nye suitene bestod i et midlertidig macOS SwiftPM-
harness. HTTPClient, FoodSearchViewModel og DelayedActivity ble kopiert fra
kandidaten; ViewModel brukte testdobler for uendret katalog, indeks og lagring.
Regresjonen for gjentatte trykk feilet med to forespørsler mot opprinnelig
ViewModel og bestod med rettelsen. `xcodebuild build-for-testing` for scheme
`MatLogg`, `generic/platform=iOS Simulator`, `CODE_SIGNING_ALLOWED=NO` bestod,
inkludert kompilering av eksisterende suiter og ny repository-test.
`git diff --check` bestod.

Ingen tilgjengelig simulator-runtime: iOS-runtime, repository-integrasjon,
visuell kontroll med stor tekst/bunnmeny og manuell VoiceOver er ikke utført.
Rå bevis ligger under `/tmp/matlogg-search-*.log`; ingen produksjonsutrulling.
Skills: product-review, product-design, ios-swiftui, backend-api og qa-release.
Arkitekturvurdering: View → ViewModel → repository → HTTP beholdes;
retry ligger ved HTTP-grensen, presentasjonsstate i ViewModel og avbrytelse
av delte forespørsler i repository. Lokal lagring og synkpolicy er uendret.

### Fysisk oppfølging av søke-retry – 28. november 2026

Samme base `39aa309` og lokale søkeendringer, med Debug-QA-fixture,
app-root-injeksjon, UI-tester og testtilpasningen nedenfor. Xcode 27.2,
iPhone 17, iOS 27.3 (24C5049f), Debug. Separat app
`com.nithusan.MatLogg.searchqa20261128.MatLogg` («Spor Mat Søk QA»), egne
unit-/UI-testbundle-ID-er og ingen delte nøkkelringgrupper. Generert
application-identifier og Info.plist ble kontrollert før UI-kjøringen.

- **80 enhetstester i fem suiter bestod fysisk**, inkludert de to nye suitene,
  FoodSearchLoadingTests, FoodSearchTests og ProductSearchTests. Resultat:
  `/tmp/matlogg-search-device-unit-final.xcresult`.
- Første kjøring avdekket at olderSameQueryResponseCannotReplaceNewerSearch
  forutsatte at gjentatt submit startet en ny forespørsel. Testen avbryter nå
  eksplisitt før den starter samme søk igjen. Assertions om at det nyere svaret
  beholdes er uendret; egen regresjon verifiserer at gjentatt submit ignoreres.
- **Åtte UI-tester bestod fysisk**: vanlig lokalt søk/åpning/logging,
  tilgjengelige søkekontroller ved største tekst, gjenoppretting etter to 503,
  vedvarende 503 og manuell retry, samlet tidsgrense, endret søkeord,
  navigasjon bort og gjenoppretting med største tekst. Resultat:
  `/tmp/matlogg-search-device-ui.xcresult`.

ProductSearchRetryQAFixture injiserer syntetiske HTTP-svar i den faktiske
API/repository/ViewModel-kjeden. Den krever både Debug, eksakt QA-bundle-ID
og `--product-search-retry-qa`. Ingen ekte serverfeil eller driftsgaranti hos
Open Food Facts er verifisert av disse UI-testene.

Eksporterte skjermbilder ble inspisert: normal tekst viser rolig status og
bevarer lokale treff ved venting/feil. Ved Accessibility XXXL tar den
eksisterende bunnmenyen mye plass; statusen er delvis utenfor første synlige
utsnitt. Funksjonell UI-test ved største tekst er derfor ikke full visuell
godkjenning av layouten. Bunnmenyen ble ikke endret i denne feilrettelsen.
Manuell VoiceOver gjenstår. Skjermbilder ligger utenfor repoet i
`/tmp/matlogg-search-screenshots`; ingen produksjonsdata eller artifacts er lagt
i repoet. Vanlig appcontainer ble ikke brukt. Ingen produksjonsutrulling.

Arkitektur og local-first-policy er gjennomgått igjen: QA-injeksjonen skjer
ved app-roten, HTTP-fixturen utfører ingen domeneskriving, og retry endrer
ikke eierskap, transaksjoner eller synkpolicy. Skills: ios-swiftui,
backend-api, product-design, product-review og qa-release.

### Review-oppfølging: avgrens retry-UI-suiten til QA

Kandidat: `5ffce5e` med lokal endring i ProductSearchRetryUITests.
`setUpWithError()` hopper nå over suiten med XCTSkip før appoppstart dersom
testbundle-ID ikke er `com.nithusan.MatLogg.searchqa20261128.MatLoggUITests`
eller bygget ikke er Debug. Ved riktig oppsett starter testene eksplisitt
`com.nithusan.MatLogg.searchqa20261128.MatLogg`. Standard scheme/testkjøring
kan dermed ikke falle tilbake til ekte nettverkskall i denne suiten.

Verifisert 28. november 2026: Den faktiske setUpWithError-metoden ble kopiert
uendret til et midlertidig macOS XCTest-harness. Feil bundle-ID ga én skipped
test uten å kjøre testkroppen; eksakt QA-ID ga én bestått test med testkroppen
utført. iOS Simulator build-for-testing bestod med både standardoppsett og
QA-xcconfig, CODE_SIGNING_ALLOWED=NO. `git diff --check` bestod.
Logger: `/tmp/matlogg-search-gate-default.log`,
`/tmp/matlogg-search-gate-isolated.log`,
`/tmp/matlogg-search-gate-build.log` og
`/tmp/matlogg-search-gate-isolated-build.log`.

iPhonen var utilgjengelig og simulator-runtime manglet. Brukeren ba om å
fortsette uten fysisk kjøring; ny iOS-runtime/UI-kjøring er derfor ikke utført.
De tidligere 80/8 fysiske resultatene gjelder kandidaten før denne testrettelsen.
Ingen app-/domenekode eller arkitekturgrense endres; QA-isolasjonen beholdes.
Skills: ios-swiftui og qa-release. Tidligere åpne visuelle/VoiceOver-punkter
står ved lag.

### Stabilisering av eksisterende oppgraderingstest

På `7336fbe` bestod UI-smoke i push-kjøring 46175265497, mens PR-kjøring
46175269595 fikk timeout i testMisconfiguredUpgradeDoesNotReplaceExistingData.
Loggene viste 18 rullebevegelser i begge kjøringer. Den grønne testen tok
122,8 sekunder; den røde nådde 180-sekundersgrensen mens revealDiaryElement
kontrollerte/rullet etter den opprinnelige rad-ID-en etter korrigert oppstart.
Blokkeringsskjermen for manglende kontooppsett var allerede kontrollert.
Resultatpakken bekreftet timeout som eneste feil; det er ikke påvist datatap.

Testen venter nå høyst ti sekunder på hver av de to registreringsradene,
uten å kreve full visuell plassering før ID og innhold leses. Den eksakte
opprinnelige rad-ID-en og identisk label kontrolleres fortsatt etter omstart,
og kontrollene av blokkert oppstart beholdes. Ved manglende rad feiler testen
og stopper. Delt rullehjelper, øvrige tester og CI-tidsgrenser er uendret.

Verifisert: iOS Simulator build-for-testing (MatLogg, standard Debug,
generic/platform=iOS Simulator, CODE_SIGNING_ALLOWED=NO) og git diff --check
bestod. Bygglogg: `/tmp/matlogg-pr12-persistence-build.log`.
Ny iOS-runtime-kjøring er ikke utført lokalt; simulator-runtime mangler og
brukeren har bedt om å fortsette uten fysisk kjøring. Ny CI-kjøring kreves
for å bekrefte at timeouten er eliminert. Skills: ios-swiftui og qa-release.
Arkitekturvurdering: bare UI-testens venting endres; appkode, local-first,
eierskap, lagring og transaksjonsgrenser berøres ikke.

### Oppfølging av rad som ikke var materialisert – 29. november 2026

Omkjøring 2 av PR-jobb 46182685099 på `bed72da` bestod oppstart-/lesefeiltesten,
men oppgraderingstesten fant ikke brødraden før omstart. Resultatpakken
(artifact 15281681333) viser valgt tom testdag med 98 kcal i dagsoversikten,
som samsvarer med testbrødets 37,5 g ved 260 kcal/100 g. Tilgjengelighetstreet
inneholder tom frokost, lunsj og middag, men ikke Snacks-seksjonen eller
registreringsraden. Listen materialiserer ikke nødvendigvis rader utenfor
utsnittet. AppState velger dessuten måltid etter klokkeslett, med Snacks fra
klokken 21; testen lot tidligere dette valget styre plasseringen.

Testen velger nå Frokost eksplisitt i den eksisterende produktflyten og
kontrollerer at måltidsknappen er valgt. Bare dette testkallet bruker det nye,
valgfrie måltidsargumentet. Dersom forventet rad ennå ikke finnes, rulles
selve dagslisten oppover høyst fire ganger, med korte eksistensventer.
Det kreves fortsatt ikke at hele raden er visuelt over bunnmenyen.
Manglende rad gir screenshot og testfeil; samme opprinnelige rad-ID,
identisk innhold og blokkert oppstart kontrolleres fortsatt. Ingen tidsgrenser
eller CI-kontroller er utvidet eller fjernet.

Verifisert: Simulator build-for-testing (standard Debug, generic iOS Simulator,
CODE_SIGNING_ALLOWED=NO) og git diff --check bestod. Logg:
`/tmp/matlogg-pr12-deterministic-meal-build.log`. Ny runtime-verifisering
krever CI; lokal simulator-runtime mangler, og fysisk kjøring er fortsatt
utelatt etter brukerens instruksjon. Nytt resultat skal ikke utledes fra
tidligere grønne kjøringer. Appkode, lagring, eierskap og synkpolicy er
uendret. Arkitekturvurdering: bare testens UI-valg og radlokalisering endres.
Skills: ios-swiftui og qa-release.

### Måltidsdeling og klistremerker – 29. november 2026

Kandidat: `codex/meal-share-sticker`, base `39aa309ad98e2ae7eba0c7bbda3a77291f3a8007`, med ucommittede endringer.
SHA-256 for sorterte endrede Swift-stier + NUL + filinnhold + NUL:
`2e2fef830f37f267fb919bdc8a74d0f9ce2387424f53180c49095969845db2d1`. Omfatter app, enhetstester og UI-tester, inkludert de to nye filene.
Miljø: macOS 27.3 arm64, Xcode 27.2 / Swift 6.4.2, iOS Simulator SDK 27.2.

Faktisk utført:

- `xcodebuild build-for-testing -project MatLogg.xcodeproj -scheme MatLogg -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/MatLoggMealStickerQA CODE_SIGNING_ALLOWED=NO`:
  **bestod**, inkludert kompilering av app og begge testmål. Sluttlogg:
  `/tmp/MatLoggMealSticker-build-final.log`. Dette er kompilering, ikke testkjøring.
- Native macOS-logikkharness med faktiske kildeutdrag for domenetyper,
  `SavedMealNutritionPreviewViewModel` og `MealShareViewModel`, med AppKit-adapter
  for UIKit og renderer-/lagringsdobler: **bestod**. Kontrollerte lagrede summer,
  utvalg, tomt utvalg og gjenoppretting, tittelisolasjon, skjulte kalorier,
  ugyldig næring, feil eier/dato, tom eksport, reset og preferansegjenbruk.
  Kilde/eksekverbar: `/tmp/MatLoggMealStickerLogicCheck.swift` og samme navn uten `.swift`.
- Native macOS-renderharness med faktisk `MealShareStickerView` og adaptere for
  farge og snapshot: **bestod** for lys/mørk tekst. PNG ble kodet og dekodet,
  og inneholder både alfaverdi 0 og synlige piksler over 200; begge 1080 × 450.
  Kilde: `/tmp/MatLoggMealStickerRenderCheck.swift`. Bilder:
  `/tmp/meal-sticker-light.png` og `/tmp/meal-sticker-dark.png`.
  Mørk variant visuelt inspisert. Dette er ikke iOS-renderbevis.
- `git diff --check`: **bestod**. Egen arkitekturgjennomgang: eksisterende
  repository-grense gjenbrukes via lastet Hjem-snapshot; Views har ikke IO eller
  summeringslogikk. Ingen domeneskriving, transaksjonsendring, synk-/backendendring
  eller ny opplasting. Eierskap/dato valideres, og generation-vern beholdes.

Nye/utvidede tester ligger i `MealShareTests`, `HomeOverviewViewModelTests`
og `MealShareUITests`, inkludert Hjem → klistremerke og største tekststørrelse.
**Ved første kontroll, før fysisk QA nedenfor:** iOS-testene og UI-smoke var ikke kjørt. `simctl list devices available` viste
ingen tilgjengelig runtime; iOS 18.6 står som utilgjengelig. Manuell VoiceOver,
lagringstillatelse og faktisk PNG-overføring/innsetting i sosialapp på fysisk
QA-iPhone gjenstår. Ingen bestemt sosialapp er verifisert støttet, og dette er
ikke en produksjonsgodkjenning. Aktuelle målrettede suiter ved tilgjengelig
QA-simulator: `MealShareTests`, `HomeOverviewViewModelTests`,
`SavedMealNutritionPreviewTests`, `SavedMealDetailTests` og `MealShareUITests`.


#### Oppfølgende fysisk QA – 29. november 2026

Utført på iPhone 17 med iOS 27.3, Xcode 27.2, scheme `MatLogg` / Debug.
Brukeren autoriserte fysisk testing og fullførte nødvendige Face ID-dialoger.
Separat app «Spor Mat Deling QA» med bundle-ID
`com.nithusan.MatLogg.MealShareQA20261129.MatLogg` og separate testbundle-ID-er.
Signerte entitlements ble kontrollert: separat application-identifier, ingen
felles keychain-access-groups eller appgrupper. Eksisterende Spor Mat-installasjon
ble ikke brukt. UI-testene startet med syntetiske demodata; ingen reell konto
eller server-/synkendring. Lagringstestene la til syntetiske bilder i Bilder.

Kandidat: samme basecommit som ovenfor med ucommittede endringer.
App- og enhetstestkoden ble ikke endret under fysisk QA; bare UI-testhjelpere ble
rettet. SHA-256 med samme sti/NUL/innhold/NUL-metode som ovenfor:

- App + enhetstester: `1d325e1c31616e31c942add200b2b0725c07bf5089d919036b64fc610c04f578`.
- UI-tester: `58eee457de84d9faf78b72527e1134ca4118399689de79e4042fb7a5521c0029`.
- Full kildemanifest og råbevis ligger utenfor repoet i
  `/tmp/MatLoggMealStickerPhysicalQA/candidate.json` og samme mappe.

Faktiske resultater:

| Kontroll | Resultat | Resultatbundle |
| --- | --- | --- |
| `MealShareTests`, `HomeOverviewViewModelTests`, `SavedMealNutritionPreviewTests`, `SavedMealDetailTests` | **25 tester i fire suiter bestod** | `unit.xcresult` |
| Klistremerke fra Hjem og kortstiler med største tekststørrelse | **2 UI-tester bestod** | `large-final.xcresult` |
| Lagring av kort og transparent klistremerke med alle makroer, innholdsvalg/gjenåpning, kortformater og Hjem-deling med utvalg | **5 UI-tester bestod** | `ui-final.xcresult` |

Alle bundler og tilhørende `.log`-filer ligger under
`/tmp/MatLoggMealStickerPhysicalQA/`. De to første radene ble kjørt med
`xcodebuild test`; siste rad med `xcodebuild test-without-building` mot samme
ferdigbygde kandidat. Kommandoene brukte fysisk iPhone som destinasjon (enhets-ID
utelatt her), separat `PhysicalQA.xcconfig`, isolert DerivedData og
`-parallel-testing-enabled NO`. Bare de angitte suitene/metodene ble kjørt.

Første UI-kjøring stoppet på menyknapper uten eksponert test-ID, Face ID for
Bilder, en varselbanner over systemdelingsarkets lukkeknapp og testbevegelser
som traff den faste handlingsflaten ved stor tekst. Mellomkjøringen bekreftet
vanlige flyter, men ikke begge stor-tekst-testene. Testene ble rettet til å
velge faktisk menynavn, vente på brukerens biometrigodkjenning, håndtere
varselbanner og rulle bare innenfor området over begge bunnknappene.
Ingen assertions om riktige verdier, valgte tilstander eller synlighet ble fjernet.
Lagringstestene setter og kontrollerer alle fem innholdsvalg før eksport.

PNG-transparens ble kontrollert på iPhone gjennom faktisk rendering,
PNG-koding/dekoding og alfapiksler i `MealShareTests`. Lagring i Bilder ble
bekreftet separat med appens suksesskvittering, også etter Face ID.
Eksporterte PNG-er og skjermbilder for vanlig/største tekst ble visuelt
inspisert. Tilhørende vedlegg/opptak holdes utenfor repoet; systemdelingsark
kan inneholde private mottakerforslag og varselbanner.

**Ved avslutning av denne første fysiske QA-runden gjenstod:** manuell VoiceOver og faktisk innsetting av det lagrede PNG-bildet
i valgt sosialapp, inkludert kontroll av gjennomsiktighet etter import. Oppfølging følger nedenfor.
Ingen sosialapp er verifisert støttet og ingenting er publisert eller sendt.
QA-appen beholdes på telefonen for videre kontroll. Dette er målrettet fysisk
QA, ikke en samlet produksjonsgodkjenning.


#### VoiceOver og Snapchat – oppfølging 29. november 2026

Samme isolerte QA-app, iPhone 17 / iOS 27.3 og basecommit som ovenfor.
Brukeren valgte Snapchat og presiserte at ingen Snap skulle sendes og ingen
private samtaler åpnes. Snapchat 14.33.1 ble kontrollert i kamera → Minner →
Kamerarull → forhåndsvisning → Rediger → klistremerkevelger → kamerarull.
Brukeren valgte selv de syntetiske QA-bildene fordi tredjepartsvelgeren bare
eksponerer nummererte bilde-ID-er. Ingen private bilder ble valgt av testen,
ingen samtaler eller mottakervalg ble åpnet, og ingenting ble sendt/publisert.

**VoiceOver-feil og retting:** Den automatiserte opplesingskontrollen fanget
at forhåndsvisningens generelle `accessibilityLabel` erstattet måltidsnavn og
næringsverdier. Faktisk tale før retting var bare «forhåndsvisning mot lys og
mørk bakgrunn» for dette elementet. `MealShareView` bruker nå `accessibilityHint`
for bakgrunnsforklaringen, slik at tekstinnholdet fortsatt leses.
Etter retting ble navn, kcal, protein, karbohydrater, fett og logo hørt i den
faktiske VoiceOver-teksten. Dette er en automatisert talekontroll, ikke en
fullført manuell vurdering av lytting, rotor eller gestbruk.

Den varige testen `testStickerVoiceOverReadsNutritionAndActions` starter ved
Lukk-knappen, kontrollerer makronavn og lagre-/delehandlinger gjennom faktisk
`XCUIVoiceOverService`-tekst, og slår VoiceOver av i XCTest-teardown.
Teardown brukes fordi en assertion med `continueAfterFailure = false` kan
avbryte testen uten å kjøre Swift-defer. Telefonen startet med VoiceOver av;
sluttstatus av ble også kontrollert med `devicectl`.
Testen er kompilator-/OS-avgrenset til tilgjengelig tale-API i Xcode 27.2 / iOS 27.
CI bruker Xcode 26.2, så bare denne nye testen skips der; eksisterende tester
og CI-konfigurasjonen er ikke svekket. Eldre Xcode-gren ble kildegransket,
men kunne ikke kompileres lokalt med en Xcode 26-installasjon.

Faktisk verifisering på oppdatert kandidat:

- Hjem → klistremerke → utvalg/tomt utvalg/gjenoppretting: **bestod** etter
  hint-rettelsen, i `snapchat/overlay-mode-and-voiceover-fix.xcresult`.
- VoiceOver før retting: **feilet**, med tilhørende talebevis i
  `snapchat/moved-overlay-and-voiceover-retry.log`.
- VoiceOver etter retting: **bestod**. Separat sluttkjøring av den ferdige testen
  med `xcodebuild test-without-building`, bare den angitte metoden:
  `voiceover-final.xcresult` / `voiceover-final.log`, **TEST EXECUTE SUCCEEDED**.
- `xcodebuild build-for-testing` for fysisk QA-destinasjon: **bestod** etter at
  midlertidige Snapchat-prober ble fjernet. Logg: `voiceover-final-build.log`.
- `git diff --check`: **bestod**. Hint-endringen er ren presentasjonsmetadata,
  uten IO, beregnings-, lagrings-, transaksjons- eller synkendring. De tidligere
  25 enhetstestene / sju UI-testene er historisk bevis for forrige kandidat;
  de ble ikke kjørt på nytt uten grunn under denne oppfølgingen.

**Snapchat-resultat: ikke godkjent for komplett makroklistremerke.** PNG-en kan
importeres som et eget Kamerarull-klistremerke, bevarer gjennomsiktighet og
kan flyttes uavhengig av bakgrunnsbildet. Men denne Snapchat-versjonen beskjærer
deler av tittelen og makroraden. Ett trykk på overlegget løste ikke dette.
Visuelle bevis ligger i `snapchat/overlay-and-voiceover.xcresult` og
`snapchat/overlay-mode-and-voiceover-fix.xcresult`; uavhengig flytting ble
kontrollert i `snapchat/moved-overlay-and-voiceover-retry.xcresult`.
Dette dokumenterer negativ kompatibilitet for denne importveien, ikke at alle
mulige Snapchat-arbeidsflyter er undersøkt. Et mulig neste forsøk er et
transparent lerret tilpasset Snapchats bildeformat; dette er ennå ikke testet,
besluttet eller implementert som produktvalg.

Bare det usendte syntetiske Snapchat-testutkastet ble forkastet via «Ikke lagre».
Sluttkontroll bestod: `snapchat/cleanup-only.xcresult` / `cleanup-only.log`.
De midlertidige eksterne UI-probene er fjernet fra repoet; probe-kilder og råbevis
ligger under `/tmp/MatLoggMealStickerPhysicalQA/snapchat/`. Mislykkede
mellomkjøringer der er bevart som diagnostikk, ikke rapportert som grønne suiter.
Råvedlegg kan inneholde tredjepartsgrensesnitt og holdes utenfor repoet.

Kandidatens nye SHA-256 (samme sti/NUL/innhold/NUL-metode):

- App + enhetstester: `ec4a7d90fee89ce50cdec73180587572d995242bbf998a46fcebd36a31542c09`.
- UI-tester: `fdeed500d4be52edecb36b8fcc23dbbbd78172524f1cd2925e84e24badf5ce8f`.
- Manifest: `/tmp/MatLoggMealStickerPhysicalQA/voiceover-candidate.json`.

Alle relative resultatstier over er under `/tmp/MatLoggMealStickerPhysicalQA/`.
Ingen produksjonsutrulling eller samlet releasegodkjenning er utført.
