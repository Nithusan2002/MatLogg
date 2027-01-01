# MatLogg – API Spesifikasjon

## 6.1 API Arkitektur

**Supabase Functions URL:** `<SUPABASE_URL>/functions/v1`
**Protocol:** REST + JSON  
**Auth:** Bearer JWT (Authorization header)  
**Ruting:** Supabase Auth via SDK; Edge Functions under `/functions/v1/<navn>`.
`v1` her er Supabase-ruten, ikke en avtale om fremtidige MatLogg-API-versjoner.

### Implementasjonsstatus

Teknisk sannhetskilde for ny serverplattform er `supabase/`. Supabase Auth eier
registrering, e-postbekreftelse, innlogging, tokenrefresh og lokal utlogging.
Edge Functions eier synk og kontosletting. De eldre REST-endepunktene nedenfor
beskriver legacy-backenden eller målbilde og skal ikke bygges videre under
cutover.

### Aktiv klientintegrasjon (kontrollert mot kode 2026-10-01)

- `SupabaseService.swift` bruker Supabase Auth for e-post, Apple og sesjoner.
- `sync-events` mottar batcher etter [synkkontrakt v1](../sync-contract-v1.md).
- `delete-account` håndterer autentisert kontosletting.
- `purge-accounts` er en operativ funksjon for opprydding, ikke et klientendepunkt.
- Klientens synkflagg er fortsatt avslått. Funksjonskode i repoet bekrefter ikke
  dagens deploystatus eller produksjonsgodkjenning.

---

## 6.2 Authentication Endpoints

### **POST /auth/register**

Registrer ny bruker

**Request:**
```json
{
  "email": "nithu@example.com",
  "password": "SecurePassword123!"
}
```

**Response (201 Created):**
```json
{
  "user_id": "user-uuid-here",
  "email": "nithu@example.com",
  "first_name": "",
  "last_name": "",
  "auth_provider": "email",
  "created_at": "2026-09-24T12:00:00Z",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refresh_token": "opaque-random-token",
  "expires_in": 900
}
```

**Error (409):**
```json
{
  "code": "EMAIL_ALREADY_REGISTERED",
  "message": "E-posten er allerede registrert"
}
```

---

### **POST /auth/login**

Innlogging (email/passord)

**Request:**
```json
{
  "email": "nithu@example.com",
  "password": "SecurePassword123!"
}
```

**Response (201 Created):**
```json
{
  "user_id": "user-uuid-here",
  "email": "nithu@example.com",
  "first_name": "",
  "last_name": "",
  "auth_provider": "email",
  "created_at": "2026-09-16T12:00:00Z",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refresh_token": "opaque-random-token",
  "expires_in": 900
}
```

**Attribusjon (påkrevd):**
- Matvaretabellen og Open Food Facts må krediteres iht. lisensvilkår.
- `nutrition_source` og `image_source` brukes i UI for å vise kilde i info‑sheet.

**Error (401):**
```json
{
  "code": "INVALID_CREDENTIALS",
  "message": "E-post eller passord er feil"
}
```

---

### **POST /auth/apple**

Innlogging eller opprettelse med Apple

**Status:** Implementert. Backend verifiserer signatur, issuer, audience,
utløp og nonce. Lik e-post kobler ikke automatisk Apple til en e-postkonto.

**Request:**
```json
{
  "identity_token": "<apple-identity-token>",
  "authorization_code": "valgfri-kode-fra-Apple",
  "nonce": "rå-engangsverdi-fra-klienten"
}
```

**Response (200/201):**
```json
{
  "user_id": "user-uuid-here",
  "email": "privat-adresse@privaterelay.appleid.com",
  "first_name": "",
  "last_name": "",
  "auth_provider": "apple",
  "created_at": "2026-09-27T12:00:00Z",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refresh_token": "refresh-token-here",
  "expires_in": 900
}
```

---

### **POST /auth/refresh**

Refresh access token

**Request:**
```json
{
  "refresh_token": "refresh-token-here"
}
```

**Response (201):**
```json
{
  "token": "new-jwt-token",
  "refresh_token": "new-opaque-random-token",
  "expires_in": 900
}
```

