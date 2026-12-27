---
name: offline-sync
description: Utform og endre lokal lagring, katalogcache, synkkø, event-format, retry, idempotens og konfliktregler mellom iOS og backend.
---

# Offline-first og synk

Les `project-manifest.yaml` fra repo-roten hvis det ikke allerede er lest i oppgaven. Bruk manifestet for felles prosjektkontekst og henvisninger; les bare relevante autoritative kilder.

Velg kontekst etter endringen: Ved lokal lagring/kø, les klientens `platforms.ios.entry_points.local_store` og `sync_engine`, relevante LocalStore-utvidelser (`+History`, `+Products`, `+Profiles`), `SQLiteReadStatement.swift` og tester. Ved transport/backend, les `entry_points.account_and_sync_transport`, `sync-events` under aktiv plattforms `functions` og berørte SQL/RPC-er. Ved event-format eller kompatibilitet, les `sources_of_truth.sync_contract` og relevant del av `docs/specs/05-data-model-sync.md` og `docs/specs/07-edge-cases.md`. Les legacy-backendens sync-modul bare ved kompatibilitetsarbeid under `platforms.legacy_backend.root`.

Lokale brukerhandlinger skal lagres atomisk før nettverksforsøk. Hver hendelse skal ha stabil unik ID, eksplisitt type og schema-versjon. Retry må være trygg: backend skal deduplisere på event-ID, og klienten skal ikke miste en hendelse ved timeout eller prosessavbrudd.

Ved kontraktsendringer, vurder bakoverkompatibilitet, utrullekkefølge, ukjent event-type, delvis batch-feil, payload-grenser, klokkeavvik og to enheter. Ikke endre konfliktstrategi implisitt.

Test minst den berørte happy pathen og relevante feilmoduser: gjentatt levering, offline→online, avbrutt in-flight, valideringsfeil og retry/backoff. Oppdater både dokumentert format og begge sider av kontrakten når de påvirkes.

Ved en rent lokal lagringsendring trenger du ikke backend-api eller serverkontroller når transport, server og synkkontrakt er uberørt.

Finn målrettede testkommandoer i `sources_of_truth.testing_and_release` og `ios-swiftui`/`backend-api` etter hvilken side som endres. Ved kontraktsendring skal relevante tester på begge sider kjøres; grønne klienttester alene bekrefter ikke kompatibilitet.

## Lokal lesing og oppdeling

Følg «Lokal lesing og feiltilstander» og «Ansvarsdeling og kontrollert
refaktorering» i `sources_of_truth.architecture`. Nye/endrede domene-lesinger
skal skille tomt/fravær fra SQL-/dekodingsfeil, kontrollere prepare/bind/step
og avvise misvisende delresultater. Standardmetoder og kompatibilitetslag må
bevare feilkontrakten. Cachefallback krever dokumentert, testet alternativ kilde.
Ved oppdeling beholder LocalStore eierskap til tilkobling/kø/transaksjoner;
bevar atomisk domene-, synk- og eventuell Helse-outbox-skriving. Verifiser berørte
feilbaner, opprydding og rollback uten å endre skjema eller eventformat implisitt.

## Lokal produktkatalog og cache

- Les oppslagsflyten i produktdelen av `docs/specs/06-api-endpoints.md` og berørte repositories og LocalStore-metoder. Bevar lokal prioritet og eierskap. Ved endring av cachepolicy, dokumenter nøkkel og omfang, ferskhet, revalidering, invalidasjon og hva brukeren får ved nett- eller cachefeil.
- Hold gjenoppbyggbare katalogdata adskilt fra egendefinerte produkter og historiske næringssnapshots. En katalogoppdatering skal bevare private overstyringer, historiske loggverdier og skillet mellom katalogskriving og domenesynk. Velg målrettede lagrings- og feiltester fra `sources_of_truth.testing_and_release`.
- Ved en eventuell delt katalogcache, avklar datagrunnlag med `nutrition-privacy` og tilgang, kvoter og serverkontrakt med `backend-api`. Avgrens hvilke katalogdata som kan deles, hvordan de foreldes, og hvordan lokale oppslag fungerer når serveren er utilgjengelig.
