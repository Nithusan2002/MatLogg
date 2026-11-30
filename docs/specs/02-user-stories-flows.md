# MatLogg – Brukerhistorier & Detaljerte Flyter

## Avgrensning etter tilbakeføring – 27. november 2026

Bunnmenyen og profilnavigasjonen er tilbakeført til Hjem, Søk, Loggfør,
Utvikling og Profil. Søk er fortsatt en egen fane. Loggfør beholder den
samlede skjermen med søk, skanning, manuell registrering og gjenbruk
(Nylig brukt, Favoritter og Lagrede måltider). Etter vellykket logging lukkes
arket; kvittering og Angre vises på underliggende skjerm. Arket bruker de
opprinnelige høydene på 66 prosent og full høyde. Dette erstatter tidligere
beslutninger om tre plasser i bunnmenyen, profil i fullskjerm og gjentatt
logging uten lukking. Lokal lagring, datakilder og synkpolicy er uendret.


> **Dokumentstatus:** Detaljert kravunderlag. For gjeldende overordnet
> informasjonsarkitektur, terminologi og UX-retning, se
> [`../design-and-user-flow.md`](../design-and-user-flow.md). Kode og
> [`../current-state.md`](../current-state.md) avgjør hva som er implementert.
> Eldre eksempler nedenfor kan beskrive planlagt eller erstattet atferd.

## 2.1 Brukerhistorier (User Stories)

Gjeldende tillegg for gjenbruk av gårsdagens enkeltmåltid, inkludert
akseptansekriterier, er beskrevet i [måltidsgjenbruk](../meal-reuse.md).
Gjeldende flyt og akseptansekriterier for navngitte, lagrede måltider er
beskrevet i [lagrede måltider](../saved-meals.md).

### **Epic 1: Autentisering & Onboarding**

#### US-1.1: Bruker velger lokal profil eller konto
```
SOM: ny bruker
ØNSKER: å kunne starte lokalt uten konto, eller logge inn med Apple i piloten
SÅ AT: jeg kan prøve kjerneverdien uten å dele unødvendige persondata

Acceptance Criteria:
□ Ny installasjon oppretter lokal profil automatisk etter sesjonsgjenoppretting; lokal bruk er tidsubegrenset
□ Pilot 8. oktober 2026: Apple Sign in er tilgjengelig; e-post/passord skjules til eget SMTP og e-postflytene er verifisert. Google er senere scope
□ E-postregistrering krever bare e-post og passord; navn er ikke påkrevd
□ Apple-innlogging ber om navn og e-post i Apples dialog. Delt navn beholdes som et lokalt forslag per konto og brukes bare når brukeren velger «Bruk navn fra Apple» i Personlige detaljer. Eksisterende visningsnavn overskrives ikke. Innloggingsskjermen forklarer «Skjul e-post», og kontoinnstillingene forklarer den private videresendingsadressen. Ernæringsprofil fylles ut separat.
□ Validering: e-post format, passord >8 tegn
□ Ny lokal profil åpner én introskjerm med direkte valg til Søk eller Hjem; konto er en sekundær inngang
□ Eksisterende lokale data knyttes aldri til konto uten eksplisitt bekreftelse
□ Etter fullført innlogging lukkes innloggingsskjermen. Automatisk lukking av bekreftelsesdialogen avbryter ikke kontokoblingen; bare «Avbryt» gjør det. Ventestatus og feil vises over innloggingsvalgene.
□ Vellykket Apple-/e-postinnlogging avslutter intro/første logging og åpner Hjem, etter eventuell bekreftelse av kontokobling. Dette lagres per konto og gjelder også etter omstart. Avbrutt eller mislykket innlogging beholder onboarding.
□ Sessionstoken lagres sikkert i Keychain (iOS)
□ Ingen cookies; kun JWT-bearer-token i Authorization-header
```

