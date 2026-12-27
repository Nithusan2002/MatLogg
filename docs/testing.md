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
repoet. Behold regresjonstestene i kildekoden og før kandidatresultater internt.


## Demokatalog

Demomodus leser et avgrenset uttrekk fra Kassalapp API-et i
`MatLogg/Resources/demo-kassalapp.json`. Produktlenken for hvert EAN viser
beregningsgrunnlaget per 100 g. Produktbildene lastes fra de lenkene API-et
oppgir. Ved nettfeil bruker appen vanlig plassholder, mens søk, strekkoder og
matlogging fungerer fra den lokale katalogen. Bruk en dedikert simulator
ved presentasjonsopptak. Opptaksflagget nullstiller bare demodatabasen.


## Produktkatalog og eksterne API-er

Velg testene for den berørte kallstien. Bruk syntetiske responser ved
HTTP-grensen og repository-stubber for brukerflyt og lokal fallback.

| Område | Eksisterende tester på `main` |
| --- | --- |
| Responsmapping, manglende og valgfrie næringsverdier, tilberedning og kilde | [APIServiceTests](../MatLoggTests/APIServiceTests.swift) og [ProductSearchTests](../MatLoggTests/ProductSearchTests.swift) |
| Timeout, 429, `Retry-After`, tjenestefeil og kansellering | [ProductNameSearchRetryTests](../MatLoggTests/ProductNameSearchRetryTests.swift) |
| Lokal prioritet, cachealder, revalidering, fallback og deduplisering | [ProductSearchTests](../MatLoggTests/ProductSearchTests.swift) og [FoodSearchLoadingTests](../MatLoggTests/FoodSearchLoadingTests.swift) |
| Strekkodeformat og kontrollsiffer | [ProductBarcodeParserTests](../MatLoggTests/ProductBarcodeParserTests.swift) |
| SQLite-eierskap, næringshistorikk og fravær av synkhendelser ved katalogoppdatering | [BarcodeCatalogStorageTests](../MatLoggTests/BarcodeCatalogStorageTests.swift) |

Ved kontraktsendring, bruk representative fixtures mot leverandørens
dokumenterte format. Velg tilfellene som berøres, for eksempel tomt treff,
feil produktidentitet, manglende felt, faktisk null, ukjent enhet eller
ugyldig JSON. Ved endret fallback, retry eller caching, sjekk resultat
og antall kall, også der flere oppslag deler en forespørsel.

TestFlight-grenen `codex/kassalapp-testflight-search` har i tillegg
[KassalappNameSearchTests](../MatLoggTests/KassalappNameSearchTests.swift)
for søkeflyten, [ProductDetailImageTests](../MatLoggTests/ProductDetailImageTests.swift)
for bildene og [gatewaytester](../supabase/functions/tests/product-name-search.test.ts)
for begge oppslagene. Bruk dem fra den aktuelle beta-kandidaten. Ved endret
gatewaykontrakt eller kvote, velg relevante lokale Supabase-kontroller
nedenfor. En eventuell kontroll mot en faktisk leverandør kjøres separat
i et dedikert testmiljø med syntetiske data. Registrer hvilket miljø og
hvilken kontrakt testen bekrefter.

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
og UI-smoke-testene definert i `.github/workflows/supabase-ci.yml`.
Testfeil stopper jobben; det er foreløpig ingen prosentbasert gate. pgTAP og HTTP-/integrasjonstester
rapporteres som beståtte scenarioer, ikke som en felles kode-dekningsprosent.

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

## Supabase

Fra repo-roten:

```bash
npm ci
npm run supabase:start
npm run supabase:reset
npm run supabase:lint
npm run supabase:test
npm run functions:check
npm run functions:lint
npm run functions:test
```

`.github/workflows/supabase-ci.yml` starter disponibel lokal Supabase, kjører
lint, pgTAP, HTTP-/migrasjonskontroller, Deno check/lint/test og iOS-tester.
CI og lokal verifisering gjenbruker kommandoene i `package.json`. pgTAP dekker blant annet RLS,
grants, `auth.uid()`, kryssbrukerangrep, slettet profil og purge.

## Legacy-backend under cutover

Fra `backend/`:

```bash
npm install
npm run build
npm test
```

Pull requests som berører `backend/` kjører `.github/workflows/backend-ci.yml` via Merge CI:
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

## Merge CI – felles PR-port

`.github/workflows/merge-ci.yml` kjører på alle pull requests uten
workflow-nivåets filstifilter. `scripts/ci_gate.py` klassifiserer diffen mellom
base og testet merge-commit; sletting og begge sider av filflytting tas med.

- Gitleaks og regresjonstester for CI-porten kjøres alltid.
- iOS, Supabase og tilhørende konfigurasjon kjører eksisterende samlet
  Supabase CI, inkludert alle tidligere iOS-/serverkontroller.
