---
name: qa-release
description: Planlegg risikobasert QA og vurder release readiness for funksjoner, sikkerhetskritiske endringer, piloter og produksjonsutrulling.
---

# QA og release

Les `project-manifest.yaml` fra repo-roten hvis det ikke allerede er lest i oppgaven. Bruk manifestet for felles prosjektkontekst og henvisninger; les bare relevante autoritative kilder.

Les berørte spesifikasjoner, diffen, eksisterende tester, `docs/specs/09-risks-mitigation.md` og `sources_of_truth.testing_and_release`.

Tilpass verifisering til risiko. Prioriter tester for datatap, feil ernæringsberegning, auth/eierskap, synk/idempotens, sletting, personvernvalg og kritiske brukerflyter. Kontroller også loading, tomtilstand, offline, ugyldig input og gjenoppretting etter feil.

For release, fastsett først hva som endres og distribueres:

- Lokal iOS-release: verifiser iOS-kandidaten og relevante automatiske tester. Kontroller at `DomainUploadPolicy.localOnly` og avslått synk bevares. Backend-build og migrasjonskjøring kreves ikke bare fordi klienten distribueres; kontotjenester og andre eksterne integrasjoner som kandidaten bruker, må fortsatt ha relevante kontroller.
- Backend-/synkrelease: verifiser berørte backendkomponenter og relevante tester, migrasjoner, RLS/eierskap og klient/server-kompatibilitet. Bygg og test klienten når endringen påvirker den. Synkaktivering er et eget scopevalg og krever alle gjeldende produkt-, personvern- og tekniske porter; en backenddeploy åpner ikke synk.

For begge: kontroller hemmeligheter og logging i berørt omfang, og at personvern-/App Store-tekst samsvarer med faktisk adferd. Bruk den interne releaseoversikten for øvrige releaseporter. Skill blocker fra oppfølging.

Lever verifiseringsresultat, ikke bare sjekkliste: kommandoer/testmiljø, pass/fail, kjente hull, rollback eller avbøtende tiltak og tydelig go/no-go-anbefaling. Ikke godkjenn produksjon på antakelser.

## Bevis for den faktiske kandidaten

Knytt resultatet til kodecommit, eventuelle lokale endringer, scheme/
konfigurasjon og plattform/OS. Skill kompilering, macOS-harness, iOS-runtime,
UI-smoke og manuell kontroll; historiske grønne tester verifiserer ikke ny kode.
Ved endrede lesegrenser, velg relevante feiltester fra `sources_of_truth.testing_and_release`,
inkludert avvisning av delresultat og retry/kontekstvern. Bruk separate QA-
identiteter ved fysisk testing som skriver data. Behold tester og korte
resultatreferanser i repoet, rå logger og store QA-artifacts utenfor.
Skill lokal sammenslåing fra godkjenning av pilot, produksjon eller synkaktivering.