#### US-1.2: Første logging og valgfrie mål
```
SOM: ny bruker
ØNSKER: raskt kunne velge loggføring med eller uten mål
SÅ AT: jeg kan begynne på en måte som passer meg

Acceptance Criteria:
□ «Logg første matvare» fullfører introen og åpner den vanlige Søk-fanen med bunnmeny, søk, skanning og manuell registrering. Tastaturet åpnes ved trykk på søkefeltet.
□ Små skjermer, liggende retning og store tekststørrelser kan scrolle som tilgjengelighetsfallback
□ Første logging krever ikke mål; mål settes senere under Profil → Daglige mål
□ Automatisk lokal oppstart oppretter ikke et skjult mål
□ Kalorier og tilgjengelige makroverdier vises også uten mål
□ Måltype: rolig nedgang / stabil vekt / rolig oppgang (bestemmer beregningsretning)
□ Kalorimål: 1200–4500 kcal/dag, i tråd med GoalCalculator (produktgrenser, ikke medisinsk anbefaling)
□ Makromål: generell profil eller egendefinerte gram for protein/karbohydrat/fett
□ Vekt, høyde, alder, kjønn/formelvariant og aktivitet er valgfrie personopplysninger
□ Automatisk estimat krever alder 18+, gyldig vekt/høyde og eksplisitt valg av kvinne- eller mannvarianten i voksenformelen
□ Manglende eller annet formelgrunnlag gir ikke et gjettet standardestimat; brukeren angir eget mål eller supplerer opplysningene
□ Makroprofilene følger NNR 2023-intervallene for voksne og omtales som generelle fordelinger, ikke individuelle råd
□ Målskjermen viser utkast før eksplisitt lokal lagring; eksisterende local-first synkhendelse brukes når et mål lagres
□ Input beholdes ved lagringsfeil, og brukeren kan prøve igjen
```

---

#### US-1.3: Bruker redigerer daglige mål

- Profil åpner et eget skjema; eksisterende kalorier og makroer bevares.
- Avbryt og avbrutt forslag skriver ingenting. Uendret lagring lager ingen ny synkhendelse.
- Kalorier valideres som heltall 1200–4500. Makroer krever endelige,
  ikke-negative gramverdier som kan vises trygt; tomt felt tolkes ikke som null.
- Beregn forslag → Se forslag → Bruk forslaget oppdaterer bare utkastet.
- Manglende beregningsgrunnlag kan fylles inn på forslagsskjermen. Disse
  opplysningene brukes bare til beregningen.
- Forslag omtales som estimert startpunkt. Ufullstendig grunnlag, alder under 18
  eller manglende støttet formelvariant gir ingen automatisk kaloriverdi.
- Feil beholder input; vellykket lokal lagring oppdaterer profil og målstatus.
- Mål vises bare når brukeren har opprettet dem; næringsverdier er tilgjengelige
  i både synlig UI og tilgjengelighetstreet.
- Lagring virker uten nett, med eksisterende atomiske `goal.set`-hendelse.

### **Epic 2: Logging & Oversikt (Home)**

#### US-2.1: Bruker åpner Home og ser status
```
SOM: aktiv bruker
ØNSKER: umiddelbar oversikt over hvor mye jeg har spist i dag
SÅ AT: jeg vet om jeg kan spise mer eller må passe meg

Acceptance Criteria:
□ Home viser: dato, totalt kcal (vs mål), protein/karb/fett (vs mål)
□ Status-delen: stor progress-ring (kcal %), tekst under med makro-breakdown
□ Hvis >100% kalorier: ring blir rød, "Du har overskredet målet"
□ Hvis 50–100%: ring blir oransje
□ Hvis <50%: ring blir grønn
□ Måltidsrad fast øverst: [Frokost] [Lunsj] [Middag] [Snacks] (valgt måltid highlightet)
□ Logg-liste under: dag → måltider → innslag (kronologisk)
□ Vedvarende «Loggfør»-knapp i bunnmenyen åpner søk, skanning og manuell registrering
□ Måltidskort tilbyr kontekstuell legg-til med måltidet forhåndsvalgt
□ Hvis ingen innslag i dag: "Ingen logget ennå"
```

#### US-2.2: Bruker velger måltid før skanning
```
SOM: bruker
ØNSKER: at appen husker hvilket måltid jeg skal logge til
SÅ AT: jeg ikkje må velge det på nytt når jeg skanner

Acceptance Criteria:
□ Måltidsrad på Home-skjermen: alltid synlig, knapper for [Frokost] [Lunsj] [Middag] [Snacks]
□ Default-valg: dagens første måltid (basert på tid)
□ Valgt måltid highlightet (bakgrunnsfarve, bold tekst)
□ Tapping måltid oppdaterer "current meal"
□ "Current meal" lagres i AppState, brukes ved scan
□ Skanning åpner direkte produktkort med selected meal
□ Bruker kan endre måltid underveis i produktkort-UI
```

