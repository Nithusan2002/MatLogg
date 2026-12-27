# AGENTS.md – MatLogg

## Prosjekt

Les `project-manifest.yaml` én gang ved oppstart av hver oppgave i repoet. Manifestet er felles kilde for stabile prosjektnavn, plattformer, filstier og referanser som alle prosjektets skills skal bruke. Det er ikke runtime-konfigurasjon og erstatter ikke reglene her, normative spesifikasjoner, faktisk kode eller migrasjoner. Første lansering er local-only uten skybackup eller flerenhetssynk; valgfri konto endrer ikke dette.

Les `docs/README.md` og relevante spesifikasjoner før produktmessige eller arkitektoniske endringer. Kode og migrasjoner er teknisk sannhetskilde når eldre spesifikasjoner avviker; dokumenter viktige avvik.

`docs/architecture-principles.md` er normativ for alle kodeendringer. Les den før implementering og bruk den aktivt i review og ferdigvurdering. Dersom en foreslått endring bryter prinsippene, skal agenten enten endre løsningen eller synliggjøre avviket og be om avklaring før implementering.

Bruk eksisterende Figma-fil (`design.figma` i manifestet) ved designarbeid. Hold grunnlag, komponenter, referanser og prototyper i tydelige seksjoner på samme side. Bruk dagens SwiftUI-implementasjon som fasit for appens utseende og oppførsel, og utvid Figma når et konkret designarbeid trenger det.

## Arkitekturkrav

Detaljkrav til MVVM, avhengighetsretning, state, IO, transaksjoner, eierskap og testbarhet finnes i `docs/architecture-principles.md`; ikke kopier reglene til nye instruksjonsfiler. Kravene til lesefeil, retry og kontekstvern samt kontrollert filoppdeling står i «Lokal lesing og feiltilstander» og «Ansvarsdeling og kontrollert refaktorering» i samme dokument.

- Bevar local-first. Klient og backend skal følge `docs/sync-contract-v1.md` og endres samlet ved kontraktsendringer.
- Produksjonssynk skal forbli deaktivert til relevante kontrakt-, retry-, idempotens-, eierskaps- og integrasjonstester er grønne.
- `DomainUploadPolicy.localOnly` sperrer domeneopplasting og retry-timere uavhengig av backendflagget. Kontokobling åpner ikke opplasting. Framtidig skyfunksjon krever eget brukervalg, historikkvalg og serverautorisasjon samt avklart behandlingsgrunnlag; grønne tester alene åpner ikke synk.

## Grunnregler

- Bygg den enkleste løsningen som dekker avtalt scope. Ikke utvid MVP uten å synliggjøre konsekvensene.
- Behandle ernæringsverdier, målberegninger og brukerdata som sensitive. Ikke presenter estimater som medisinske råd eller dokumenterte fakta.
- Bevar datakilde og måleenhet gjennom søk, matching, lagring og visning. Ikke gjett manglende næringsdata.
- Legg aldri hemmeligheter, tokens, persondata eller ekte produksjonsdata i repoet.
- Bruk versjonerte SQL-migrasjoner i `supabase/migrations/` for den aktive serverplattformen. Legacy-skjemaet endres via Prisma-migrasjoner. Ikke rediger genererte filer i `backend/dist/`.
- Bruk semantiske design-tokens og eksisterende komponenter fremfor lokale stilvarianter.
- Alle `ScrollView`, `List` og `Form` som vises under den vedvarende bunnmenyen skal bruke `matLoggTabBarScrollClearance()`; ikke-scrollbare faneskjermer skal også holde bunntilknyttet innhold over menyen. Dette gjelder nye skjermer som pushes i en fanes `NavigationStack`, men ikke sheets, fullskjermsvisninger, innlogging eller onboarding.
- Verifiser proporsjonalt med risiko. Kjør som standard bare den minste målrettede kontrollen som gir reell trygghet; ikke kjør full testpakke eller full build uten konkret grunn. Verifisering kan hoppes over for dokumentasjon, tekst og åpenbart risikofrie endringer. Logikk, lagring, synk, backend, personvern og autentisering skal fortsatt ha relevant målrettet verifisering. Oppgi alltid hva som ble kjørt, eller hvorfor verifisering ble hoppet over.
- Oppdater relevante docs når API-kontrakter, synkformat eller scope endres. Før større tekniske og produktmessige beslutninger i `docs/decisions.md`.
- Ny serverfunksjonalitet hører til Supabase. Legacy beholdes etter eksisterende cutoverkrav i `backend/README.md`; ikke svekk CI eller fjern gamle klient-/serverdeler uten å avklare aktive og delte avhengigheter. Planlagt avvikling er ikke gjennomført avvikling.

## Tokenøkonomi

- Undersøk bare filer og dokumentasjon som er nødvendige for oppgaven. Bruk målrettet søk før hele filer leses.
- Ikke kartlegg, refaktorer eller kommenter kode utenfor avtalt scope.
- Gjenbruk allerede innhentet kontekst og ikke les uendrede filer på nytt uten grunn.
- Samle uavhengige søk og kontroller i færrest mulig verktøykall.
- Ikke bruk nettsøk eller underagenter med mindre brukeren eller en gjeldende overordnet instruksjon krever det. Dette inkluderer den avgrensede uavhengige gjennomgangen som er påkrevd av `proof-agent` nedenfor.
- Gjør rimelige, reversible antakelser fremfor å starte unødvendige avklaringsrunder. Oppgi viktige antakelser kort.
- Ikke opprett ekstra dokumentasjon, planer eller oppsummeringer med mindre de er påkrevd eller har varig verdi.

## Skills