Refresh-tokenet er engangsbruk og roteres ved hvert vellykket kall. Bare en
SHA-256-hash lagres i databasen, og tokenet utløper etter 30 dager. Gjenbruk av
et allerede rotert token revokerer brukerens øvrige aktive refresh-sesjoner.
Ugyldig, utløpt eller gjenbrukt token returnerer 401 med maskinlesbar feilkode.
Revokerte sesjoner beholdes frem til utløp slik at gjenbruk kan oppdages;
utløpte sesjonsrader ryddes automatisk ved oppstart og deretter én gang i døgnet.

### **POST /auth/logout**

Revoker gjeldende refresh-sesjon. Endepunktet er idempotent og returnerer samme
svar også når tokenet allerede er ukjent eller revokert, slik at det ikke lekker
informasjon om aktive sesjoner.

```json
{ "refresh_token": "refresh-token-here" }
```

**Response (201):**

```json
{ "code": "SESSION_REVOKED" }
```

---

## 6.3 Product Endpoints

### Gjeldende katalogflyt på `main`

- Strekkodeoppslag bruker SQLite først. Ved behov slår iOS opp direkte i Open
  Food Facts via `GET /api/v3/product/{ean}`. Gyldige treff kan lagres lokalt,
  og eldre katalogtreff kan revalideres. Se `BarcodeLookupRepository.swift`
  under iOS-tjenestene i prosjektmanifestet for policy og feilutfall.
- Navnesøk kombinerer lokal produktdatabase og medfølgende Matvaretabellen.
  Ved aktiv innsending kan klienten søke etter merkevarer direkte i Open
  Food Facts via `GET /cgi/search.pl`. Se `FoodSearchRepository.swift` for
  søkecache og samlet oppslag av lokale strekkodetreff.
- Katalogcache på `main` er enhetslokal. Produktdata som hentes for katalogen
  lagres uten å opprette `product.upsert`-hendelser.

### Kassalapp i demo og beta

På `main` brukes et medfølgende Kassalapp-uttrekk i demomodus. Når
navnesøksflagget er aktivert i TestFlight-grenen
`codex/kassalapp-testflight-search`, starter norsk navnesøk i Open Food Facts
med inntil ett omforsøk. Ved vedvarende feil eller manglende loggbare treff
henter Supabase-funksjonen `product-name-search` strekkodekandidater fra
Kassalapp. Klienten henter næringsdata for kandidatene fra Open Food Facts.