#### US-2.3: Bruker ser logg-liste
```
SOM: bruker
ØNSKER: å se alle ting jeg har spist i dag, organisert etter måltid
SÅ AT: jeg kan verifisere og eventuelt slette feil

Acceptance Criteria:
□ Under status: liste med struktur: [Måltid-header] → [innslag 1] [innslag 2] ...
□ Hvert innslag viser: produktnavn + mengde + kcal
□ Eksempel: "Brød (50g) → 120 kcal"
□ Fargekode måltid-headers: Frokost=blå, Lunsj=grønn, Middag=rød, Snacks=gul
□ Tapp innslag → detaljer + slett-knapp
□ Swipe for å slette uten dialog; kompakt melding med Angre gjenoppretter slettede varer samlet
```

---

### **Epic 3: Strekkode-Skanning**

#### US-3.1: Bruker skanner strekkode (happy path)
```
SOM: bruker
ØNSKER: scanne strekkode og raskt legge den til mitt måltid
SÅ AT: jeg ikkje bruker for mye tid på logging

Acceptance Criteria:
□ Tapp «Loggfør» → «Skann» → åpne kamera (AVFoundation)
□ Venter på EAN- eller GS1 Data Matrix-deteksjon (auto-trigger, ingen knapp)
□ For GS1 Data Matrix brukes bare validert GTIN (AI 01); dato, lot og andre sporbarhetsfelt lagres eller sendes ikke
□ Ved deteksjon av gyldig produktidentifikator: én lett haptisk puls + lyd (pling), utløst kun én gang
□ Oppslag mot Open Food Facts API v3 med app-identifiserende User-Agent
□ Hvis produkt finnes:
  - Umiddelbar produktkort-visning (hoppet over loading-state)
  - Mengde-felt prefylt: 100g
  - "Legg til"-knapp satt og klar
□ Treff caches lokalt med stabil identitet basert på kilde + strekkode
□ Ukjent strekkode og ufullstendig kcal-/makrogrunnlag vises som separate tilstander, begge med manuell registrering (se US-3.3)
□ Nettverksfeil tilbyr «Prøv igjen» og «Registrer manuelt»; ratebegrensning viser ventetid
□ Eksisterende OFF-produkter kan oppdateres manuelt fra produktkortet; lagrede data beholdes ved feil
□ Lagrede treff åpnes direkte. Nye oppslag viser ventestatus, og etter 3 sekunder vises en forklaring. Søk og manuell registrering er tilgjengelig under oppslaget; gamle svar forkastes når brukeren går videre.
□ Scannings-historikk lagres lokalt (evt. uten nett)
```

#### US-3.2: Bruker logger mengde og trykker "Legg til"
```
SOM: bruker på produktkort
ØNSKER: å endre mengde fra 100g til det jeg faktisk spiste
OG: deretter lagre det til mitt måltid

Acceptance Criteria:
□ Mengde-felt: numerisk input + stepper (+ / −) eller slider
□ Standardverdi: 100g
□ Bruker kan endre til desimal (f.eks. 145.5g)
□ "Legg til"-knapp lagrer:
  - Product ID
  - Mengde (exact value, no rounding)
  - Måltid (fra AppState)
  - Valgt dato (fortid, i dag eller fremtid)
  - Timestamp
□ Lokal DB-insert umiddelbar
□ Network sync enqueued (background)
□ Kompakt bekreftelse vises: "✓ 150 g Brød lagt til Lunsj"
□ Bekreftelsen viser "Lagret på enheten" og tilbyr [Angre]
□ Semantisk success-haptikk + beep etter vellykket lokal lagring
□ Bekreftelsen blokkerer ikke skjermen og forsvinner automatisk etter 4 sekunder
□ Ved skanning fortsetter kameraet automatisk med mengde reset til 100g
```