- `backend/` kjører alle eksisterende legacy-kontroller; kontraktdokumenter
  velger både Supabase CI og Backend CI.
- `matlogg-web/` bygger landingssiden uten publisering.
- Rene dokumentasjons-/skill-endringer kan hoppe over tunge tester; endrede
  workflows, delte scripts og ukjente stier velger alle suiter konservativt.

Jobben `Required CI gate` må feile ved mislykket klassifisering, manglende
resultat, avbrutt/feilet påkrevd kontroll eller uventet skip. Den kan først
konfigureres som obligatorisk statuskontroll for `main` i GitHub Rulesets
etter at workflowen er publisert og faktisk PR-kjøring er verifisert.
Den er ikke en godkjenning for produksjonsutrulling eller synkaktivering.
Eksisterende push- og manuelle kjøringer beholdes.

Lokalt (ingen app-, database- eller produksjonsavhengigheter):

```bash
python3 -m unittest discover -s scripts/tests -p test_ci_gate.py -v
```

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
- med gjeldende lokal policy blir ventende hendelser liggende lokalt ved ny nettilgang
- ved testing av framtidig synk verifiseres sending ved overgang til nett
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

Oppgi testkommando, miljø, resultat og eventuelle kontroller som gjenstår.
Bruk simulator, lokal database eller en isolert QA-app med testdata ved tester
som skriver data. Kandidatresultater føres internt.

### Supabase-navnesøk for TestFlight

I et isolert Supabase-miljø, anvend navnesøksmigrasjonen og konfigurer
`KASSALAPP_NAME_SEARCH_API_KEY` på serveren før `product-name-search`
deployes. Bygg kandidaten med `KASSALAPP_NAME_SEARCH=YES` og bekreft at
ferdig Info.plist har `KASSALAPP_PRODUCT_IMAGES=YES` når kandidaten
bygges med dette flagget for TestFlight. Test at gyldige OFF-treff hopper over Kassalapp,
at en midlertidig OFF-feil gir høyst ett nytt forsøk, og at tomt eller
vedvarende feilet OFF-søk utløser Kassalapp. Test produktkortet med godkjent Kassalapp-bilde,
manglende og ubrukelig bilde, samsvarende strekkode, lokal bildeprioritet
og riktig kilde i bildevisning. Bruk `KASSALAPP_PRODUCT_IMAGES=NO` for App
Store-bygg inntil bruksrett er avklart. Avklar logglagring og publiser
oppdatert personverninformasjon før ekstern beta.

### Manuell iPhone-test av intern build 2.0 (10)

Arkivert 27. desember 2026 med scheme `MatLogg`, konfigurasjon `Release`,
Supabase Staging og både `KASSALAPP_NAME_SEARCH=YES` og
`KASSALAPP_PRODUCT_IMAGES=YES`. Standard Release-verdi for bildeflagget
er `NO`. Arkivet ble bygget fra den lokale bildekandidaten i
`Downloads/SporMat-Codex/testflight-kassalapp-images`. Appkilder, ressurser
og Release-prosjektinnstillinger ble sammenlignet med betabranchen.
SHA-256 for appens binærfil i det lokale arkivet
`f0511b8d13316457f54db24c6d403d3bb315178dd3c7be8c6a9d21563aabb39f`.

Brukeren bekreftet at alle tre kontroller besto på egen iPhone etter
oppdatering via intern TestFlight.

| Visning | Manuell iPhone-test |
| --- | --- |
| Produktkort | Kassalapp-bildet vises |
| Nylig logget | Kassalapp-bildet vises for en tidligere logget vare |
| Dagbok | Kassalapp-bildet vises på en dato fra før oppdateringen |

Ekstern TestFlight med butikkbildene krever avklart bruksrett og
oppdatert informasjon om bildeoppslag til testerne.

### Kandidat 2.0 (11) for ekstern TestFlight

**Bruksrett til butikkbildene er uavklart.** Kandidaten er klargjort
lokalt med bilder, og oppsett og informasjon til testerne om de
automatiske bildeoppslagene må gjennomgås før ekstern distribusjon.

Arkivet ble bygget fra appkoden i `0311798` med `MatLogg` og `Release`,
Supabase Staging, buildnummer `11` og begge Kassalapp-flaggene satt til
`YES`. Signatur og arkivets innstillinger ble verifisert. Staging ga
riktig bildelenke for seks av seks kontrollerte strekkoder. Den manuelle
iPhone-verifiseringen ovenfor gjelder build 10.

Ved godkjent ekstern test brukes vanlig App Store Connect-distribusjon
fra Xcode og en ekstern TestFlight-gruppe. Standard App Store-bygg har
`KASSALAPP_PRODUCT_IMAGES=NO`.