Det separate bildeflagget styrer Kassalapp-oppslag for produktkortet,
Nylig logget og dagboken, med Open Food Facts som bildereserve.
Betaflyten har et felles kallbudsjett for navne- og bildeoppslag.
Bilderettighetene for ekstern testing er uavklart. Se
[betakontrakten](#valgfritt-kassalapp-navnesøk-for-beta) og
[testveiledningen](../testing.md#kandidat-20-11-for-ekstern-testflight).

Bruk leverandørenes referanser for aktive endepunkter, kvoter og vilkår.

- [Open Food Facts API](https://openfoodfacts.github.io/openfoodfacts-server/api/) og [vilkår for API og data](https://support.openfoodfacts.org/help/en-gb/12-api-data-reuse/94-are-there-conditions-to-use-the-api).
- [Matvaretabellens API, lisens og kildehenvisning](https://www.matvaretabellen.no/api/).
- [Kassalapps OpenAPI](https://kassal.app/docs/api.json) og [FAQ om kvoter, mellomlagring og bilder](https://kassal.app/api/faq).

### **GET /products/barcode/{ean}**

> Planlagt backend-endepunkt. Dagens iOS-klient gjør strekkodeoppslag direkte
> mot Open Food Facts API v3 og cacher gyldige treff lokalt. Ekstern katalogcache
> sendes ikke som `product.upsert`. Endepunktet under beskriver fortsatt ønsket
> serverfasade når katalogoppslag senere flyttes til backend.

Oppslag av produkt via EAN-strekkode

**Parameters:**
```
GET /products/barcode/5900423000890
```

**Response (200 OK):**
```json
{
  "product_id": "product-uuid",
  "name": "Brød, Rostaboost",
  "brand": "Kneippehuset",
  "category": "Bakeri",
  "barcode_ean": "5900423000890",
  "source": "matvaretabellen",
  "nutrition_source": "matvaretabellen",
  "image_source": "openfoodfacts",
  "verification_status": "verified",
  "confidence_score": 0.92,
  "calories_per_100g": 240,
  "protein_g_per_100g": 8.0,
  "carbs_g_per_100g": 45.0,
  "fat_g_per_100g": 3.0,
  "sugar_g_per_100g": 2.5,
  "fiber_g_per_100g": 3.2,
  "sodium_mg_per_100g": 450,
  "image_url": "https://cdn.matlogg.app/products/product-uuid.jpg",
  "standard_portions": [
    { "name": "Skive", "weight_g": 35 },
    { "name": "Bolle", "weight_g": 65 }
  ],
  "is_verified": true,
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2025-01-21T10:30:00Z"
}
```

**Response (404 Not Found):**
```json
{
  "error": "product_not_found",
  "message": "Strekkoden finnes ikke i databasen"
}
```

---

### **GET /products/search**

> Planlagt backend-endepunkt. Se gjeldende katalogflyt ovenfor for navnesøk på `main`.

Søk etter produkt (navn-basert)

**Parameters:**
```
GET /products/search?q=brød&limit=10
```

**Response (201):**
```json
{
  "results": [
    {
      "product_id": "uuid1",
      "name": "Brød, Rostaboost",
      "brand": "Kneippehuset",
      "calories_per_100g": 240,
      "barcode_ean": "5900423000890"
    },
    {
      "product_id": "uuid2",
      "name": "Brød, Grovt",
      "brand": "Kneippehuset",
      "calories_per_100g": 220,
      "barcode_ean": "5900423000891"
    }
  ],
  "total": 2
}
```

---

### **POST /products**

Opprett nytt produkt (bruker-generert)

**Request (authenticated):**
```json
{
  "name": "Kjøttboller, IKEA",
  "brand": "IKEA",
  "category": "Kjøtt",
  "barcode_ean": "4002269123456",
  "calories_per_100g": 240,
  "protein_g_per_100g": 12.0,
  "carbs_g_per_100g": 8.0,
  "fat_g_per_100g": 15.0,
  "sugar_g_per_100g": 1.5,
  "fiber_g_per_100g": 0.0,
  "sodium_mg_per_100g": 600,
  "image_url": "https://example.com/image.jpg"
}
```

**Response (201 Created):**
```json
{
  "product_id": "product-uuid",
  "name": "Kjøttboller, IKEA",
  "is_verified": false,
  "moderation_status": "pending",
  "created_at": "2025-01-21T12:00:00Z",
  "message": "Produktet er opprettet og venter på godkjenning"
}
```

---

### **PATCH /products/{product_id}**

Oppdater produkt (steg 2 detaljer)

**Request (authenticated):**
```json
{
  "sugar_g_per_100g": 1.5,
  "fiber_g_per_100g": 0.5,
  "standard_portions": [
    { "name": "Porsjon", "weight_g": 100 }
  ],
  "image_url": "https://cdn.matlogg.app/updated.jpg"
}
```

**Response (200):**
```json
{
  "product_id": "product-uuid",
  "updated_fields": ["sugar_g_per_100g", "standard_portions"],
  "message": "Produktet er oppdatert"
}
```

---

## 6.4 Logging Endpoints

### **POST /logs**

Opprett logg-innslag

**Request (authenticated):**
```json
{
  "product_id": "product-uuid",
  "amount_g": 150.5,
  "meal_type": "lunch",
  "logged_date": "2025-01-21",
  "logged_time": "2025-01-21T12:30:00Z"
}
```

**Response (201 Created):**
```json
{
  "log_id": "log-uuid",
  "product_id": "product-uuid",
  "amount_g": 150.5,
  "calories": 360,
  "protein_g": 12.0,
  "carbs_g": 67.5,
  "fat_g": 4.5,
  "synced_at": "2025-01-21T12:30:05Z",
  "message": "Logg opprettet"
}
```

---

### **GET /logs**

Hent logger for dag

**Parameters:**
```
GET /logs?date=2025-01-21&meal_type=lunch
```

**Response (200):**
```json
{
  "logs": [
    {
      "log_id": "log-uuid-1",
      "product": {
        "product_id": "product-uuid",
        "name": "Brød, Rostaboost"
      },
      "amount_g": 150,
      "calories": 360,
      "meal_type": "lunch",
      "logged_time": "2025-01-21T12:30:00Z"
    }
  ],
  "daily_totals": {
    "calories": 1250,
    "protein_g": 40,
    "carbs_g": 200,
    "fat_g": 30
  }
}
```

---

### **DELETE /logs/{log_id}**

Slett logg-innslag

**Response (200):**
```json
{
  "log_id": "log-uuid",
  "message": "Logg slettet"
}
```

---

## 6.5 Goals Endpoints

### **POST /goals**

Sett kalorimål og makromål

**Request (authenticated):**
```json
{
  "goal_type": "weight_loss",
  "daily_calories": 2000,
  "protein_target_g": 150,
  "carbs_target_g": 250,
  "fat_target_g": 65
}
```

**Response (201):**
```json
{
  "goal_id": "goal-uuid",
  "daily_calories": 2000,
  "protein_target_g": 150,
  "carbs_target_g": 250,
  "fat_target_g": 65,
  "created_at": "2025-01-21T00:00:00Z"
}
```

---

### **GET /goals**

Hent gjeldende mål

**Response (200):**
```json
{
  "goal_id": "goal-uuid",
  "goal_type": "weight_loss",
  "daily_calories": 2000,
  "protein_target_g": 150,
  "carbs_target_g": 250,
  "fat_target_g": 65,
  "created_date": "2025-01-21"
}
```

---

### **PATCH /goals/{goal_id}**

Oppdater mål

**Request:**
```json
{
  "daily_calories": 2200
}
```

**Response (200):**
```json
{
  "goal_id": "goal-uuid",
  "daily_calories": 2200,
  "message": "Mål oppdatert"
}
```

---

## 6.6 Favorites Endpoints

### **POST /favorites**

Legg til favoritt

**Request (authenticated):**
```json
{
  "product_id": "product-uuid"
}
```

**Response (201):**
```json
{
  "favorite_id": "favorite-uuid",
  "product_id": "product-uuid",
  "created_at": "2025-01-21T12:00:00Z"
}
```

---

### **DELETE /favorites/{favorite_id}**

Fjern fra favoritter

**Response (200):**
```json
{
  "message": "Fjernet fra favoritter"
}
```

---

### **GET /favorites**

Hent alle favoritter

**Response (200):**
```json
{
  "favorites": [
    {
      "favorite_id": "fav-uuid-1",
      "product": {
        "product_id": "product-uuid",
        "name": "Brød, Rostaboost",
        "calories_per_100g": 240
      }
    }
  ]
}
```

---

## 6.7 Sync Endpoint

### **POST /functions/v1/sync-events**

Synkroniser offline-events til backend

**Request (authenticated):**
```json
{
  "deviceId": "b8e59c6b-0c55-4f7e-9a43-1c0d6f3f9a21",
  "clientTime": "2026-09-24T12:45:00Z",
  "events": [
    {
      "eventId": "1b6b94e6-8e1b-4f2d-9c7a-2ef9f9df77d9",
      "type": "log.upsert",
      "createdAt": "2026-09-24T12:30:00Z",
      "entityId": "cae2606f-c71c-49b5-ad7a-0c65061132e6",
      "schemaVersion": 1,
      "payload": "base64(JSON)"
    }
  ]
}
```

**Response (200):**
```json
{
  "ackedEventIds": ["1b6b94e6-8e1b-4f2d-9c7a-2ef9f9df77d9"],
  "rejected": [],
  "serverTime": "2026-09-24T12:45:01Z"
}
```

En syntaktisk gyldig batch kan delvis avvises. Da beholdes HTTP 201, mens hver
avvist hendelse får stabil `code` og `message`:

```json
{
  "ackedEventIds": [],
  "rejected": [{
    "eventId": "1b6b94e6-8e1b-4f2d-9c7a-2ef9f9df77d9",
    "code": "VALIDATION_ERROR",
    "message": "Ugyldig logg-payload"
  }],
  "serverTime": "2026-09-24T12:45:01Z"
}
```

Canonical typer, grenser og bakoverkompatible aliaser er normative i
`docs/sync-contract-v1.md`.

---

## 6.8 Shares Endpoints

### **POST /shares**

Opprett delingslink for produkt

**Request (authenticated):**
```json
{
  "product_id": "product-uuid",
  "ttl_days": 30
}
```

**Response (201):**
```json
{
  "share_id": "share-uuid",
  "share_token": "7k9mL2pQ4xR8vW1dE6jN3cF5hB0tY9sZ",
  "share_link": "https://matlogg.app/share/7k9mL2pQ4xR8vW1dE6jN3cF5hB0tY9sZ",
  "deep_link": "matlogg://share/7k9mL2pQ4xR8vW1dE6jN3cF5hB0tY9sZ",
  "created_at": "2025-01-21T12:00:00Z",
  "expires_at": "2025-02-20T12:00:00Z"
}
```

---

### **GET /shares/{share_token}**

Hent produkt via delingslink

**Response (200):**
```json
{
  "share_id": "share-uuid",
  "product": {
    "product_id": "product-uuid",
    "name": "Brød, Rostaboost",
    "brand": "Kneippehuset",
    "calories_per_100g": 240,
    "protein_g_per_100g": 8.0,
    "carbs_g_per_100g": 45.0,
    "fat_g_per_100g": 3.0,
    "image_url": "https://cdn.matlogg.app/products/product-uuid.jpg"
  },
  "sharer_name": "Nithu",
  "created_at": "2025-01-21T12:00:00Z",
  "expires_at": "2025-02-20T12:00:00Z"
}
```

**Response (410 Gone - Expired/Revoked):**
```json
{
  "error": "share_expired_or_revoked",
  "message": "Delingslinken er utløpt eller kansellert"
}
```

---

### **DELETE /shares/{share_id}**

Tilbakekall delingslink

**Request (authenticated):**
```
DELETE /shares/share-uuid
```

**Response (200):**
```json
{
  "share_id": "share-uuid",
  "message": "Delingslinken er tilbakekalt"
}
```

---

## 6.9 User Endpoints

### **GET /user**

Hent brukerinfo

**Response (200):**
```json
{
  "user_id": "user-uuid",
  "email": "nithu@example.com",
  "first_name": "Nithu",
  "last_name": "Doe",
  "auth_provider": "email",
  "created_at": "2025-01-01T00:00:00Z"
}
```

---

### **PATCH /user**

Oppdater brukerprofil

**Request:**
```json
{
  "first_name": "Nithu",
  "last_name": "Updated"
}
```

**Response (200):**
```json
{
  "user_id": "user-uuid",
  "first_name": "Nithu",
  "last_name": "Updated",
  "message": "Profil oppdatert"
}
```

---

### **POST /user/change-password**

Endre passord

**Request:**
```json
{
  "old_password": "OldPassword123!",
  "new_password": "NewPassword456!"
}
```

**Response (200):**
```json
{
  "message": "Passord endret vellykket"
}
```

---

### **DELETE /user**

Slett brukerkonto

**Request:**
```
DELETE /user
```

**Response (200):**
```json
{
  "code": "ACCOUNT_PENDING_DELETION",
  "message": "Kontoen er markert for sletting",
  "permanentDeletionAt": "2026-10-16T12:00:00Z"
}
```

Identiteten hentes fra bearer-tokenet. Kontoen får `deletedAt`, eksisterende
tokens avvises umiddelbart, og en idempotent jobb sletter domenedata og brukeren
uten fast ventetid. Aktiv Supabase-backend forsøker purge i samme forespørsel;
ved feil prøver cron igjen hvert femte minutt. Feltet `permanentDeletionAt`
angir når kontoen er kvalifisert for sletting, ikke garantert fullføring.
`deletionCompleted` i Supabase-svaret angir om første forsøk fullførte.
Responskoden beholdes for kompatibilitet med eksisterende klienter. Egne produkter knyttet til kontoen slettes også permanent. Gjentatte sletteforespørsler forlenger ikke den opprinnelige fristen.

---

## 6.10 Error Codes & Status

| Status | Code | Meaning |
|--------|------|---------|
| 200 | OK | Suksess |
| 201 | Created | Ressurs opprettet |
| 204 | No Content | Suksess, no body |
| 400 | Bad Request | Ugyldig input |
| 401 | Unauthorized | Mangler/ugyldig token |
| 403 | Forbidden | Bruker har ikke tilgang |
| 404 | Not Found | Ressurs finnes ikke |
| 410 | Gone | Share expired/revoked |
| 422 | Unprocessable | Validering feilet |
| 429 | Too Many Requests | Rate limit overskrevet |
| 500 | Server Error | Intern feil |
| 503 | Unavailable | Backend nede |

---

## 6.11 Rate Limiting

Tallene under beskriver den planlagte backend-kontrakten. For katalogkall
brukes gjeldende kvoter fra leverandøren. For aktive Supabase-endepunkter
må håndheving kontrolleres i funksjon og migrasjoner i den aktuelle
kandidaten, inkludert eventuelle egne budsjetter for en beta.

```
Per bruker per time:
• /products/barcode/* : 300 requests
• /products/search : 100 requests
• /sync : 60 requests
• /logs : 500 requests

Response header:
X-RateLimit-Limit: 300
X-RateLimit-Remaining: 298
X-RateLimit-Reset: 1705870800
```

---

## 6.12 CORS & Security

```
CORS:
• Allowed Origins: https://matlogg.app, https://*.matlogg.app
• Allowed Methods: GET, POST, PATCH, DELETE, OPTIONS
• Allowed Headers: Authorization, Content-Type, X-Device-ID
• Credentials: true

SSL/TLS:
• HTTPS only
• Minimum TLS 1.2
• HSTS enabled (max-age=31536000)

CSRF Protection:
• Not required for API (JWT-based, no cookie auth)
• Mobile app: X-Device-ID header validation

API Keys:
• Not used in MVP (JWT only)
• Rate limiting per user_id from token
```

## Aktiv klient: valgfri pakningstekst fra OFF – 18. november 2026

Navnesøk og strekkodeoppslag ber også om OFF-feltet `quantity`. Dette er
[kildens pakningstekst](https://openfoodfacts.github.io/documentation/docs/Product-Opener/schemas/schemas/product_base/),
lagret som valgfri lokal `packageQuantityLabel`. Manglende/ugyldig verdi
utelates uten å forkaste matvaren. Teksten brukes ikke til å utlede
porsjoner, `nutrition_data_per`, vekt, volum eller tilberedningsform.
Eksisterende numerisk product_quantity med eksplisitt enhet behandles som før.
Ingen serverfasade, auth- eller synkkontrakt endres.

### Valgfritt Kassalapp-navnesøk for beta

`POST /functions/v1/product-name-search` mottar `{"query":"grandiosa"}` og
returnerer inntil fem unike strekkoder. Endepunktet tar innsendt søketekst
og bruker `KASSALAPP_NAME_SEARCH_API_KEY` på serveren. Det returnerer
ingen næringsdata. Standardresponsen er en liste med strekkoder. Med
`"includeImages":true` returneres objekter med `barcode` og `imageURL`,
der bildeadressen er en godkjent HTTPS-lenke for samme strekkode eller
`null`. Serveren begrenser oppslag til
25 per UTC-minutt og 4 500 per UTC-kalendermåned, på tvers av klienter.
Funksjonen kan brukes i gjestemodus, og trafikkgrensen gjelder kall videre
til Kassalapp.

Med `KASSALAPP_NAME_SEARCH=YES` starter norske navnesøk i Open Food Facts.
Ved en midlertidig feil eller et ugyldig svar forsøker klienten én gang til
innenfor det eksisterende tidsbudsjettet og respekterer `Retry-After`. Ved vedvarende
feil eller ingen søkerelevante treff med gyldige næringsdata brukes
Kassalapp-endepunktet. Kandidatene valideres med Open Food Facts per
strekkode. Et vellykket tomt alternativt søk skjuler ikke en tidligere
feil i primærsøket. Globalt navnesøk og selvstendig strekkodeskann
bruker eksisterende oppslag.

TestFlight-bygg med `KASSALAPP_PRODUCT_IMAGES=YES` kan sende
`{"barcode":"7039010019828"}` til samme funksjon når et produktkort åpnes
eller en produktminiatyr vises i Søk, «Nylig logget» eller dagboken. I Søk
gjelder det også favoritter og lokale treff som vises mens brukeren skriver.
Funksjonen validerer GTIN, bruker eksisterende fellesbudsjett og returnerer
`barcode` og enten en godkjent HTTPS-bildelenke for eksakt GTIN eller
`imageURL: null` ved bekreftet fravær. Nett- og leverandørfeil får egen
feilstatus. iOS viser Kassalapp-bildet hvis det kan lastes og dekodes.
Ved manglende eller ubrukelig bilde prøver appen det lagrede OFF-bildet.
Hvis også det mangler eller feiler, henter appen bilde-URL for samme GTIN
fra OFF uten å hente næringsverdier.
Egne bilder følger eksisterende lokal visning.

Bildelenker caches per strekkode i appøkten i seks timer, og bekreftet
fravær i ti minutter. Samtidige oppslag for samme strekkode samles.
Dette er presentasjonsdata for produktkortet og synlige produktminiatyrer. Vareposten og matloggen skrives
ikke av bildeoppslaget. Eldre klienters `query`- og `includeImages`-format
støttes videre. App Store-bygg bruker standardverdien `NO`.