#### US-3.3: Bruker skanner ukjent strekkode
```
SOM: bruker
ØNSKER: rapportere ny vare som mangler i databasen
SÅ AT: jeg kan logge den likevel og hjelpe andre

Acceptance Criteria:
□ Produktoppslag returnerer 404 → "Produktet finnes ikkje"-skjerm
□ Tekst: "Vi fant ikkje denne strekkoden. Vil du legge den til?"
□ 2 CTA-knapper: [Ja, opprett] [Nei, skann igjen]
□ Klikk [Ja, opprett] → "Opprett produkt"-flow (minimum):
  1. Produktnavn (required)
  2. Kcal per 100g (required)
  3. Protein / karb / fett per 100g (required)
  4. [Fullfør senere] eller [Legg til nå]
□ Hvis [Fullfør senere]: produkt lagres lokalt som unverified + ingenting logges ennå
□ Hvis [Legg til nå]: produktet lagres + bruker går til mengde-velger (100g prefill)
□ Strekkode lagres med produktet
□ Når bruker senere fyller ut resten: opcional felter (sukker, fiber, salt, porsjon, bilde, kategori, merke)
□ Sync: unverified products queues til backend for moderation
```

---

### **Epic 4: Favoritter & Historikk**

#### US-4.1: Bruker merker vare som favoritt
```
SOM: bruker
ØNSKER: å fort kunne finne varer jeg spiser ofte
SÅ AT: jeg ikkje trenger å scanne dem på nytt

Acceptance Criteria:
□ Produktkort: ☆ / ★ toggle-knapp (øverst, høyre hjørne)
□ Tapp ☆ → ★ (og vice versa)
□ Favoritter lagres lokalt + synced
□ Home-skjermen: "Favoritter"-seksjon (hvis noen eksisterer)
□ Tapp favoritt → produktkort (100g prefill)
□ Max 50 favoritter for MVP (warn hvis overskredet)
```

#### US-4.2: Bruker trykker på skann-historikk
```
SOM: bruker
ØNSKER: å raskt finne varer jeg skannede nylig
SÅ AT: jeg kan logge dem igjen uten å skanne på nytt

Acceptance Criteria:
□ Home: "Nylig brukt"-panel (under Favoritter eller øvre del)
□ Viser siste 10–15 skannede produkter (descending by date)
□ Tapp produkt → produktkort (100g prefill)
□ "Slett fra historikk": long-press → delete-option
□ Historikken persisteres lokalt (min 30 dager)
```

---

### **Epic 5: Deling**

#### US-5.1: Bruker deler produkt via link
```
SOM: bruker
ØNSKER: å dele en vare jeg fant med en venn
SÅ AT: de kan importere den og bruke den

Acceptance Criteria:
□ Produktkort: [Del]-knapp
□ Tapp → [Kopier link] / [Del via...] (iOS share sheet)
□ Link-format: matlogg://share/{share_token} / https://matlogg.app/share/{share_token}
□ Backend generer engangs-token (TTL: 30 dager)
□ Token inneholder: product_id, sharer_id (anon option?)
□ Web-fallback: https://matlogg.app/share/{share_token}
  - Viser produktdetaljer (readonly)
  - CTA: [Åpne i MatLogg] → Deep link (hvis app installed)
  - CTA: [Last ned MatLogg] → App Store
□ Bruker mottar link → trykker → Deep link → app åpner produktkort
□ "Import"-handling: kopier produkt til brukerens lokale DB (som favoritt)
□ Revoke: token kan tilbakekalles (owner kan)
```

---

## 2.2 Detaljerte Flyter

### **Flow A: Komplette skanning + logging (Happy Path)**

```
┌─────────────────────────────────────────────────────────┐
│ 1. HOME-SKJERMEN                                        │
│ • Status: 500 / 2000 kcal                               │
│ • Måltidsrad: [Frokost] [LUNSJ] [Middag] [Snacks]        │
│ • Vedvarende Loggfør-knapp i bunnmenyen                 │
│ • Logg-liste (tom eller med tidligere innslag)          │
└─────────────────────────────────────────────────────────┘
         ↓ [Bruker trykker Loggfør → Skann]
┌─────────────────────────────────────────────────────────┐
│ 2. KAMERA-SKJERMEN                                      │
│ • Kamera åpen, venter på EAN-strekkode                  │
│ • "Hold kamera mot strekkode"                           │
│ • [Avbryt]-knapp (øvre venstre)                         │
└─────────────────────────────────────────────────────────┘
         ↓ [Strekkode detektert]
         ↓ [Haptic + lyd]
┌─────────────────────────────────────────────────────────┐
│ 3. PRODUKTKORT                                          │
│ • Produktbilde (eller placeholder)                      │
│ • Produktnavn: "Brød, rostaboost"                       │
│ • Merke / kategori                                      │
│ • Per 100g: 240 kcal, 8g protein, 45g carbs, 3g fat   │
│ • Mengde-felt: [100] g (editable)                       │
│ • Totalt: "100g = 240 kcal, 8g protein"                │
│ • Måltidsvalg (hvis ikkje valgt): [Velg måltid dropdown]│
│ • [Legg til]-knapp (primary color)                      │
│ • [Avbryt] (secondary)                                  │
│ • ☆ Favoritt-toggle (øverst høyre)                      │
└─────────────────────────────────────────────────────────┘
         ↓ [Bruker endrer mengde til 150g]
         ↓ [Legg til]-knapp kalkulert: 150 × 240/100 = 360 kcal
         ↓ [Bruker trykker "Legg til"]
┌─────────────────────────────────────────────────────────┐
│ 4. KOMPAKT BEKREFTELSE                                  │
│ ✓ "150 g Brød, rostaboost lagt til Lunsj"     [Angre] │
│   "Lagret på enheten"                                  │
│ • Ikke-modal, forsvinner etter 4 sekunder               │
│ • Haptikk: success, lyd: beep (om ikke muted)           │
└─────────────────────────────────────────────────────────┘
         ↓ [Kamera fortsetter, mengde=100g, måltid=LUNSJ]
         ↓ [Cycle repeats]
```

