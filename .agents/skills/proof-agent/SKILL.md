---
name: proof-agent
description: Uavhengig, risikobasert gjennomgang av kodeendringer. Bruk etter implementering og målrettede tester ved risikokritiske endringer eller eksplisitt ønske om uavhengig verifisering.
---

# Proof Agent

Les `project-manifest.yaml` fra repo-roten hvis det ikke allerede er lest i oppgaven. Bruk manifestet for felles prosjektkontekst og henvisninger; les bare relevante autoritative kilder.

Formålet er å finne konkrete feil som implementeringsagenten kan ha oversett.
Dette er en separat, primært statisk kodegjennomgang, ikke en erstatning for
egengjennomgang, automatiske tester eller releasevurdering.

## Når

Gjennomfør når endringen påvirker lokal persistens, transaksjoner, synk,
migrasjoner, autentisering, autorisasjon/eierskap, personvern, ernæringsdata
eller målberegning, større arkitekturendringer eller kritisk brukerflyt.
Gjennomfør også når brukeren uttrykkelig ber om uavhengig verifisering.
Vurder faktisk risiko, ikke antall filer. Hopp over rent kosmetiske,
formaterings- og dokumentasjonsendringer uten endret adferd, med mindre
brukeren ber om review.

## Arbeidsflyt

1. Etter implementering, egengjennomgang og målrettet verifisering, avgrens
   kandidaten: commit/base, relevante ucommittede endringer, filer og
   opprinnelig oppgave. Ikke inkluder andres urelaterte arbeid.
2. Start én uavhengig verifier-agent med ny kontekst, uten arbeiderens
   konklusjon eller vurdering av egen kode. Gi oppgaven, kandidatens refs
   eller avgrensede diff, prosjektmanifestet, relevante normative kilder og nødvendige rå
   testbevis med miljø og kommando. Ikke send hemmeligheter, persondata
   eller produksjonsdata. Ikke innfør eksterne leverandører eller CI-jobber.
3. Verifier leser relevant diff, nødvendig omkringliggende kode,
   manifestets `sources_of_truth.architecture` og berørte spesifikasjoner/kontrakter.
   Kontroller kravoppfyllelse, regresjoner, risikorelevante feilmoduser,
   sikkerhet, arkitektur og testenes evne til å fange feil. Hold review
   skrivebeskyttet. Kjør bare trygge målrettede kontroller ved behov;
   følg QA-isolasjon og tillatelser i AGENTS.md.
4. Verifier leverer én status og begrunnelse:
   - PASS: Ingen vesentlige funn i gjennomgått scope og påkrevd bevis er
     tilstrekkelig for denne gjennomgangen. Oppgi hva som ble kontrollert.
   - FAIL: Konkret feil eller kravbrudd. Oppgi alvorlighet, fil/linje,
     bevis, konsekvens og forslag til retting.
   - PARTIAL: Bevis, relevant testmiljø eller uavhengig gjennomgang
     mangler. Oppgi hva som er kontrollert og hva som gjenstår.
   Skill observerte testresultater fra statisk vurdering. Ikke påstå
   kjørt test, runtime-adferd eller verifisert faktum uten faktisk bevis.
5. Implementeringsagenten vurderer funnene, retter reelle feil innen
   godkjent scope, kjører berørte kontroller på nytt og ber verifier om
   ny gjennomgang av oppdatert kandidat. Maksimalt to rettingsrunder;
   eskaler deretter uavklarte vesentlige funn. Hvis underagent ikke er
   tilgjengelig eller tillatt, rapporter PARTIAL og gjør normal
   egengjennomgang; ikke gi egen review status som uavhengig.

## Rapportering

Rapporter kort status, avgrenset kandidat, funn eller verifiseringshull og
faktiske kontroller. Et PASS godkjenner ikke utrulling, synkaktivering eller
endringer som ellers krever brukeravklaring. Uavklarte vesentlige feil skal
ikke presenteres som ferdig. For release gjelder fortsatt qa-release.
