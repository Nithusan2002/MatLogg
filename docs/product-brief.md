# Spor Mat – produktbrief

## Avgrensning etter tilbakeføring – 27. november 2026

Bunnmenyen og profilnavigasjonen er tilbakeført til Hjem, Søk, Loggfør,
Utvikling og Profil. Søk er fortsatt en egen fane. Loggfør beholder den
samlede skjermen med søk, skanning, manuell registrering og gjenbruk
(Nylig brukt, Favoritter og Lagrede måltider). Etter vellykket logging lukkes
arket; kvittering og Angre vises på underliggende skjerm. Arket bruker de
opprinnelige høydene på 66 prosent og full høyde. Dette erstatter tidligere
beslutninger om tre plasser i bunnmenyen, profil i fullskjerm og gjentatt
logging uten lukking. Lokal lagring, datakilder og synkpolicy er uendret.


Spor Mat het tidligere MatLogg. Tekniske navn og filstier beholdes ved navnebyttet.

## Gjeldende lanseringsscope – 3. oktober 2026

Første lansering lagrer domenedata bare på enheten: matlogger, vann, mål,
vekt, favoritter, egne produkter, lagrede måltider og bilder. Ingen skybackup,
kontobasert gjenoppretting eller flerenhetssynk tilbys. Valgfri Supabase Auth
og brukerinitierte eksterne katalog-/bildeoppslag beholdes.

`DomainUploadPolicy.localOnly` er eksplisitt ved app-roten og standard i alle
SyncEngine-initializers. Releasebygg har ingen policy som åpner opplasting.
Et backendflagg alene kan derfor ikke sende historikken. Køen beholdes atomisk
med domenedata, uten opplasting eller retry-timere. Kontokobling gir ikke
opplastingsgodkjenning. Framtidig skyfunksjon krever eget brukervalg,
historikkvalg, serverautorisasjon og nødvendige rettsgrunnlag før aktivering.

Status er «Lagret på denne enheten». Eksport er en JSON-kopi for innsyn/deling;
appen kan ikke importere den. iCloud-/Finder-restore er ikke demonstrert.
Data kan gå tapt ved avinstallering eller tap av telefonen.

Dette dokumentet beskriver produktets hensikt og avgrensning. Det er normativt
for produktretning, men ikke en oversikt over hva som allerede er implementert.
Se [gjeldende prosjektstatus](current-state.md) for faktisk status og
[MVP-spesifikasjonen](specs/01-mvp-scope.md) for detaljert scope.

## Produktløfte

MatLogg skal gjøre det raskt og rolig å registrere mat, forstå dagens inntak og
følge egen utvikling uten at brukeren er avhengig av nett.

Den viktigste gjentatte brukerjobben er:

> Jeg skal registrere det jeg har spist, med minst mulig friksjon og med tydelig
> informasjon om mengde, næringsverdi og datakilde.

## Problemet

Matlogging blir lett tidkrevende, moraliserende eller avhengig av uoversiktlige
datakilder. Norske brukere trenger en enkel arbeidsflyt med relevante matvarer,
forståelige enheter og kontroll over sensitive mål- og vektdata.

## Målgruppe

Første målgruppe er norske iPhone-brukere som ønsker enkel oversikt over mat,
energi og makronæringsstoffer. Produktet skal fungere både for brukere som har
konkrete mål og for brukere som ønsker en roligere logg uten synlige kalorier
eller progresjonsmål.

MatLogg er et logg- og oversiktsverktøy. Det skal ikke presenteres som medisinsk
behandling, diagnostikk eller individuell ernæringsfaglig rådgivning.

## Produktprinsipper

1. **Rask logging først.** Søk, skanning og gjenbruk av nylige eller lagrede
   matvarer skal være lett tilgjengelig.
2. **Local-first.** En gyldig registrering lagres lokalt med en gang. Manglende
   nett skal ikke hindre logging eller fremstilles som tap av data.
3. **Rolig og ikke-dømmende.** Språk og visualisering skal informere uten skam,
   alarmisme, press eller overdrevne helseløfter.
4. **Kilde og enhet bevares.** Dokumenterte, beregnede og brukeroppgitte verdier
   skal kunne skilles. Manglende næringsverdier skal ikke gjettes.