### **Flow B: "Ikke funnet"-flow**

```
┌─────────────────────────────────────────────────────────┐
│ 1. KAMERA                                               │
│ • Strekkode skannert                                    │
└─────────────────────────────────────────────────────────┘
         ↓ [API-oppslag returnerer 404]
         ↓ [Haptic: warning pulse, lyd: off]
┌─────────────────────────────────────────────────────────┐
│ 2. PRODUKT-IKKJE-FUNNET                                 │
│ "Produktet finnes ikkje. Vil du legge det til?"         │
│ • Strekkode-display: "5900234567890"                    │
│ • [Ja, opprett] (primary)                               │
│ • [Nei, skann igjen] (secondary)                        │
└─────────────────────────────────────────────────────────┘
         ↓ [Bruker trykker "Ja, opprett"]
┌─────────────────────────────────────────────────────────┐
│ 3. OPPRETT PRODUKT - STEG 1 (MINIMUM)                  │
│ "Fyll inn minimum-feltene"                              │
│ • Produktnavn: [____]                                   │
│ • Kcal per 100g: [____]                                 │
│ • Protein (g per 100g): [____]                          │
│ • Karbohydrater (g per 100g): [____]                    │
│ • Fett (g per 100g): [____]                             │
│ • [Fullfør senere] [Legg til og bruk nå]                │
└─────────────────────────────────────────────────────────┘
         ↓ [Bruker velger "Fullfør senere"]
         ↓ [Produkt lagres lokalt som "unverified"]
         ↓ [Bruker sendt tilbake til Home]
         ↓ [Synk-event queued for backend]
```

### **Flow C: Deling via link**

```
┌─────────────────────────────────────────────────────────┐
│ 1. PRODUKTKORT (som bruker A)                           │
│ • [Del]-knapp                                           │
└─────────────────────────────────────────────────────────┘
         ↓ [Bruker A trykker "Del"]
┌─────────────────────────────────────────────────────────┐
│ 2. DELING-OPTIONS                                       │
│ • [Kopier link] – Kopy til clipboard                    │
│   "matlogg://share/abc123xyz"                          │
│ • [Del via...] – iOS share sheet (iMessage, Mail, etc) │
│ • [Avbryt]                                              │
└─────────────────────────────────────────────────────────┘
         ↓ [Bruker A sender link til Bruker B via iMessage]
         ↓ [Bruker B mottar link, trykker på den]
         ↓ [Deep link activates matlogg://share/abc123xyz]
┌─────────────────────────────────────────────────────────┐
│ 3. APP RECEIVER (Bruker B)                              │
│ • Deep link handler triggered                          │
│ • Validerer token, API: GET /api/v1/shares/{token}    │
│ • Henter produktdetaljer                               │
│ • Viser produktkort + [Legg til i favoritter]           │
│ • Eller: [Skann & logg] (100g prefill, måltid prompt)  │
└─────────────────────────────────────────────────────────┘
         ↓ [Bruker B trykker "Legg til i favoritter"]
         ↓ [Produkt kopiert til lokal DB]
         ↓ "✓ Lagt til favoritter"
```

---

## 2.3 Edge Cases i Flyter