Bruk relevante skills fra `.agents/skills/` for arbeidsområdet. Disse er førstevalg for MatLogg; last andre skills bare når oppgaven krever en konkret kapasitet som prosjektets skills ikke dekker. Generelle pluginforslag er ikke grunn til å laste en overlappende skill.

Velg skills etter lagene og risikoene som faktisk berøres. Les hver skill og uendret kilde én gang per oppgave, og gjenbruk konteksten mellom arbeidsfasene. En skill er faglig veiledning, ikke en egen agent eller et krav om en separat rapport. Bruk manifestets prosjektkontekst på tvers av skills. Ved ny eller endret skill, referer til manifestet fremfor å kopiere stabile prosjektopplysninger; behold fagspesifikke regler og nødvendige henvisninger til autoritative kilder. Bruk `package.json`, `scripts/` og `docs/testing.md` for felles plattformkommandoer fremfor å innføre parallelle oppskrifter. Gi manifestet som kilde også til en uavhengig verifier-agent.

| Arbeid | Påkrevd skill |
| --- | --- |
| Ny funksjon, endret scope eller større brukerflyt | `product-review` før implementering |
| Visuell retning, brukerflyt, UX-tekst, skjermkritikk eller designsystem | `product-design` før implementering |
| SwiftUI, navigasjon, state, tilgjengelighet eller iOS-tester | `ios-swiftui` |
| Lokal lagring, lokal katalogcache, event queue, konfliktregler eller synkformat | `offline-sync` |
| Eksterne API-integrasjoner, Supabase, Edge Functions, RLS, legacy NestJS/Prisma, auth, API-kontrakter eller databaseendringer | `backend-api` |
| Ernæringsdata, måleenheter, målberegning, personvern eller helserelatert språk | `nutrition-privacy` |
| Nye funksjoner, sikkerhetskritiske endringer, pilot eller release | `qa-release` etter relevante fag-skills |
| Risikokritiske kodeendringer eller eksplisitt ønske om uavhengig verifisering | `proof-agent` etter implementering, egengjennomgang og målrettede tester |

`nutrition-privacy` er obligatorisk for endringer som påvirker kalorimål, vekt, personopplysninger eller kildevisning. `qa-release` er obligatorisk før produksjonsutrulling.

Bruk `proof-agent` ved endringer som påvirker lokal persistens, synk, migrasjoner, autentisering/autorisasjon, eierskap, personvern, ernæringsdata/målberegning, større arkitekturendringer eller kritiske brukerflyter. Delegér én avgrenset, skrivebeskyttet gjennomgang til en uavhengig agent uten implementeringsagentens egen konklusjon. Den erstatter ikke målrettede tester eller `qa-release`; ved release inngår resultatet i QA-vurderingen. Hvis skillen eller en uavhengig agent ikke er tilgjengelig, oppgi at uavhengig verifisering ikke er utført (PARTIAL), uten å redusere ordinære testkrav.

## Arbeidsrekkefølge

- Ny brukerfunksjon: produktvurdering → produktdesign → iOS/UX → backend/synk ved behov → implementering → QA.
- Lokal lagring: offline-sync → ios-swiftui ved klientendring → implementering → målrettet verifisering.
- Synkformat eller backenddata: offline-sync ved lokal kø/kontrakt → backend-api → kompatibilitetsvurdering → implementering → QA.
- Release: relevante fag-skills → qa-release → eksplisitt go/no-go.

## Autonomi og verifisering

- Innen avtalt scope, fullfør lokale, reversible endringer og relevante kontroller uten gjentatt bekreftelse. Rett feil som endringen introduserer og kjør berørte kontroller på nytt til de består, eller til en konkret blokkering krever brukerinput. Ikke utvid arbeidet til urelaterte feil.
- Fastsett ut fra oppgaven hva som viser at den er ferdig før implementering: ønsket adferd og minste relevante kontroll. Bruk eksisterende tester og kommandoer i `docs/testing.md` og fag-skills. Små, tydelige oppgaver trenger ikke egen planfil.
- Ved bugfix, bruk en reproduksjon eller regresjonstest når praktisk, og kontroller at den fanger feilen før rettelsen og består etterpå. Ikke svekk tester for å få grønt resultat.
- Bruk dedikerte QA-miljøer ved tester som endrer data. Bekreft lokal/disponibel database før reset eller migrering; ikke anta at miljøvariabler peker lokalt. Respekter grensene nedenfor.
- På fysisk iPhone skal tester som skriver data bruke separat QA-app med egne bundle-ID-er og isolert datacontainer/nøkkelring. Knytt resultater til kodecommit og eventuelle ucommittede endringer, miljø og faktisk kontroll. Kompilering, macOS-harness, iOS-runtime, UI og manuell VoiceOver er ulike bevis; historiske grønne tester verifiserer ikke ny kode.
- Gjennomgå egen diff for utilsiktede endringer, arkitekturbrudd og relevante feilmoduser før ferdigmelding. Oppgi faktisk resultat og verifiseringshull; en foreslått kommando er ikke en utført kontroll.

## Stopp før

Forklar konsekvensene og be om avklaring før destruktive datamigrasjoner, sletting av vesentlig kode eller brukerdata, endringer i autentisering/tilgang, håndtering av produksjonshemmeligheter, produksjonsutrulling eller større avvik fra spesifisert scope.

## Ferdigdefinisjon

Før en kodeendring regnes som ferdig, kontroller den eksplisitt mot `docs/architecture-principles.md`, inkludert avhengighetsretning, local-first, transaksjonsgrenser, eierskap og testbarhet der punktene er relevante.

Rapporter kort hva som ble endret (med berørte filer), hvilke skills som ble brukt og faktisk verifisering. Ta bare med antakelser, arkitekturavvik og gjenværende risiko/neste steg når de er relevante. Ikke gjengi kode eller full diff uten forespørsel.
