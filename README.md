# Spor Mat

[![Supabase og iOS CI](https://github.com/Nithusan2002/MatLogg/actions/workflows/supabase-ci.yml/badge.svg?branch=main)](https://github.com/Nithusan2002/MatLogg/actions/workflows/supabase-ci.yml?query=branch%3Amain)
[![Testdekning – CI-rapporter](https://img.shields.io/badge/testdekning-CI--rapporter-blue)](https://github.com/Nithusan2002/MatLogg/actions/runs/51002907020#artifacts)
[![Lisens – All rights reserved](https://img.shields.io/badge/lisens-all%20rights%20reserved-lightgrey)](LICENSE)

Spor Mat er en norsk iPhone-app for matlogging, ernæringsoversikt og
oppfølging av egne mål. Matlogger, mål og profildata lagres på enheten i SQLite.
Du kan bruke appen uten konto og loggføre med lokale varer uten nett.
Skybackup og synk mellom enheter er foreløpig utilgjengelig.

`MatLogg` er fortsatt navnet på GitHub-repoet, Xcode-prosjektet og appens scheme.
Denne README-en beskriver `main`.

[Nettside og bildedemo](https://spormat.no/) · [TestFlight-beta](https://testflight.apple.com/join/zyjV4nHm) · [Personvern](https://spormat.no/personvern.html)

## Innhold

- [Funksjoner](#funksjoner)
- [Installasjon](#installasjon)
- [Brukseksempler](#brukseksempler)
- [API](#api)
- [Testing og dekning](#testing-og-dekning)
- [Prosjektstruktur](#prosjektstruktur)
- [Bidra](#bidra)
- [Lisens](#lisens)

## Funksjoner

- Loggfør mat og vann, rediger dagboken, og gjenbruk favoritter eller lagrede måltider.
- Finn mat med strekkode, navnesøk eller manuell registrering. Navnesøk bruker blant annet den medfølgende Matvaretabellen, mens oppslag i Open Food Facts krever nett.
- Følg mat, ernæring, vekt, skritt og treningsøkter i **Utvikling**. Apple Helse er valgfritt, med egne valg for å hente og dele data.
- Eksporter en lokal JSON-kopi av profildataene dine.

Se [gjeldende prosjektstatus](docs/current-state.md) for funksjoner og begrensninger.

## Installasjon

For å prøve appen på en iPhone med iOS 17 eller nyere, åpne
[TestFlight-invitasjonen](https://testflight.apple.com/join/zyjV4nHm) på telefonen.

### iOS-utvikling

Med tillatelse til å arbeide med kildekoden trenger du en Mac med Xcode og
en installert iOS-simulator. CI bruker Xcode 26.2. Appens minste
støttede iOS-versjon er 17.0.

```bash
git clone --branch main https://github.com/Nithusan2002/MatLogg.git
cd MatLogg
open MatLogg.xcodeproj
```

Velg scheme **MatLogg** og en iPhone-simulator i Xcode, og trykk **⌘R**.
For å kjøre på en fysisk iPhone må du konfigurere kodesignering i Xcode.
Lokal matlogging fungerer uten konto, API-nøkkel eller Supabase.

### Lokal Supabase

For arbeid med serverfunksjoner og kontointegrasjon trenger du Docker og
Node.js med npm. Kjør fra repo-roten med Docker i gang.

```bash
npm ci
npm run supabase:start
```

For å koble et Debug-bygg i simulatoren til den lokale instansen, opprett
den Git-ignorerte filen `Config/Supabase-Debug.xcconfig.local`. Bruk URL-en
og den offentlige klientnøkkelen som Supabase CLI viser ved oppstart.
`$()` lar Xcode lese URL-en uten å tolke skråstrekene som en kommentar.

```xcconfig
SUPABASE_URL = http:/$()/127.0.0.1:55321
SUPABASE_PUBLISHABLE_KEY = <lokal offentlig klientnøkkel>
```

Se [Supabase-oppsettet](supabase/README.md) for Auth, disponibel testdatabase
og miljøkonfigurasjon.

## Brukseksempler

### Loggfør og eksporter

1. Åpne **Loggfør**, velg et måltid og søk etter for eksempel `havregryn`.
2. Velg varen, angi mengden og lagre. Måltidet vises under **Hjem**.
3. Gå til **Profil → Innstillinger → Data og lagring → Eksporter data**
   for å lagre eller dele en kopi som JSON.

I et Debug-bygg kan du slå på **Demomodus** under **Profil** for å prøve
logging med en egen demoprofil og et medfølgende produktutvalg.

### Bygg fra terminalen

```bash
xcodebuild build \
  -project MatLogg.xcodeproj \
  -scheme MatLogg \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

### Forhåndsvis landingssiden

Fra repo-roten, med Node.js 22.12 eller nyere. Åpne den lokale adressen Vite
skriver ut.

```bash
cd matlogg-web
npm ci
npm run dev
```

## API

Supabase er serverplattformen for valgfri konto og de implementerte
synkfunksjonene. På `main` håndhever klienten `DomainUploadPolicy.localOnly`
og har backend-synk deaktivert. Innlogging endrer ikke opplastingspolicyen.

| Metode og sti | Tilgang | Formål |
| --- | --- | --- |
| `POST /functions/v1/sync-events` | Supabase access token | Tar imot inntil 50 hendelser per batch og returnerer aksepterte ID-er og eventuelle avvisninger. |
| `DELETE` eller `POST /functions/v1/delete-account` | Supabase access token | Ber om sletting av den innloggede kontoen. |
| `POST /functions/v1/purge-accounts` | Intern cron-hemmelighet | Prøver utestående kontoslettinger på nytt. |

Sjekk den lokale synkbryteren med en tom batch. Sett
`LOCAL_SUPABASE_KEY` til den offentlige klientnøkkelen og
`LOCAL_ACCESS_TOKEN` til et gyldig access token for en lokal testbruker.
Med standard lokal konfigurasjon svarer funksjonen `503 SYNC_DISABLED`.

```bash
curl -i http://127.0.0.1:55321/functions/v1/sync-events \
  -H "apikey: ${LOCAL_SUPABASE_KEY:?Sett lokal klientnøkkel}" \
  -H "Authorization: Bearer ${LOCAL_ACCESS_TOKEN:?Sett token for lokal testbruker}" \
  -H 'Content-Type: application/json' \
  --data '{"deviceId":"10000000-0000-4000-8000-000000000001","clientTime":"2026-01-01T12:00:00Z","events":[]}'
```

Se [synkkontrakt v1](docs/sync-contract-v1.md) for payload, idempotens og
retry. Se [katalogflyten på `main`](docs/specs/06-api-endpoints.md#gjeldende-katalogflyt-på-main)
for klientens oppslag i Open Food Facts og Matvaretabellen.
[NestJS og Prisma](backend/README.md) ligger i `backend/` for
kompatibilitetskontroll under overgangen til Supabase.

## Testing og dekning

Kjør en målrettet iOS-test fra repo-roten. Finn en installert simulator
med første kommando og erstatt `<simulatornavn>` i den neste.

```bash
xcrun simctl list devices available

xcodebuild test -project MatLogg.xcodeproj -scheme MatLogg \
  -destination 'platform=iOS Simulator,name=<simulatornavn>' \
  -only-testing:MatLoggTests/ProductBarcodeParserTests \
  CODE_SIGNING_ALLOWED=NO
```

Dekningsrapportene fra Supabase CI #233 ligger under **Artifacts** i hvert sitt forsøk.

- [iOS-dekning (`ios-unit-test-coverage`), forsøk 3](https://github.com/Nithusan2002/MatLogg/actions/runs/51002907020/attempts/3#artifacts)
- [Edge Functions-dekning (`edge-function-coverage`), forsøk 1](https://github.com/Nithusan2002/MatLogg/actions/runs/51002907020/attempts/1#artifacts)

For lokale målinger, databasetester og valg av testnivå, se
[testveiledningen](docs/testing.md).

## Prosjektstruktur

| Sti | Innhold |
| --- | --- |
| [`MatLogg/`](MatLogg/) | SwiftUI, ViewModels, repositories, SQLite og integrasjoner |
| [`MatLoggTests/`](MatLoggTests/) og [`MatLoggUITests/`](MatLoggUITests/) | Enhets-, integrasjons- og UI-tester |
| [`supabase/`](supabase/) | Edge Functions, SQL-migrasjoner og tilgangsregler |
| [`backend/`](backend/) | Legacy-backend med NestJS og Prisma |
| [`matlogg-web/`](matlogg-web/) | Landingsside og bildedemo |
| [`matlogg-legal/`](matlogg-legal/) | Personvern og juridiske tekster |
| [`docs/`](docs/README.md) | Produktspesifikasjoner og teknisk dokumentasjon |

Appen følger MVVM med lokal lagring bak repositories. Se
[arkitekturprinsippene](docs/architecture-principles.md) for ansvar mellom
lagene og [prosjektmanifestet](project-manifest.yaml) for sentrale
inngangspunkter.

## Bidra

Rapporter feil med steg for å gjenskape dem, forventet og faktisk resultat,
appversjon og iOS-versjon. Bruk syntetiske eksempler. [GitHub Issues](https://github.com/Nithusan2002/MatLogg/issues)

Avklar kodebidrag med prosjekteieren i tråd med [lisensen](LICENSE).
Etter avklaring:

1. Opprett en arbeidsgren fra `main`. Les [prosjektreglene](AGENTS.md) og
   [arkitekturprinsippene](docs/architecture-principles.md) før du endrer kode.
2. Hold endringen avgrenset. Oppdater berørt dokumentasjon ved endringer
   i kontrakter eller funksjonsscope.
3. Kjør relevante kontroller fra [testveiledningen](docs/testing.md).
4. Åpne en pull request mot `main` med en kort beskrivelse av endringen
   og hva du har verifisert.

## Lisens

© 2026 Nithusan. Alle rettigheter forbeholdt. Repoet er offentlig synlig for
portefølje og evaluering. Bruk, kopiering, endring og viderepublisering krever
skriftlig forhåndstillatelse fra rettighetshaveren. Se [LICENSE](LICENSE).