### **Scenario 1: Bruker skanner mens offline**
- Strekkode lagres i lokal event-kø
- Viser: "Offline – deler av databasen kan mangler. Vil søke når nett er tilbake."
- Tapping "Søk manuelt" → søkebar (navn-basert, lokal DB)
- Når nett tilbake: auto-sync av event-kø

### **Scenario 2: Bruker endrer mengde til 0g**
- Mengde-felt validerer: >0 og ≤10 kg
- Hvis 0: "Vær vennlig angi mengde > 0"
- Hvis >10 kg: "Det ser ut som mye – er du sikker?"

### **Scenario 3: Bruker oppgir kcal som ikke er rimelig**
- Validering: per 100g må være mellom 0 og 900 kcal (realistisk riktignok 0–800)
- Hvis >900: warning "Dette virker høyt – dobbeltkontroll. Fortsett?"

### **Scenario 4: Bruker logger samme vare dobbelt**
- Appen sier ingenting, men lagrer begge (kan endre siden da)
- Etter 2 min: "Hint: Vi merket at du logget Brød to ganger. Vil du slette en?"

### **Scenario 5: Produkt deles, deretter moderatoren sletter det**
- Mottaker: produktet forblir i lokal DB (kopi)
- Mottaker kan fortsette å bruke det offline
- Når online: warning "Dette produktet er fjernet fra fellesbibilioteket, men du kan fortsette å bruke din kopi"

---

## 2.4 Dataflyt & Synkronisering

```
┌──────────────────────────────────────────────────────────┐
│ LOCAL (iOS Device)                                       │
│ ┌────────────────────────────────────────────────────┐   │
│ │ SQLite: Products, Logs, Goals, Favorites, Events  │   │
│ │ (Offline-first)                                    │   │
│ └────────────────────────────────────────────────────┘   │
│         ↕ (enqueuer, background sync)                    │
│ ┌────────────────────────────────────────────────────┐   │
│ │ Event Queue (JSON):                                │   │
│ │ [{ op: "log", product_id, amount, meal, ... }]    │   │
│ └────────────────────────────────────────────────────┘   │
└──────────────────────────────────────────────────────────┘
                         ↕ Network
┌──────────────────────────────────────────────────────────┐
│ BACKEND                                                  │
│ ┌────────────────────────────────────────────────────┐   │
│ │ POST /api/v1/sync                                  │   │
│ │ • Bruker-auth: JWT                                 │   │
│ │ • Body: { events: [...], device_timestamp, ... }  │   │
│ │ • Response: { success: [...], errors: [...] }     │   │
│ └────────────────────────────────────────────────────┘   │
│         ↓                                                 │
│ ┌────────────────────────────────────────────────────┐   │
│ │ PostgreSQL: users, logs, products, goals, etc      │   │
│ │ • Persisting canonical data                        │   │
│ │ • Moderation queue for unverified products         │   │
│ └────────────────────────────────────────────────────┘   │
└──────────────────────────────────────────────────────────┘
```

---

## 2.5 Første logging – kontrollert mot kode 2026-10-04

| Steg | Innhold og handling |
|------|---------------------|
| **1. Intro** | Én skjerm med «Logg første matvare» og «Gå til Hjem». Kort tekst forklarer valgfri konto og lokal lagring uten skybackup. «Logg inn med Apple» nederst åpner Apples dialog direkte i piloten. |
| **2. Søk-fanen** | «Logg første matvare» åpner den vanlige fanen med søk, skanning og manuell registrering. «Gå til Hjem» åpner Hjem direkte. |
| **3. Produktkort** | Kontroller mengde, enhet, kilde og måltid før eksplisitt lokal logging. |
| **4. Søk-fanen** | Bekreftelse og Angre etter vellykket lagring. Mål kan settes senere under Profil → Daglige mål. |

Akseptansekriterier i tillegg til US-1.2:

- Valg av Søk eller Hjem fullfører førstegangsvisningen per profil.
- Introen vises igjen ved omstart hvis brukeren lukket appen før valg. Angre starter ikke onboarding på nytt.
- Tidligere fullført onboarding bevares.
- Lagringsfeil beholder input så brukeren kan prøve å logge på nytt.
- Stor tekst gir vertikale søkehandlinger og rullbart innhold. Kamera etterspørres først ved valgt skanning.
- Meldingen om manglende treff vises etter at katalogen og resultatene er klare. Lokale treff kan brukes mens katalogen klargjøres.