5. **Næringsverdier er kjernen.** Kalorier og tilgjengelige makroverdier vises
   konsekvent, mens mål, vektregistrering og personopplysninger er valgfrie.
6. **Personvern som standard.** Mat-, mål- og vektdata behandles som sensitive,
   samles inn med et tydelig formål og deles ikke unødvendig.

## Kjerneopplevelse

MatLogg har fem hovedinnganger:

1. **Hjem** – dagens status og måltider.
2. **Søk** – råvarer, produkter, favoritter og nylig brukt.
3. **Loggfør** – sentral handling for søk, skanning og manuell registrering.
4. **Utvikling** – personlig kortoversikt for mat og næring samt valgfri vektregistrering og historikk.
5. **Profil** – personlige detaljer, mål, trygghet, personvern, konto og synk.

Den sentrale kjerneflyten er:

```text
Åpne appen
  → velg eller behold foreslått måltid
  → søk, skann eller velg en kjent matvare
  → kontroller mengde, enhet, næringsverdi og kilde
  → lagre lokalt
  → få en kort kvittering og velg neste handling
```

## MVP

MVP-en prioriterer:

- valgfri konto med Apple; lokal bruk krever ikke konto. E-post/passord er
  deaktivert med `FeatureFlags.emailAuthenticationEnabled = false`
- onboarding for både lokal profil og konto
- dagsoversikt og fire måltider
- logging via søk, strekkode og manuell registrering
- norske råvarer fra Matvaretabellen og produktoppslag fra Open Food Facts
- eksakt mengde, måltid og dato
- favoritter, nylig brukt og skannehistorikk
- navngitte lagrede måltider for rask, eksplisitt gjenbruk
- lokal lagring og versjonert synkkø
- mål og valgfri vektregistrering
- valgfri lesing av skritt, vekt og treningsøkter for valgt dag, uke eller måned fra Apple Helse, uten opplasting eller endring av kalorimål
- synlig datakilde når brukeren ønsker det
- brukerinitiert lokal eksport av måltidskort og transparente makroklistremerker fra Hjem eller lagrede måltider
- eksport og sletting av brukerdata

Detaljert scope og prioritet finnes i
[MVP-spesifikasjonen](specs/01-mvp-scope.md). Ved konflikt med implementert
status gjelder [current-state.md](current-state.md) og kodebasen.

## Ikke del av første produksjonsklare leveranse

Følgende skal ikke innføres uten en ny produktbeslutning:

- sosial feed, venner, konkurranser eller gamification utover den diskrete loggerekkefunksjonen på Hjem
- medisinske anbefalinger eller automatiske behandlingsråd
- automatisk utfylling av manglende næringsverdier
- produksjonsaktivering av skrivetilgang til Apple Helse, treningsklokker eller andre helseintegrasjoner; lokal utvikling av frivillig Helse-eksport er godkjent separat
- annonser, abonnement eller andre inntektsflater
- omfattende oppskrifts- og måltidsplanlegging
- produksjonssynk før kontrakt-, retry-, idempotens-, eierskaps- og
  integrasjonstestene er grønne

## Tidlige suksessindikatorer

Før faste KPI-mål settes skal pilotmåling avklares med personvern og faktisk
samtykke. Nyttige produktsignaler er:

- brukeren fullfører sin første logging uten hjelp
- tiden fra åpnet loggføring til lokal lagring er kort
- søk eller skanning fører til en gyldig registrering
- brukeren kan fortsette å logge uten nett
- brukeren forstår hvilken kilde og måleenhet verdiene kommer fra
- kalorier og tilgjengelige makroverdier vises konsekvent
- feil kan rettes uten at allerede utfylt mengde eller måltid går tapt

## Viktigste risikoer

- feil eller ufullstendige næringsdata svekker tillit
- mål- og progresjonsvisning oppleves som dømmende eller helseskadelig
- eldre spesifikasjoner skaper avvik mellom forventning og implementasjon
- synk aktiveres før eierskap, retry og idempotens er tilstrekkelig testet
- valgfri analyse eller krasjrapportering tas i bruk uten gyldig samtykke og
  oppdatert juridisk tekst
