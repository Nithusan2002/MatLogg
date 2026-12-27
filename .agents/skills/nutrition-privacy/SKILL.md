---
name: nutrition-privacy
description: Kontroller endringer som berører ernæringsdata, enheter, matvarekilder, målberegning, vekt, personvern eller helserelatert brukerkommunikasjon.
---

# Ernæringsdata og personvern

Les `project-manifest.yaml` fra repo-roten hvis det ikke allerede er lest i oppgaven. Bruk manifestet for felles prosjektkontekst og henvisninger; les bare relevante autoritative kilder.

Les relevant del av `docs/specs/05-data-model-sync.md`, `docs/specs/09-risks-mitigation.md`, `sources_of_truth.privacy` og berørt kode.

Bevar råverdi, enhet, porsjonsgrunnlag og kilde så langt datamodellen tillater. Skill dokumenterte verdier fra beregnede eller estimerte verdier, og ikke fyll manglende næringsstoffer med antatte tall. Avrunding skal skje ved visning med mindre kontrakten krever annet.

Kalori- og makromål er veiledende produktberegninger, ikke diagnose eller behandling. Vurder urealistiske input, trygge grenser, spiseforstyrrelsessensitivt språk og Safe Mode. Ikke bruk skam, absolutte helseløfter eller manipulerende målbudskap.

Minimer innsamling og logging av person-, helse- og vektdata. Sjekk formål, samtykke, lokal/ekstern lagring, sletting, eksport og tredjepartsdeling. Endringer i faktisk databruk må gjenspeiles i brukergrensesnitt og juridisk tekst før release.

## Produktidentitet, næringsgrunnlag og kildebruk

- Valider identifikatoren ved oppslagsgrensen etter forventet format, inkludert GTIN-kontrollsiffer der det gjelder. Kontroller at returnert identitet, variant og pakning matcher varen før kilder kombineres. Navnelikhet alene er utilstrekkelig for næringsmatching.
- Dokumenter enhet, grunnlag og eventuell konvertering fra kilden. Hold kcal og kJ, per 100 g og per 100 ml, samt vare som solgt og ferdig tilberedt fra hverandre. Skill porsjon fra pakningsmengde. Konverter mellom masse og volum bare ved dokumentert grunnlag for varen.
- Skill faktiske nullverdier fra manglende, ugyldige og usikre verdier. Ved kildekonflikt, undersøk identitet, enhet og grunnlag mot dokumenterte kilder eller emballasje før et valg gjøres. Bevar kilde og eventuelle revisjonsopplysninger for feltene som brukes. Se `offline-sync` for lagret historikk.
- Kontroller vilkår for data og bilder hver for seg, inkludert kreditering, opplysning om bearbeiding og eventuell viderebruk ved kildesammenslåing. Bruk leverandørlenkene i `docs/specs/06-api-endpoints.md`. Avklar vilkår som påvirker foreslått bruk før implementering.

## Apple Helse

Skill mellom lesing fra Helse og eksport av egne registreringer:

- Leste skritt, vekt og treningsøkter holdes midlertidig i minnet. De skal ikke kopieres til domenelagring, server, eksport, målberegning, analyse eller logger. Tilkoblingsvalg lagres lokalt per profil og er ikke selve Helse-målingene.
- Release har valgfri eksport av egne matlogger (kalorier/makroer) og manuelt registrert vekt. Debug krever `--enable-healthkit-export`. Bevar eksplisitt opt-in per profil/datagruppe, atomisk lokal outbox og stabil identitet/revisjon ved retry, redigering og sletting.
- Aktivering av deling skal ikke eksportere historikk automatisk. Tidligere registreringer deles bare etter eksplisitt periodevalg, forhåndsvisning og bekreftelse for valgt profil og aktive datagrupper.

Kontroller gjeldende scope og QA-status i relevante deler av manifestets `sources_of_truth.implemented_status`, `decisions`, `testing_and_release` og `privacy` og berørte Health-repositories/ViewModels. Historisk godkjenning er ikke releasegodkjenning av en ny kandidat. Utvidet databruk krever egen produkt- og personvernvurdering før implementering.