Den tidligere målveiviseren er bevart i kode uten aktiv inngang. Den gamle
flertrinnsbeskrivelsen er erstattet av denne flyten. Se også
[gjeldende førstegangsbruk](../design-and-user-flow.md#førstegangsbruk--kontrollert-mot-kode-2026-10-04).

## Navigasjonsforenkling (2026-10-02)

- Hjem → Se dagslogg åpner hele valgt dag med ett trykk. Måltidsnavn åpner valgt måltid.
- Synlige varer på Hjem åpner redigering direkte; mengdefelt og lagring gir tre trykk utenom skriving.
- Hjem, bunnmeny og dagslogg bruker samme Loggfør-ark og beholder dato/måltid.
- Registrer manuelt er alltid tilgjengelig og leder til lokal produktlagring og mengdevalg.
- Lagrede måltider har fast inngang også ved tom liste, og maler har synlig handlingsmeny.
- Gjenbruk i dagsloggen samler maloppretting og kopiering fra i går.
- Energi på Hjem krever ikke mål; eksisterende skjulvalg beholdes. Ingen ny datainnsamling.

### US-3.2 tillegg: antall porsjoner (2026-10-02)

- Velg en dokumentert porsjon eller hel pakke og angi antall med felt eller −/+.
- Eksempel: 2 × 37,5 g vises som 75 g og lagres med antall og historisk grunnlag.
- Mengdevalget viser en samlet oppsummering, for eksempel «1 beger · 150 g»
  eller «2 Polarbrød · 75 g», før logging. Direkte mengde viser g/ml.
- Antall, kilde/enhet og næring bevares etter omstart og ved redigering.
- Direkte gram/ml fungerer for varer uten egnet porsjonsgrunnlag.
- Egne nye porsjoner er utenfor dette leveransescope-et.

### Manuell registrering: næringsgrunnlag (2026-10-03)

- Velg 100 g, 100 ml eller porsjon/stykk før næringsverdier fylles inn.
- Porsjon/stykk krever navn og størrelse i g/ml og kan brukes som antall i produktkortet.
- Bytte av grunnlag med utfylte næringsfelt krever bekreftelse og ny inntasting.
- Registreringen fungerer offline og beholder brukerkilde og originalinput lokalt og i synkpayload.

Dette utvider tidligere avgrensning om ingen egne nye porsjoner for manuelt
opprettede produkter; generell porsjonseditor for andre produkter er fortsatt utenfor scope.

### Profilsletting (7. oktober 2026)

Under Profil → Innstillinger tilbys «Slett alle lokale data» uten konto.
Bekreftelsen forklarer at logger, mål, bilder og personlige detaljer for aktiv
profil fjernes permanent; andre profiler bevares. Med konto skilles «Fjern
lokale data» fra «Slett konto». Kontosletting krever nett for serverbekreftelse.
Bekreftet serversletting lagres før lokal opprydding; oppryddingen gjenopptas
ved omstart uten ny innlogging. Ved feil finnes «Fullfør lokal sletting» på
velkomstskjermen. Uteblitt serversvar vises som usikker kontostatus og må
kontrolleres via support; lokal opprydding omtales ikke som serversletting.
Eksportkopier utenfor appen omfattes ikke av lokal sletting.

### Uferdig manuell registrering (2026-10-07)

- Ufullstendig og ugyldig input lagres som lokalt utkast uten å inngå i matloggen.
- Omstart tilbyr Fortsett/Forkast for aktiv profil og beholder dato og måltid.
- Produkt, produkthendelse og overgang til mengdevalg lagres atomisk.
- Matlogg, logghendelse og fjerning av utkast lagres atomisk med stabile entitets-ID-er.
- Utkast synkroniseres ikke og slettes ved forkasting, fullført logging eller lokal profilsletting.
- Måltidsmalbygging og øvrige redigeringsskjermer omfattes ikke av første leveranse.

### Navnesøk med global utvidelse

- Lokale treff vises mens brukeren skriver; «Søk» henter norske Open Food Facts-treff.
- Etter et eksternt søk kan brukeren velge «Søk i hele verden», også ved null treff.
- Globale treff legges i en egen seksjon etter eksisterende treff. Produkt-ID og strekkode dedupliseres.
- Global lasting og nettfeil beholder eksisterende treff; feil tilbyr nytt globalt forsøk.
- Endret søketekst eller profil forkaster gamle svar og nullstiller global utvidelse.
- Næringsdata, enheter og kilde følger samme validering som norske treff.

### Søk etter tidligere logget mat (2026-10-09)

Som bruker som søker «yoghurt», skal jeg raskt finne en yoghurt jeg har logget
tidligere. «Tidligere logget» viser opptil tre produkter fra hele min lokale
logghistorikk på beste tilgjengelige tekstpresisjonsnivå. Favoritter prioriteres
ved lik presisjon, deretter sist logget. Et presist nytt treff skal ikke skyves
ned av svakere historikktreff. Presise søk som «yoghurt jordbær» utelater
historikk som ikke matcher. Se [rangeringen i design- og brukerflyten](../design-and-user-flow.md). Øvrige produkter, inkludert eldre
historikktreff, vises under «Andre treff» uten duplikater. Tomt søk beholder
favoritter og seks nylige varer. Flyten fungerer offline og åpner vanlig
produktkort med mengdevalg.

### Flervalg i dagsloggen (9. oktober 2026)

- «Velg» → marker individuelle registreringer, hele måltidsgrupper eller hele dagen.
- «Lagre som måltid» → kontroller utvalget og navn, velg foreslått kategori ved
  blandede grupper → lagre lokal mal. Dagboken påvirkes ikke; maks 50 varer.
- «Slett» → bekreft antall → slett utvalget atomisk lokalt → samlet «Angre».
- Avbrutt/feilet lagring beholder valget. Dato-/profilbytte og lukking nullstiller det.
- Samme produkt kan markeres som separate registreringer. Flytting/kopiering av
  utvalg inngår ikke.

### Manuell inntasting av strekkode

«Skriv inn strekkode» finnes på skanneskjermen, også uten kameratilgang.
Når tallfeltet har fokus, viser navigasjonslinjen «Ferdig» som lukker tastaturet
uten å sende eller endre input. Knappen skal være tilgjengelig også med største
tekststørrelse på fysisk iPhone.
Dette gjør «Finn produkt» og validering tilgjengelig også ved største tekststørrelse.
Et ark tar imot GTIN med 8, 12, 13 eller 14 sifre, støtter innliming og
validerer kontrollsiffer før eksplisitt «Finn produkt». Innledende nuller
bevares; GTIN-14 normaliseres som ved eksisterende Data Matrix-oppslag.
Kameradeteksjon pauses under inntasting og oppslag. Samme lokale/eksterne
produktoppslag og produktkort brukes, med valgt måltid og dato beholdt.
Feil beholder input og tilbyr nytt oppslag, navnesøk eller manuell
produktregistrering med strekkoden videreført. Lokale treff fungerer uten
nett; ukjente eksterne produkter krever nett.

### Gjenoppretting av profiltilknytning (2026-11-06)

Ved omstart før kontokobling er bekreftet vises samme bekreftelse igjen, med
lokal profil som aktiv eier. Bekreftet flytting som ble avbrutt fullføres ved
neste validerte innlogging på samme konto. Avbryt må fullføre utlogging før
ny kontohandling kan starte. Dataene forblir lokale.

Under Personlige detaljer vises «Gjenopprett eldre opplysninger» bare når
eldre globale opplysninger mangler eier. Handlingen viser først en bekreftelse
uten persondata. Ved «Knytt til denne profilen» fylles manglende lagrede felt
fra de eldre opplysningene; eksisterende lagrede verdier beholdes. Ulagrede
skjemaendringer erstattes, som opplyst i dialogen. Avbryt lar eldre data ligge
urørt. Handlingen endrer ikke mål eller vekthistorikk og krever ikke nett.

### Valgfri matgruppe for egne produkter (2026-11-06)

- Manuell registrering tilbyr «Matgruppe (valgfritt)», med «Ikke valgt» som standard.
- Et kategoriikon forhåndsvises; eget bilde prioriteres i matvarelistene.
- Valget bevares ved gjenoppretting av et lokalt registreringsutkast.
- Produktkortet for egne matvarer tilbyr samme valg og lagrer på enheten.
  Feil beholder forrige valg og viser mulighet til å forsøke på nytt.
- Eksisterende matvarer uten bilde/kjent kategori bruker et nøytralt tallerkenikon.
- Endringen innfører ingen automatisk gjetting fra navn, bilde eller næringsverdier.
