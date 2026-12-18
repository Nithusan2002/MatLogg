---
name: backend-api
description: Implementer og vurder Supabase-plattform, Edge Functions, RLS og legacy NestJS/Prisma, autentisering, validering og backend-kontrakter.
---

# Backend og API

Les `project-manifest.yaml` fra repo-roten hvis det ikke allerede er lest i oppgaven. Bruk manifestet for felles prosjektkontekst og henvisninger; les bare relevante autoritative kilder.

Les bare kildene som gjelder endringen:

- Aktiv serverplattform: `platforms.active_backend.setup`, `config` og berørte SQL-migrasjoner fra `schema_and_migrations` i manifestet.
- API: relevant del av `docs/specs/06-api-endpoints.md`, berørt Edge Function og klientkall.
- Synk: `sources_of_truth.sync_contract`, `sync-events` under aktiv plattforms `functions`, og klientens `entry_points.account_and_sync_transport`. Klientens `entry_points.product_api` er ikke aktiv synktransport.
- Legacy: `platforms.legacy_backend.cutover_requirements`, berørte moduler under `source` og `schema_and_migrations` ved skjemaendring.

- Valider all ekstern input ved grensen og returner stabile, maskinlesbare feil.
- Autoriser mot ressursens eier; stol aldri på `userId` fra payload når identiteten finnes i tokenet.
- Bruk transaksjon når inbox/deduplisering og domeneskriving må være atomisk.
- Endre aktiv database via versjonert SQL-migrasjon under aktiv plattforms `schema_and_migrations` (Prisma-migrasjon for legacy) og vurder constraints, unike nøkler, indekser, nullable-felt og slettesemantikk.
- Hold API-endringer bakoverkompatible eller dokumenter eksplisitt versjonering og utrullekkefølge.
- Ikke rediger eller commit generert output som løsning på kildekodeendringer.

Ved kodeendring, kjør relevante Supabase-/Deno-kontroller fra `sources_of_truth.testing_and_release`. Ved databaseendring, valider migrasjonen og berørte RLS-/RPC-regler i en ikke-produksjonsdatabase. For legacy-kode, kjør relevante tester og build når endringen påvirker kompilering; generer Prisma-klient ved skjemaendring. Rene dokumentasjonsendringer trenger ikke build.

Bruk `sources_of_truth.shared_platform_commands` for felles plattformkommandoer. Målrettede kontroller fra repo-roten med Deno tilgjengelig:

```bash
deno check 'supabase/functions/<funksjon>/index.ts'
deno test --allow-env 'supabase/functions/tests/<testfil>.ts'
```

Velg eksisterende funksjon/testfil for berørt adferd. Ved database-/RLS-endring: `npm run supabase:lint` og `npm run supabase:test` mot lokal Supabase. Reset er ikke en standardkontroll; bruk bare en bekreftet disponibel lokal database. Legacy-kommandoer fra `backend/`: `npm test`, eventuelt `npm run build`; integrasjonstester krever bekreftet testdatabase, se samme testveiledning.

## Legacy og kontraktsvedlikehold

Ny serverfunksjonalitet hører til Supabase. Før legacy-opprydding, kontroller
aktive klienter/drift og delte typer i blant annet APIService, SupabaseService
og SyncEngine; produktkatalog og lokal AuthService er ikke automatisk legacy.
Behold legacy-plattformens `cutover_requirements` og eksisterende CI-/sikkerhetsporter
inntil eksplisitt beslutning endrer dem. Større avvikling skal ha konkret
filliste, bevarte tester, deployavhengigheter og arkiv-/gjenopprettingsmåte før
avklaring. Dokumenterte planer er ikke bevis på gjennomført avvikling.
