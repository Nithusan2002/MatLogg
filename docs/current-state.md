# Gjeldende prosjektstatus

Spor Mat er en norsk iOS-app for matlogging, ernæringsoversikt og oppfølging
av egne mål. En beta tilbys via TestFlight.

## Funksjoner

- **Hjem og Loggfør** viser dagens mat og vann. Du kan føre mat på en valgt
  dato, gjenbruke nylige varer og lagrede måltider, og redigere loggen.
- **Søk** støtter strekkode, oppslag i Matvaretabellen og Open Food Facts,
  favoritter og manuell registrering. Tidligere loggede varer prioriteres.
- **Manuell registrering** lagrer utfylte utkast lokalt. Når vareskjemaet
  lukkes, forkastes et urørt vareutkast uten strekkode.
- **Utvikling** viser mat, næring, vekt, skritt og treningsøkter for dag, uke
  og måned. Skritt og treningsøkter kan hentes fra Apple Helse etter at brukeren gir tilgang.
- **Profil** gir tilgang til innstillinger, ernæringsmål og lokal eksport.
  Brukeren kan velge å dele kalorier, makroer og manuelt registrert vekt med
  Apple Helse. Et eget valg inkluderer tilgjengelig mettet, enumettet og flerumettet fett,
  sukkerarter, kostfiber og natrium. Ved eksplisitt historikkdeling kan de
  samme verdiene deles fra lagrede matlogger.

## Lagring og konto

Matlogger, mål, vann, egne produkter, favoritter og måltider lagres i SQLite
på enheten (skjema v9). Appen fungerer uten konto. Matlogging med lokale
varer fungerer uten nett, mens eksterne produktoppslag krever nett.

Apple-innlogging er valgfri i konfigurerte bygg. Domeneopplasting er deaktivert,
og appen tilbyr foreløpig ingen kontobasert gjenoppretting, skybackup eller
synk mellom enheter. Lokal eksport gir en JSON-kopi for innsyn og deling.

Se [adferd uten nett](offline-behavior.md) og
[arkitekturprinsippene](architecture-principles.md) for teknisk kontekst.
