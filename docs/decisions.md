# Beslutningslogg

Bruk denne filen for varige valg som påvirker produktretning, arkitektur, datakontrakter eller drift. Hold hvert innslag kort: dato, beslutning, begrunnelse og konsekvens.

## 2026-12-20 – Detaljert vareernæring og Apple Helse

Bevar alle deklarerte felt i den avtalte næringslisten i produktet og
matloggen når varekilden oppgir dem. Hold kJ, stivelse og sukkeralkoholer
i den lokale matloggen. Helse får én energiverdi, natrium for salt og
støttede detaljer, inkludert enumettet og flerumettet fett, ved valgt
detaljdeling og gitt skrivetilgang. Historikk deles bare etter periodevalg
og bekreftelse, med verdier som allerede finnes i matloggen.

## 2026-12-19 – Kombinasjon av varekilder (under undersøkelse)

I utvalget på 100 MENY-varer fant Open Food Facts 91 og Kassalapp 99
strekkoder. Kassalapp ga åtte ekstra treff ved manglende treff og kunne
fylle 14 entydige pakningsmengder med enhet som passet næringsgrunnlaget
i Open Food Facts. Elleve varer hadde flere ulike pakningsmengder hos
Kassalapp etter normalisering.

I Matinfo-utvalget fant Open Food Facts 8 av 10 Coop-varer og 10 av 10
REMA-varer. Kassalapp fant henholdsvis 7 og 10. Kombinert ga kildene 19 av
20 treff, hvorav Coop bringebærsyltetøy bare kom fra Kassalapp. MENY kan
favorisere Kassalapp, Coop-utvalget kom fra Røra, og REMA-utvalget var
hovedsakelig tørrvarer, hermetikk og juice.

Etikettfotoene viser at både tall og beregningsgrunnlag må kontrolleres.
Coop ananasjuice oppgir 51 kcal per 100 ml på etiketten, mot 15,15 fra
Open Food Facts. For Prima eplejuice samsvarer Open Food Facts med
etikettens 42 kcal per 100 ml. REMA tunfisk deklarerer næring per 100 g
drenert vare. Kassalapps pakningsvekt på 185 g gir alene ikke grunnlag for
å beregne næring for hele boksen.

**Verifisert i lokal QA.** Python-prototypen ble kjørt med lagrede API-svar
for begge utvalgene, til sammen 120 varer. Den viste 104 brukbare Open Food
Facts-treff og gjorde 35 Kassalapp-oppslag. Oppslagene ga 15 pakningsmengder
med samme enhet som næringsgrunnlaget og 13 forhåndsutfylte manuelle kladder,
hvorav 10 med pakningsmengde. Det kom ingen nye loggbare treff med dokumentert
næringsgrunnlag eller valg for hel pakke. Medianen for de 27 ekstra kallene
med registrert tid var 166 ms i de lagrede målingene. Responstiden i appen
gjenstår å måle. Prototypen er bevart i commit `a68e04a` på
`codex/kassalapp-barcode-qa`. Alle sju enhetstestene bestod ved ny kjøring.

I den separate iOS-prototypen ble et brukbart Open Food Facts-treff vist
før Kassalapp-oppslaget. Den lokale proxyen holdt Hobby-nøkkelen på
serversiden og returnerte navn og entydig pakningsmengde for eksakt GTIN.
Simulatoren viste pakningsinfo på 100 g for knekkebrød (`7311143551100`)
og 185 g for tunfisk (`7032069727508`). Tunfiskkladden hadde tomme
næringsfelt og ingen porsjon for hel boks. Navneforslaget for bringebærsyltetøy
(`7025110095374`) bestod med testdata i første runde. Den senere
regresjonskjøringen og den isolerte omkjøringen stoppet ved «Skriv inn
strekkode». Den korrigerte QA-appen ble bygget og signert. Fysisk
kameratest gjenstår. På `main` går vanlige strekkodeoppslag fra SQLite til
Open Food Facts.

**Neste steg.**

1. Finn igjen eller gjenopprett iOS-prototypen og sammenlign med dagens
   appflyt på begge utvalgene. Mål tid til første treff, antall tilleggskall,
   nye loggbare treff, brukbare pakningsvalg og oppførsel ved timeout,
   HTTP 429 og ugyldige svar.
2. Avklar hvorfor syltetøytesten stoppet, og verifiser de tre strekkodene
   med kamera på fysisk iPhone i den isolerte QA-appen.
3. Avklar vilkårene for bruk av Kassalapp-data før produksjon, inkludert
   eventuell bruk av næringsverdier. Visning av tredjepartsbilder vurderes
   separat.

## 2026-12-19 – Produktbilder til varekatalogen (under undersøkelse)

Bildeundersøkelsen brukte strekkodene fra sammenligningen av næringsgrunnlag
og pakningsmengde 18. desember 2026. Utvalget besto av 14 varer fra første
testrunde og seks norske drikkevarer som ble lagt til i andre runde.
Open Food Facts lastet 20 frontbilder og Kassalapp 17. Alle de 17
Kassalapp-treffene hadde et fungerende bilde fra
`bilder.ngdata.no`. De tre Coca-Cola-varene manglet i Kassalapp.
Kassalapp-bildene var mer ensartede. Litago 500 ml hadde et rent pakningsfoto,
og Kvikk Lunsj viste tydelig sekspakningen. Open Food Facts-bildet for samme
Kvikk Lunsj-strekkode så ut som en enkeltpakning. Utvalget sier lite om
dekningen i hele katalogen.

**Retning til videre undersøkelse.** Velg frontbilde for eksakt GTIN og riktig
pakning uavhengig av næringskilde. Vurder Open Food Facts som reserve der
bildet passer varen og lisensvilkårene er oppfylt.

**Åpent.** Avklar hvem som kan gi Spor Mat bruksrett til bildene fra
`bilder.ngdata.no`, og undersøk tilgang, pris og tillatt visning og
mellomlagring i Tradesolution MediaStore. Kassalapps API-tilgang gir ingen
bruksrett til tredjepartsbildene. Ingen bildekilde er besluttet.
[Kassalapps FAQ](https://kassal.app/api/faq#kan-jeg-bruke-produktbildene-fra-api-et)
og [Tradesolution MediaStore](https://tradesolution.no/artikler/mybrand-mediastore/).

## 2026-11-25 – Viderefør praksis for lesefeil og teknisk gjeld

**Beslutning:** Feilformidlende domene-lesing, eksplisitt cachefallback,
kontekstvern ved retry, bevart transaksjonseierskap ved filoppdeling og
kandidatbundne QA-bevis gjøres til varige krav i arkitekturprinsippene,
AGENTS.md og relevante prosjekt-skills.

**Konsekvens:** Kravene gjelder ny og endret kode. Eksisterende avvik skal
ikke kopieres videre eller omtales som løst bare fordi reglene er skrevet.
Runde 2 i utbedringsplanen er fortsatt ikke startet, etter brukerens instruks.
Legacy beholdes etter eksisterende cutoverkrav; ingen avvikling godkjennes her.

## 2026-09-28 – Supabase erstatter egen auth- og synkbackend

**Beslutning:** Supabase Auth, PostgreSQL, RLS og Edge Functions overtar konto,
opplastingssynk og kontosletting. Synkkontrakt v1 og local-first-køen beholdes.
Staging og produksjon er separate EØS-prosjekter. E-post må bekreftes, og
Supabase kan koble Apple og verifisert e-post med samme adresse automatisk.

**Begrunnelse:** En driftet auth- og databaseplattform fjerner egen tokenrefresh,
passordlagring og nettverkstilgang til en utviklermaskin, samtidig som
eierskapsreglene kan håndheves i databasen og Edge Functions.

**Konsekvens:** `supabase/` er teknisk sannhetskilde for ny serverkode. Direkte
domene-skriving fra klienten er sperret; `apply_sync_event_v1` henter alltid
eier fra `auth.uid()`. Produksjonssynk forblir av til staging, fysisk iPhone,
backup/restore og intern TestFlight er godkjent. NestJS/Prisma beholdes kun som
midlertidig referanse fram til stabil pilot og skal ikke reaktiveres etter
produksjonscutover.

## 2026-09-25 – Ekstern produktkatalog er lokal cache

**Beslutning:** Open Food Facts brukes direkte fra iOS for strekkodeoppslag via
API v3 og for eksplisitt innsendt navnesøk. Treff må ha komplett kcal- og
makrogrunnlag, får stabil lokal identitet fra `kilde + ekstern ID` og caches
uten `product.upsert`. Kilde, ernæringsgrunnlag, revisjon, hentetid og relevante
datakvalitetsvarsler bevares. Brukerskapte produkter beholder eksisterende,
atomiske domene- og synkskriving.

**Begrunnelse:** Dette gir rask MVP-integrasjon og offline gjenbruk uten å gjøre
tredjeparts katalogdata til brukereid synkdata. Eksplisitt navnesøk respekterer
Open Food Facts' lavere søkerate, og manglende ernæring gjettes ikke som null.

**Konsekvens:** Synkkontraktens wire-format og schema-versjon endres ikke.
Produktdetaljer viser datakilde og lisenslenker. Backendfasade og bulkimport av
Open Food Facts-dump vurderes først når trafikk, søkekvalitet eller drift tilsier
at direkte klientoppslag ikke lenger er tilstrekkelig.

## 2026-09-25 – Én generisk loggføringsinngang på Hjem

**Beslutning:** Den separate raden med «Søk etter mat» og «Skann» fjernes fra
Hjem. Den vedvarende «Loggfør»-handlingen er den generiske inngangen til søk,
skanning og manuell registrering. Legg-til på måltidskort og personlige
hurtigvalg beholdes fordi de gir henholdsvis måltidskontekst og en kortere
gjenbruksflyt.

**Begrunnelse:** Den generiske raden dupliserte både Loggfør-arket og Søk-fanen
og konkurrerte med appens avtalte primærhandling. Fjerningen gir et roligere
Hjem uten å fjerne noen loggføringsmetode.

**Konsekvens:** Generisk skanning fra Hjem krever først trykk på «Loggfør».
Søk og skanning forblir separate, tekstmerkede handlinger i Loggfør-arket og
Søk-fanen. Ingen data-, synk- eller arkitekturkontrakter endres.

## 2026-09-17 – Normative produkt- og designdokumenter

**Beslutning:** `product-brief.md`, `design-and-user-flow.md` og
`design-system.md` er overordnede normative kilder for henholdsvis produktretning,
UX og visuelle regler. Detaljspesifikasjonene under `docs/specs/` beholdes som
utdypende krav- og referansemateriale. Kode og `current-state.md` avgjør hva som
faktisk er implementert.

**Begrunnelse:** Produkt- og designretningen var spredt over flere dokumenter
med enkelte eldre eller motstridende beskrivelser. Et tydelig hierarki reduserer
duplisering og gjør fremtidige produkt- og UI-beslutninger enklere å kontrollere.

**Konsekvens:** Varige endringer i produktløfte, informasjonsarkitektur eller
designregler oppdaterer det relevante normative dokumentet. Berørte
detaljspesifikasjoner oppdateres samtidig når avviket ellers ville skapt tvil.

## 2026-09-15 – Prosjektstruktur og agentarbeidsflyt

**Beslutning:** Behold ett Xcode-prosjekt og eksisterende appstruktur, samle spesifikasjoner i `docs/specs/`, og bruk `AGENTS.md` med domeneavgrensede skills i `.agents/skills/`.

**Begrunnelse:** Prosjektet er foreløpig lite nok til at en større fysisk kodeomlegging eller moduldeling ville gitt mer flyttekostnad enn verdi. Dokument- og agentstrukturen gjør ansvar og sannhetskilder tydelige uten å risikere byggeoppsettet.

**Konsekvens:** Nye filer følger eksisterende feature-/laginndeling. Separate Swift Packages eller større arkitekturomlegging vurderes først når kompileringstid, testbarhet, gjenbruk eller eierskap gir et konkret behov.

## 2026-09-15 – Varm visuell retning og fem hovedfaner

**Beslutning:** MatLogg bruker et varmt, kortbasert designsystem med avrundet systemtypografi og fem hovedfaner: Hjem, Søk, Legg til, Fremgang og Profil. Home viser alltid alle fire måltider, mens detaljert redigering åpnes som en filtrert dagslogg.

**Begrunnelse:** Retningen kombinerer en vennlig, lett tilgjengelig førsteside med en komplett dagsoversikt og gjør søk, logging og fremgang raskt tilgjengelig uten å endre domenemodellen.

**Konsekvens:** Favoritter og nylig brukt hører til Søk, den sentrale fanen åpner en legg-til-meny, og nye skjermer skal bruke semantiske farger og dynamiske, avrundede systemfonter. Safe Mode, local-first-lagring og synkkontrakter forblir uendret.

## 2026-09-15 – Pragmatisk MVVM og versjonert local-first-synk

**Beslutning:** iOS-klienten følger avhengighetsretningen `View → ViewModel → Repository → Service/local store/API`. `AppState` begrenses til appomfattende koordinering. Lokal domeneskriving og synkhendelse er én atomisk operasjon, og klient/backend deler en eksplisitt, versjonert kontrakt. Backend validerer input og håndhever eierskap fra autentisert identitet.

**Begrunnelse:** Tydelige grenser gir testbare features og hindrer at UI, global state og infrastruktur vokser sammen. Atomisk køskriving, idempotens og eierskapskontroll er nødvendig for en trygg local-first-modell.

**Konsekvens:** Nye features skal følge `docs/architecture-principles.md`. Kontraktsendringer må oppdateres på begge sider og dokumenteres. Produksjonssynk aktiveres ikke før integrasjonstester for retry, duplikater og eierskap er grønne.
## 2026-09-16 – Referansedrevet Home og hurtiglogging

- Home bruker en varm, kortbasert retning med stor kaloristatus, separate makrokort, full måltidsoversikt og en egendefinert femfaners bunnlinje.
- Den sentrale Legg til-handlingen åpner et tilgjengelig bunnark med måltidsvalg, søk, skanning, manuell registrering, favoritter og nylig brukte produkter.
- Den kanoniske lagrings- og synkverdien `snacks` beholdes, men presenteres som «Kveldsmat». Dette unngår datamigrering og kontraktsendring.
- Safe Mode skal fjerne skjulte verdier og tilhørende tilgjengelighetstekst, ikke maskere dem med avslørende plassholdere.

## 2026-09-16 – Versjonerte lokale SQLite-migrasjoner

**Beslutning:** Det lokale SQLite-skjemaet versjoneres med `PRAGMA user_version`. Hver migrasjon kjøres i en egen transaksjon, og versjonen økes bare når hele migrasjonen er vellykket.

**Begrunnelse:** Local-first-data må overleve appoppgraderinger. Idempotente, transaksjonelle migrasjoner gjør eksisterende installasjoner oppgraderbare uten tabellsletting eller delvis oppdatert skjema.

**Konsekvens:** Alle fremtidige lokale skjemaendringer får en ny, eksplisitt migrasjonsversjon og en test for oppgradering og databevaring. En database som er nyere enn appens støttede versjon åpnes ikke, for å unngå stille korrupsjon. Dette endrer ikke synkkontrakt v1 eller backendens Prisma-skjema.

## 2026-09-16 – Versjonert PostgreSQL-baseline

**Beslutning:** Backendens eksisterende Prisma-modell får en innskrevet
baseline-migrasjon, og databasespesifikke synkegenskaper verifiseres i en egen
PostgreSQL-integrasjonstest.

**Begrunnelse:** Prisma-skjemaet alene er ikke en deploybar eller sporbar
databasehistorikk. Idempotens, transaksjonell rollback og eierskap må testes mot
den faktiske databasen, ikke bare som isolerte kontraktsregler.

**Konsekvens:** Lokale og senere produksjonslignende miljøer bruker
`prisma migrate deploy`. Produksjonssynk forblir deaktivert til testen er grønn
mot PostgreSQL og de resterende retry- og klient–server-portene er bestått.

## 2026-09-16 – iOS 17, e-postauth og sletting med retensjonsperiode

**Beslutning:** Minimumsplattformen er iOS 17. MVP viser bare fungerende
e-post/passord-auth. Kontosletting fjerner lokale data etter godkjent serverkall,
revokerer servertilgang umiddelbart og purger personlige domenedata etter 30 dager.

**Begrunnelse:** Produktet skal ikke vise døde innloggingsvalg eller love sletting
som bare logger ut. iOS 17 gir en realistisk kompatibilitetsgrense for dagens
SwiftUI-implementasjon.

**Konsekvens:** Apple/Google er senere scope. Brukeropprettede produktbidrag
anonymiseres ved purge, mens logger, mål, favoritter, vekt og inbox-data slettes.
Produksjonssynk forblir deaktivert.

## 2026-09-20 – Daglige mål får egen redigering og forslag som utkast

**Beslutning:** Profil åpner en egen målredigering. Beregningsveiviseren lager
et forslag som brukeren først anvender på utkastet og deretter lagrer.
Førstegangs-onboarding beholdes. Forslagsveiviseren leser eksisterende
personopplysninger, men skriver dem ikke.

**Begrunnelse:** Gjentatt redigering skal bevare egendefinerte makromål og være
raskere enn onboarding. Ingen implisitt nyberegning skal erstatte lagrede mål.

**Konsekvens:** `DailyGoalsViewModel` eier utkast, validering og lagringsstatus,
og `GoalSuggestionViewModel` eier beregningsvalgene. Avhengigheter settes sammen
ved app-roten. Eksisterende lokal transaksjon og synkkontrakt gjenbrukes;
produksjonssynk forblir deaktivert. Uendret lagring skriver ingen ny hendelse.
Skjulte mål er ikke redigerbare før brukeren endrer visningsvalget i Innstillinger.

## 2026-09-20: Gjenbruk av enkeltmåltid før målbaserte matforslag

**Beslutning:** Første utvidelse er et frivillig forslag om gårsdagens måltid
på Hjem, med mengdejustering og angre. Ingen mønstermotor, helgeregler eller
rest-kalkulator innføres. Se [scope](meal-reuse.md).

**Begrunnelse:** Direkte gjenbruk støtter rask logging og kan prøves uten nye
målberegninger, ekstra innsamling av data eller ekstern AI.

**Konsekvens:** Egen ViewModel injiseres ved app-roten. Repository får atomiske
batchoperasjoner for logger og tilhørende eksisterende synkhendelser. Ingen
synkkontrakt eller produksjonsflagg endres. Brukertest gjenstår.

## 2026-09-23 – Målforslag uten gjettet standardverdi

**Beslutning:** Automatiske kaloriforslag krever komplett beregningsgrunnlag for
en voksen: gyldig vekt, høyde, alder 18+ og valg av kvinne- eller mannvarianten
i den eksisterende Mifflin–St Jeor-formelen. Ved manglende eller annet grunnlag
viser appen et tomt felt for eget mål fremfor et aktivitetsbasert standardtall.
Forslaget omtales som et estimert startpunkt. Standard makroprofiler følger
NNR 2023-intervallene for voksne.

**Begrunnelse:** Et generelt enkelttall og en udokumentert kjønns-/formelkonstant
ga falsk presisjon. Makroprofilen merket «anbefalt» lå samtidig utenfor nordiske
referanseintervaller for protein. Den nye avgrensningen er ærligere uten å gjøre
MatLogg til et medisinsk rådgivningsprodukt eller samle inn flere sensitive data.

**Konsekvens:** Brukere under 18 og brukere uten støttet beregningsgrunnlag kan
fortsatt angi egne mål eller bruke appen uten synlige mål. Eksisterende lagrede
mål, local-first-lagring og synkkontrakt endres ikke. Beregningen er ikke
tilpasset graviditet, amming eller medisinske ernæringsbehov.

## 2026-09-23 – Ikke-modal bekreftelse etter matlogging

**Beslutning:** Den modale mini-kvitteringen erstattes av en kompakt melding med
vare, mengde, måltid, «Lagret på enheten» og Angre. Meldingen forsvinner etter
fire sekunder. Ved strekkodeskanning fortsetter kameraet automatisk.

**Begrunnelse:** Kvitteringsarket gjentok informasjon brukeren nettopp hadde
kontrollert og avbrøt en hyppig handling. Den kompakte bekreftelsen gir trygghet
og feilretting uten å legge inn et ekstra steg.

**Konsekvens:** «Skann en til», «Legg til igjen» og «Lukk» fjernes fra
bekreftelsen. Angre bruker eksisterende local-first-sletting og synkhendelse;
datamodell, synkkontrakt og backend endres ikke.

## 2026-09-24 – Fail-closed auth og brukereid synk-idempotens

**Beslutning:** Backend krever eksplisitt `JWT_SECRET` ved oppstart. Den kjente
utviklingsverdien avvises i produksjon, og dev-login krever et eksplisitt flagg
og kan aldri aktiveres med `NODE_ENV=production`. Replay av en synkhendelse
bekreftes bare når eksisterende inbox-rad eies av samme bruker.

**Begrunnelse:** En glemt miljøvariabel eller et åpent dev-endepunkt skal ikke
kunne gi tilgang til produksjonsdata. Idempotens skal heller ikke kunne bekrefte
en event-ID på tvers av brukere.

**Konsekvens:** Alle miljøer som starter API-et må konfigurere `JWT_SECRET`.
Lokale miljøer må i tillegg velge `DEV_LOGIN_ENABLED=true` dersom dev-login
skal brukes. Synkkontraktens wire-format og schema-versjon forblir uendret.

## 2026-09-24 – Lagrede måltider som eget aggregat

**Beslutning:** Et navngitt lagret måltid er en egen brukereid mal med
matvarer, mengder, næringssnapshot og kilde. Bruk av malen oppretter nye,
selvstendige logger; endring av malen påvirker aldri historikk. Første versjon
opprettes fra et allerede registrert måltid og er ikke en oppskriftsbygger.

**Begrunnelse:** Dette gir rask, eksplisitt gjenbruk uten å blande permanent
brukerinnhold med det midlertidige forslaget «fra i går» eller utvide til
oppskrifter og måltidsplanlegging. Snapshotet hindrer stille endring av tidligere
godkjent næringsgrunnlag.

**Konsekvens:** Lokalt skjema økes til v2. Klient og backend støtter
`saved_meal.upsert` og `saved_meal.delete`, men produksjonssynk forblir av og
flerenhetsnedlasting er ikke implementert. Malens lokale skriving og hendelse er
atomisk; logging fra malen gjenbruker eksisterende atomiske loggbatcher.

## 2026-09-26 – Mengdeenhet bevares for væsker

**Beslutning:** Produktets dokumenterte grunnlag kan være per 100 g eller per
100 ml. Logger, gjenbruk, lagrede måltider, eksport og synkhendelser bevarer
`g` eller `ml`. Eldre data uten enhet tolkes som gram. Historiske wire-feltnavn
`grams` og `amountG` beholdes i synkkontrakt v1, men ledsages av eksplisitt enhet.

**Begrunnelse:** Open Food Facts oppgir blant annet Monster Ultra White som
500 ml med næringsverdier per 100 ml. Å vise dette som 500 g mister kildens
enhet og antyder en tetthetskonvertering vi ikke har grunnlag for.

**Konsekvens:** Backend får additive enhetsfelt med database-default `g` og
constraints for `g`/`ml`. Produksjonssynk forblir deaktivert; dersom den senere
aktiveres, må backend med enhetsstøtte rulles ut før klienter som sender `ml`.

## 2026-09-26 – Loggbok og gaffel som appikonretning

**Beslutning:** MatLoggs valgte appikonretning er konseptet med en åpen loggbok,
en gaffel integrert i bokryggen og en korallfarget hake. Ikonet bruker appens
varme krembakgrunn, dype plommefarge og korall som hovedpalett, uten ordmerke.

**Begrunnelse:** Symbolet kobler mat og loggføring direkte, og samsvarer med
appens varme, rolige og konkrete uttrykk bedre enn et generelt helse- eller
kostholdssymbol. Den enkle silhuetten kan også fungere uten tekst.

**Konsekvens:** En 1024 × 1024-master uten transparens eller ytre hjørnemaske er
lagt i appens asset-katalog og kontrollert i liten ikonstørrelse. Standardikonet
brukes også når egne mørke og tonede varianter ikke er definert.

## 2026-09-26 – IO-frie SwiftUI-renderpass

**Beslutning:** SwiftUI-views skal motta ferdig lastede presentasjonsdata og skal
ikke slå opp enkeltobjekter i SQLite fra `body` eller radberegninger. Relaterte
objekter lastes i batch gjennom repository-grensen. Hurtig input-state isoleres
fra kostbare søsken som diagrammer, bilder og lange lister.

**Begrunnelse:** Synkrone radoppslag blokkerer hovedtråden og skalerer som N+1 ved
søk og re-rendering. Bred state-observasjon gjorde også at tastetrykk bygget opp
vesentlig større view-trær enn nødvendig.

**Konsekvens:** ViewModels kan eie presentasjonsoppslag som produktnavn, mens
repositories tilbyr batchlesing. Stabil identitet og `Equatable` brukes målrettet
etter måling; `.id()` skal ikke brukes som en generell ytelsesmekanisme. Dette
endrer ingen domeneskriving, synkhendelse eller wire-kontrakt.

## 2026-09-26 – Stale-while-revalidate for strekkodeprodukter

**Beslutning:** Lokale Open Food Facts-snapshots brukes uten nettverkskall i 30
dager. Eldre snapshots vises umiddelbart og revalideres i bakgrunnen med maks ett
samtidig kall per strekkode. Etter feil beholdes snapshotet og nye forsøk utsettes
i 24 timer. Matvaretabellen-næring overskrives ikke av denne revalideringen.

**Begrunnelse:** Gjentatt logging skal være umiddelbar og fungere offline, men en
permanent cache kan skjule endringer i produsentens næringsinnhold. Periodisk,
ikke-blokkerende revalidering balanserer respons, tilgjengelighet og datakvalitet.

**Konsekvens:** Lokalt SQLite-skjema økes til v3 med indeks på produktstrekkode.
Katalogcache forblir enhetslokal og oppretter ingen synkhendelse. Historiske
logger beholder sine lagrede næringssnapshots; backend- og synkkontrakten endres
ikke.

## 2026-09-27 – Kontrollert feil ved lokal databaseoppstart

**Beslutning:** Feil ved åpning eller migrering av den lokale SQLite-databasen
skal gjøre lageret utilgjengelig uten å slette, nullstille eller erstatte
databasefilen. Appen viser en blokkerende feiltilstand i stedet for å krasje eller
fortsette mot et tomt lager. Skriveoperasjoner avvises eksplisitt.

**Begrunnelse:** Et tomt fallback-lager kan se ut som datatap og ta imot nye
endringer uten sammenheng med den opprinnelige synkkøen. En kontrollert stopp
bevarer local-first-data og gir et trygt grunnlag for senere recovery.

**Konsekvens:** `LocalStore` har kastbar initialisering, migreringer rulles fortsatt
tilbake transaksjonelt, og dekodingsfeil logges uten å endre den berørte raden.
Migreringstester dekker uversjonert database, v2→v3, rollback og ukjent nyere
skjemaversjon.

## 2026-09-26 – Felles nettverksfeil og avgrenset retry

**Beslutning:** Klientens HTTP-kall bruker eksplisitte timeouts og felles
klassifisering av offline, timeout, brutt forbindelse og ugyldig respons.
Idempotente katalogoppslag kan retries én gang ved transportfeil, kortvarig 429
og 5xx; lengre `Retry-After` vises til brukeren. Muterende auth- og kontokall
retries ikke automatisk. Synk respekterer `Retry-After` persistent.

Synkhendelser retries persistent med eksponentiell backoff og jitter. Etter fem
automatiske forsøk, eller ved permanent 4xx/eksplisitt event-avvisning, beholdes
hendelsen som `deadLetter` til brukeren velger et nytt manuelt forsøk. En timer
vekker køen ved `nextRetryAt`, og nettverksmonitoren trigger synk når forbindelsen
kommer tilbake. Produksjonssynk forblir deaktivert.

**Begrunnelse:** Brukeren skal kunne skille reelle tomme søkeresultater fra
nettverksfeil, uten at ikke-idempotente operasjoner dupliseres. Synkdata skal
aldri slettes fordi nett eller server er midlertidig utilgjengelig.

**Avgrensning:** Automatisk refresh-token og endring av sesjons-/tilgangslogikk
inngikk ikke i denne endringen; dette ble senere besluttet separat.

## 2026-09-27 – Roterende refresh-token og ett autentiseringsretry

**Beslutning:** Access-token varer som standard i 15 minutter. Ved 401 på et
autentisert kall bruker iOS et refresh-token fra Keychain, lagrer det roterte
tokenparet samlet og gjentar originalkallet høyst én gang. 403 behandles som
manglende autorisasjon og utløser ikke refresh. Ugyldig eller gjenbrukt
refresh-token avslutter den lokale sesjonen.
Vanlig utlogging fjerner lokale credentials umiddelbart og forsøker deretter å
revokere refresh-sesjonen på serveren uten å blokkere offline-utlogging.

Backend genererer kryptografisk tilfeldige refresh-tokens, lagrer bare SHA-256-
hashen og roterer tokenet atomisk ved bruk. Gjenbruk av et revokert token
revokerer øvrige aktive refresh-sesjoner for brukeren. Refresh-token varer i 30
dager og slettes sammen med brukeren. Revokerte sesjonsrader beholdes frem til
utløp for å bevare gjenbruksdeteksjon; utløpte rader ryddes ved oppstart og
deretter daglig.

**Begrunnelse:** Kortlivede bearer-tokens begrenser skadeomfanget ved lekkasje,
mens rotasjon gir en sømløs sesjon uten å gjøre muterende nettverkskall til
generelle retry-operasjoner. Ett eksplisitt retry etter vellykket refresh er
trygt for synk fordi hendelsene allerede er idempotente, og nødvendig for
kontosletting fordi første 401 betyr at domenekallet ikke ble utført.

**Utrulling:** Prisma-migrasjonen må kjøres før backend med refresh-endepunktet
rulles ut. Ny backend er bakoverkompatibel med eldre klienter; ny iOS-klient kan
logge inn mot eldre backend, men må logge inn på nytt når access-tokenet utløper
fordi eldre svar ikke inneholder refresh-token.
## 2026-09-26 – Bevar desimalpresisjon i næringssummer

- Kaloriverdier bevares som desimaltall fra per-100-grunnlag gjennom logger,
  lagrede måltider, dagsoppsummering og synk. Hele kcal er kun presentasjon.
- Porsjons- og mengdeberegning skalerer lagret snapshot gjennom én felles
  kalkulator. Redigering av en historisk logg bruker dens snapshot og enhet.
- Gram og milliliter konverteres ikke uten dokumentert tetthet. Når
  Matvaretabellen erstatter næringsgrunnlaget, settes basis eksplisitt til
  per 100 g i stedet for å arve en mulig per-100-ml-basis.
- Wire-formatet forblir schema v1 fordi heltall er en delmengde av JSON-tall;
  backend må likevel støtte desimallagring før nye klienter rulles ut.

## 2026-09-27 – Offline-garanti og ærlig synkstatus

**Beslutning:** MatLogg behandler vellykket lokal lagring som fullført arbeid og
synk som en etterfølgende kopi. Egne logger, mål, vekt, favoritter, lagrede
måltider og lokale produktdata skal kunne brukes uten nett. UI skiller mellom
lokalt lagret, ventende, automatisk retry, krever handling og bekreftet tom kø
for denne enheten.

Synkkontrakt v1 løser kun leveringsduplikater gjennom `eventId`. Den skal ikke
hevdes å løse flerenhetskonflikter eller bruke heuristikk på produkt, mengde og
tidspunkt. En senere toveis kontrakt må ha serverrevisjoner og eksplisitt
konflikthåndtering; sletting vinner over samtidig redigering.

**Begrunnelse:** Brukeren må kunne stole på at offline-data ikke er tapt, samtidig
som appen ikke lover konvergens som dagens opplastingskontrakt ikke kan levere.

**Konsekvens:** Produkttekst bruker «lagret på enheten» og presiserer at en tom
kø gjelder endringer fra denne enheten. Produksjonssynk forblir deaktivert, og
innføring av toveis synk krever ny kontraktsversjon og egne konflikt-, retry- og
flerenhetstester.

Klienten teller alle ikke-ferdige køtilstander, viser permanente feil per
hendelsestype og lar brukeren prøve én avvist hendelse på nytt uten å aktivere
alle andre. Nett tilbake omtales som et synkforsøk mens appen kjører eller ved
neste oppstart/foreground, ikke som garantert bakgrunnskjøring. Lokal
brukerbinding av køhendelser er et eget auth-/migrasjonsarbeid og en blocker før
produksjonssynk.

## 2026-09-27 – Brukerbundet lokal synkkø og karantene for legacy-hendelser

**Beslutning:** Alle nye synkhendelser lagrer en lokal `ownerUserId` i samme
SQLite-transaksjon som domenedataene. Synkmotoren kan bare hente hendelser for
aktiv autentisert bruker, og planlagte retries kanselleres ved utlogging eller
brukerbytte. `ownerUserId` er lokal rutingmetadata og sendes ikke til backend.

Ved migrering til lokalt skjema v4 settes alle ikke-ferdige hendelser uten
verifiserbar eierbinding i `quarantined`. De beholdes for sporbarhet, men kan
aldri lastes opp eller aktiveres med manuelt retry. Brukeren ser et generisk
antall i Data og synk, uten hendelsesinnhold.

**Begrunnelse:** Backend bruker bearer-tokenet som autoritativ identitet. Uten
lokal eierbinding kunne en køhendelse opprettet under én konto ellers bli sendt
etter innlogging med en annen konto. Karantene velger dataminimering og
fail-closed fremfor å gjette eierskap fra payload eller nåværende sesjon.

**Konsekvens:** Den tidligere lokale eierbindingsblockeren er lukket, men
produksjonssynk forblir deaktivert til relevante integrasjons- og
produksjonsforberedende tester er kjørt og godkjent.

## 2026-09-27 – Minste produksjonsfundament før synkpilot

**Beslutning:** Backend pakkes som et flertrinns containerimage med separat
migrasjonsjobb og en minimal runtime som kjører kompilert kode som ikke-root.
Produksjonskonfigurasjon feiler lukket ved manglende database eller svak
JWT-hemmelighet. Swagger er av i produksjon, sikkerhetsheadere er på, og auth,
token og synk har per-klient rate limits i tillegg til en global grense.

Backendendringer verifiseres i CI mot midlertidig PostgreSQL med migrasjoner,
kontrakt-, auth-, HTTP- og idempotens-/eierskapstester før runtime-imaget bygges.
Kritiske dependency-funn stopper CI. Kjente high/moderate funn i NestJS 10 må
oppgraderes eller eksplisitt risikovurderes før offentlig produksjon.

**Begrunnelse:** Local-first begrenser konsekvensen av backendnedetid, men ikke
risikoen for misbruk av auth, feil eierbinding eller tap av serverkopier. Dette
er det minste tekniske sikkerhetsnettet for en kontrollert pilot uten å låse
prosjektet til en bestemt skyleverandør.

**Avgrensning:** Endringen oppretter ikke staging, backup, alarmer eller secrets
hos en leverandør og aktiverer ikke produksjonssynk. Disse krever faktiske
verifiseringsresultater etter porten i den interne releaseoversikten.

## 2026-09-27 – Lokal bruk uten konto og valgfri Apple/e-postkonto

**Beslutning:** Førstegangsbruk kan fortsette med en stabil lokal profil uten
konto. Konto med Apple eller e-post/passord er valgfritt. Eksisterende lokale
data knyttes atomisk til kontoen bare etter eksplisitt bekreftelse. Utlogging
skjuler kontodata på enheten og oppretter ikke automatisk en ny identitet.

**Begrunnelse:** Kjerneverdien er local-first logging, og konto skal ikke være
en personvern- og konverteringsbarriere før den gir en tydelig brukerverdi.
Navn er derfor fjernet fra registreringen. Apple-identitet kobles ikke
automatisk til e-postkonto ved lik adresse.

**Konsekvens:** Synk v1 er fortsatt bare opplasting og markedsføres ikke som
backup, gjenoppretting eller flerenhetssynk. Produksjonssynk forblir deaktivert.

## 2026-09-28 – Kostnadsfri, lokal råvarekatalog

**Beslutning:** Appen leveres med en normalisert snapshot av Matvaretabellen og
søker denne lokalt. Open Food Facts beholdes som kostnadsfri kilde for eksplisitt
navnesøk etter merkevarer og strekkodeoppslag. Snapshotet oppdateres med en ny
appversjon, normalt årlig. Automatisk fuzzy kobling skal ikke erstatte næring på
et strekkodeprodukt med data fra en generisk råvare.

**Begrunnelse:** Dette gir norsk råvaresøk uten nettilgang, ingen løpende
API-kostnad og mindre deling av søketekst. Det unngår også at navnelikhet blir
presentert som verifisert næringsdata.

**Konsekvens:** Matvaretabellen-snapshot og ekstern katalogcache er lokal
katalogtilstand og oppretter ikke synkhendelser. Brukeropprettede produkter får
egen lokal eierbinding og følger claim/sletting fra auth-grunnlaget i forrige
commit. SQLite-skjemaet økes til v5; wire-format og synkkontrakt er uendret.

## 2026-09-29 – GS1 Data Matrix brukes bare som produktidentifikator

**Beslutning:** Skanneren støtter GS1 Data Matrix i tillegg til endimensjonale
strekkoder. Klienten trekker bare ut, validerer og normaliserer GTIN fra
Application Identifier 01 før eksisterende lokal cache og Open Food Facts-oppslag.

**Begrunnelse:** Ferskvarer kan merke produktet med GS1 Data Matrix i stedet for
synlig EAN, men MatLogg trenger bare produktidentiteten for ernæringsoppslag.

**Konsekvens:** Pakkedato, holdbarhetsdato, lotnummer og andre sporbarhetsdata
lagres eller sendes ikke. Endringen krever ingen databasemigrasjon, backend- eller
synkkontraktsendring.

## 2026-09-29 – Oda MCP utsettes som mulig fremtidig integrasjon

**Beslutning:** Oda MCP implementeres ikke i nåværende scope. Matvaretabellen og
Open Food Facts forblir gjeldende produkt- og næringskilder.

**Begrunnelse:** Oda kan senere være nyttig for eksplisitt import av konkrete
varer fra handlekurv eller ordrehistorikk, men skal ikke brukes som primær
næringsdatabase uten avklart gjenbruksrett, stabilitet, GTIN-dekning, caching og
personvernkonsekvenser.

**Konsekvens:** Ingen kode, datamodell, personverntekst eller brukerflyt endres
nå. En eventuell senere vurdering skal starte som en valgfri, brukerinitiert
integrasjon og bevare kilde, måleenhet, næringsgrunnlag og loggsnapshot.

## 2026-09-29 – Onboarding starter med trygghet og eksplisitte visningsvalg

**Beslutning:** Velkomsten komprimeres slik at kjernebudskap og handlinger er
synlige uten scrolling på en vanlig iPhone, med scrolling som fallback for liten
plass og stor tekst. Onboarding lar brukeren velge visning før mål og tilbyr en
egen vei for kun loggføring.

**Begrunnelse:** Lokal bruk og lav terskel er appens kjerneverdi. Kalorier, vekt
og mål skal være eksplisitte valg, ikke forutsetninger for å komme i gang.

**Konsekvens:** «Start uten mål», skjulte kalorier og Trygg modus oppretter ikke
et skjult mål. Automatisk estimat krever komplett, støttet grunnlag; ellers kan
brukeren supplere opplysninger, angi et eget mål eller fortsette uten mål.

## 2026-09-29 – Næringsverdier vises alltid, mål forblir valgfrie

**Beslutning:** Safe Mode og separate valg for å skjule kalorier eller mål
fjernes. Kalorier og tilgjengelige makroverdier vises konsekvent når data finnes.
Brukeren kan fortsatt velge kun loggføring uten at et mål eller personlige
opplysninger opprettes.

**Begrunnelse:** MatLoggs kjerne er mat- og ernæringslogging. En fast
næringsvisning gjør onboarding, innstillinger, målredigering og skjermhierarki
enklere, og fjerner tre overlappende presentasjonstilstander. Mål, vekt og
beregningsgrunnlag forblir eksplisitte og valgfrie, og språket skal fortsatt være
nøytralt og ikke-dømmende.

**Konsekvens:** Beslutningen erstatter tidligere Safe Mode- og visningsvalg i
dette dokumentet. Eldre lokale preferansenøkler ignoreres, og eldre mål-JSON med
`safeModeEnabled` skal fortsatt kunne leses. Lokal databasestruktur,
`goal.set`-payload, synkkontrakt og backend endres ikke.

## 2026-09-30 – Vann per glass

Vann logges som én separat registrering per glass på Hjem, med valgt dato og
profileier. Ingen antatt ml-mengde eller helsemål. Egen ViewModel/repository og
atomisk SQLite/synkkø; additive v1-typer på Supabase. Produksjonssynk forblir av.

## 2026-09-30 – Profil, personopplysninger og lokal eksport

Profil prioriterer personlige detaljer, ett redigerbart målkort og innganger
til favoritter/innstillinger. Dupliserte tallkort fjernes. Personopplysninger
redigeres som et eksplisitt utkast; fødselsdato krever valg og bekreftelse,
og lagringsfeil beholder utkastet. Vekt til beregning endrer ikke vekthistorikk
eller eksisterende mål.

Lokal JSON-eksport utvides med gjeldende mål, vekthistorikk, personlige detaljer
og favoritter. UI oppgir de eksporterte datasettene og lover ikke komplett
kontoeksport eller gjenoppretting. Eksport fra en tidligere profil forkastes
ved profilbytte, og midlertidige eksportfiler ryddes etter deling.
Rapporteringsvalg vises som utilgjengelige så lenge SDK-integrasjon mangler.
Auth, slettemekanismer, databaseskjema og synkkontrakt endres ikke.

## 2026-09-30 – Direkte søk og reelt gjenbruk

Søk-fanen viser direkte søk, favoritter og nylig loggede varer. Dupliserte
råvare-/skannesnarveier fjernes. Lokale katalog- og profileide produkter søkes
mens brukeren skriver; Open Food Facts hentes bare ved eksplisitt søkehandling.
Lokale treff beholdes under nettlasting og nettfeil. Manuell fallback bruker
eksisterende produktregistrering og fortsetter til mengdevalg.

Hver søkepresentasjon eier en feature-ViewModel med injisert repository. Gamle
svar forkastes ved nytt søk og profilbytte. Lokal databasestruktur, synkkontrakt
og produksjonsflagg endres ikke. Se [implementeringsplanen](search-implementation-plan.md).

## 2026-09-30 – Isolert demomodus i utviklingsversjonen

Demo bruker egen SQLite-fil (`MatLoggDemo/demo-v1.sqlite`), egen UserDefaults-suite
og lokal profil uten kontoinnlogging eller serversynk. Vanlig lagring og
kontosesjon beholdes ved modusbytte. App-roten bytter hele feature-konteksten,
inkludert ViewModels og navigasjon. Demo er et presentasjonsverktøy tilgjengelig
via DEBUG-kontroller, ikke en ny produksjonsflyt.

Datasettet bruker den medfølgende Matvaretabellen med bevart kilde og enhet,
fiktive mat-/vannlogger og vektdata over 56 dager, favoritter og lagrede måltider.
Opprettelse skjer i en midlertidig database som publiseres først når alt lykkes.
Tilbakestilling erstatter bare demoens database og profilinnstillinger etter
bekreftelse; lokal demoidentitet beholdes. Hendelseskontrakten er uendret.

## 2026-10-01 – Valgfrie produktbilder lagres lokalt

Manuelt registrerte produkter kan ha et kamera- eller bibliotekbilde. Bildet
lagres som valgfri, komprimert JPEG i produktets lokale JSON (maks. 512 piksler
på lengste side, uten original fotometadata). Dette gir atomisk lagring med
produkt og synkhendelse, og følger eksisterende eierskap og sletting uten nye
filer eller migrasjoner. Bildedata utelates fra synkpayload; bildeopplasting og
bilder på andre enheter er utenfor scope. Originalfoto lagres ikke i biblioteket.

## 2026-10-01 – Selvstendig landingsside fra Lovable-prototypen

`matlogg-web/` beholder det godkjente prototypeuttrykket som en separat React-/Vite-side med statisk bygg. Kildekomponenter og stilark er hentet fra Lovable; siden har ingen Lovable-runtime, analyse, database eller ekstern datainnsamling. Illustrative appvisninger merkes eksplisitt som illustrasjoner, og demoen har kun midlertidig state. Betapåmelding og juridiske lenker er plassholdere frem til egen publiseringsgodkjenning. Dette endrer ikke iOS-, backend- eller synkscope.

Publisert som tydelig merket prototype på `https://nithusan.no/MatLogg/` etter brukerens godkjenning 2026-10-01. GitHub Pages-workflowen bygger kun `matlogg-web/`; HTTPS er aktivert. Siden beholder `noindex` til endelig lansering.

Landingssidens statiske appvisninger ble 2026-10-01 erstattet med faktiske simulatorbilder av Hjem, måltider, Søk og Oversikt fra lokal utviklingsversjon med verifisert demomodus. Skjermbildene inneholder fiktive brukerdata. Den separate interaktive nettdemoen beholder illustrasjonsmerking.

Søk/Mengde/Logg-delen ble samme dag endret til en bildeskifter med tre faktiske simulatorbilder fra én loggingflyt. Simulert søk, mengdeberegning og logging på nettsiden er fjernet; knappene velger kun bilde.


## 2026-10-01 – Oppdatering og dekning av strekkodeprodukter

Behold OFF-cache med 30 dagers ferskhet og revalidering ved bruk. Legg til
manuell oppdatering som respekterer providerens ratebegrensning, separate
feiltilstander for ukjent produkt/ufullstendig næringsgrunnlag/tilkoblingsfeil,
og sperre mot å overskrive private produkter. Historiske loggverdier bevares.
Oppslag/cache samles i repository, mens ViewModels eier feature-state. Ingen
endring i backend, synkformat eller databaseskjema. Før pilot og månedlig under
pilot kontrolleres et fast norsk vareutvalg uten innsamling av brukerhistorikk;
ekstra dataleverandør vurderes først når målingene viser behov.

## 2026-10-01 – Måltidslogg først på Hjem

Hjem prioriterer måltider og personlige hurtigvalg foran næringsoversikt og
vann. Måltidene får kompakte seksjoner med skillelinjer fremfor dashboardkort.
Dette understøtter rask matlogging og gir MatLogg et tydeligere særpreg.
Næringsverdier, mål, logging, gjenbruk og lokal lagring beholder eksisterende adferd.

## 2026-10-01 – Valgfritt bilde for lagrede måltider

Lagrede måltider kan ha ett brukervalgt bilde fra iOS-bildevelgeren. Vi bruker
samme lokale lagringsretning som produktbilder: komprimert JPEG uten original
fotometadata i aggregatets JSON, atomisk med mal og synkhendelse. Bildet er
utelatt fra synk, inngår i lokal eksport og slettes med malen/profilen. Dette
utvider tidligere scope uten bilde; kamera og bildeopplasting inngår ikke.

## 2026-10-01 – Rolig dagsoversikt med eksisterende tema

Valgt designretning er prototype 3, tilpasset eksisterende krem-, korall- og
plommefarger. Samlet næringsfelt og en eksplisitt loggknapp kommer før kompakte
måltidsseksjoner. Makrotall og mål beholdes, mens progresjonsstolper fjernes
fra Hjem. Dette erstatter dagens tidligere beslutning om måltidslogg først.
Ingen nye datakrav eller endringer i målberegning, lagring eller synk.

## 2026-10-01 – Måltidsrom erstatter primær dagslogg

Hjem sender dato og måltid til loggskjermen. Ett måltid om gangen er primær
visning; hele dagen er fortsatt tilgjengelig. Produktbilder, navn og mengder
prioriteres foran per-vare-kalorier. Totaler viser hele valgt måltid, uavhengig
av søk. Eksisterende redigering, sletting/angre, måltidsmaler og dagkopiering
beholdes. Ingen endringer i lagring eller synkkontrakt.

## 2026-10-02 – Første logging før oppsett

Førstegangsbruk starter direkte i søk med automatisk lokal profil etter
sesjonsgjenoppretting. Konto forblir valgfri. Introduksjon, personvernside,
måloppsett og oppsummering fjernes fra inngangsveien; eksisterende daglige
mål under Profil gjenbrukes. Første bekreftede lagring eller eksplisitt
«Gå til Hjem» avslutter onboarding. Eksisterende fullføringsstatus bevares.
Lagring, eierskap og synkkontrakt endres ikke.

## 2026-10-02 – Respons ved lokal logging og innlasting

Asynkrone DatabaseService-kall kjører det synkrone LocalStore-arbeidet på en
seriell IO-kø uten å blokkere MainActor. SQLite-transaksjonene og synkkontrakten
beholdes. Rene domeneverdier er eksplisitt nonisolated/Sendable; LocalStore
serialiserer SQLite-tilgang og bruker codecs per kall. Synkrone cacheoppslag
beholdes for eksisterende API-er og er fortsatt mulige korte UI-blokkeringer.

Logging bekreftes etter lokal commit, før oppsummering og synkstatus lastes
på nytt. Søk publiserer lagrede varer før den medfølgende Matvaretabellen
lastes og dekodes på egen kø. Skanning tilbyr søk/manuell registrering under
oppslag og forkaster gamle svar når brukeren går videre. Ingen ny datainnsamling,
endring av kilde/enhet eller aktivering av produksjonssynk.

## 2026-10-02 – Direkte dagslogg og felles loggeinnganger

De fire hovedfanene beholdes. «Loggfør» er en handling; «Se dagslogg» på
Hjem åpner valgt dag uten filter, mens måltidsnavn beholder filtrerte snarveier.
Synlige varer åpner eksisterende redigering direkte. Alle Legg til-innganger
bruker samme ark og fungerende manuell produktregistrering. Lagrede måltider
har fast inngang og synlige valg, og dagsloggen har tekstmerket Gjenbruk-meny.
Hjem viser registrert energi uten krav om mål når eksisterende visningsvalg
er på. Hurtigvalg deles via en root-injisert ViewModel med lokalt repository
og forkasting av gamle forespørsler. Ingen ny lagring, synkformat eller datainnsamling.

## 2026-10-02 – Antall med historisk porsjonsgrunnlag

Porsjonslogging bruker eksisterende dokumentert grunnlag og bevarer et valgfritt
snapshot på logg og lagret måltid. Totalmengde og næringssnapshot beholdes, slik
at katalogoppdateringer ikke endrer historikk. Pakkevekt brukes som hel pakke;
produktnavn og eldre heuristikk brukes ikke til å fastslå stykkvekt. Ny synk er
et additivt v1-felt med eksplisitt null ved direkte mengde. Egne porsjoner og
toveis synk inngår ikke. Serverstøtte må være på plass før ny payload sendes.

## 2026-10-02 – Synknødstopp ved databasegrensen

Direkte authenticated RPC kunne omgå Edge-nødstoppen. Samme eksisterende
app_config-kontroll håndheves derfor også i apply_sync_event_v1, før
inbox-/domeneskriving. SYNC_DISABLED er retrybar på klienten. Auth/grants og
v1-format er uendret. Migrasjonen er testet lokalt og deployet til staging;
produksjonssynk forblir av til resterende releaseporter er verifisert.

## 2026-10-03 – lokale domenedata ved første lansering

Brukeren velger lokal lagring fram til senere skalering. SwiftUI/SQLite og
Supabase Auth beholdes; ingen Flutter/Node/Mongo-migrasjon eller betalt backup.
App-roten og alle SyncEngine-defaults bruker localOnly, uavhengig av backendflagget.
Releasebygg har ingen opplastingspolicy som kan aktiveres med flagg. Synkkøen
beholdes atomisk og hvilende. Framtidig historikkopplasting krever separat
brukervalg og servergrense; kontokobling autoriserer ikke opplasting.
JSON-eksport er ingen apprestore. Hosted recovery-krav gjelder framtidig skyport;
aktive auth-/personvernkrav består. Full enhetsrestore er ikke autorisert.

## 2026-10-03 – Næringsgrunnlag ved manuell registrering

Manuelle produkter kan registreres per 100 g, 100 ml eller navngitt porsjon med
størrelse i g/ml. Eksisterende per-100-modell og porsjonsvalg gjenbrukes;
originalinput bevares som valgfri metadata lokalt og i en additiv utvidelse av synkkontrakt v1.
Porsjoner uten kjent størrelse er utenfor scope. Massegrenser brukes kun for
gram; ml innebærer ingen antatt tetthet. Null kcal og desimaler tillates.

## 2026-10-03 – Bakgrunnsarbeid ved lasting

SQLite-oppslag går gjennom den serielle IO-køen i DatabaseService, også for
produkter, favorittstatus og katalogcache. Måltidsforslag bruker avgrenset
historikk og batchlastede produkter. Søk bruker en actor som gjenbruker
normaliserte felt; katalogkonvertering gjenbrukes utenfor MainActor.
Open Food Facts-parsing, bildeklargjøring, eksport og database-/demoklargjøring
utføres utenfor hovedtråden. UI-state publiseres på MainActor med kontroll av
request-ID/kontekst. App-roten viser lastestatus fram til databasen er klar.
Transaksjoner, eierskap, ernæringsgrunnlag og synkkontrakt endres ikke.

## 2026-10-04 – Samlet dagsstatus på Hjem

Vann samles med energi og makroer i én varm flate over måltidene. Vannraden
beholdes når næring skjules og har uavhengig lasting og feilvisning. Eksisterende
ViewModels, beregninger, lokal lagring og synkkontrakt beholdes.

## 2026-10-04 – Én detaljflate for lagrede måltider

Visning og redigering av et lagret måltid bruker samme detaljflate med eksplisitt
redigeringsmodus. Redigeringskladden starter fra lagret mal, adskilt fra mengder
valgt for én loggføring. Avbryt forkaster kladden etter bekreftelse ved endringer;
vellykket lagring returnerer til oppdatert visning. Eksisterende repositories,
local-first-lagring og synkkontrakt beholdes. Nye matvarer i malen er utenfor scope.

## 2026-10-04 – Nye matvarer i lagret måltidskladd

Redigeringsmodus utvides med matsøk og eget mengdevalg som legger matvarer i
kladden uten logging. Valg av eksisterende produkt oppdaterer mengden på
samme rad uten summering. Kilde, dokumentert enhet og næringssnapshot bevares;
hele malen lagres atomisk med eksisterende repository og synkhendelse.
Skanning, manuell registrering og porsjonsvelger inngår ikke i denne flyten.


## 2026-10-04 – Kort intro før første logging

Ny førstegangsbruk viser én kort introduksjon til appens formål, lokal lagring
og valgfrie mål. «Kom i gang» åpner eksisterende logging med søkefokus.
«Gå til Hjem» er tilgjengelig på begge steg. Fullført onboarding bevares;
avbrutt oppstart starter på introen igjen uten ny lagring av mellomsteg.
Feature-ViewModel eier steget; auth, domenelagring og synkkontrakt beholdes.


## 2026-10-05 – To visuelle introsider før første logging

Introen viser enkel logging og valgfri oversikt på to sveipbare sider med
statiske SwiftUI-illustrasjoner. «Neste» og trykkbare sideindikatorer gir
alternativer til sveiping. «Hopp over intro» åpner logging fra begge sider;
«Gå til Hjem» beholdes på logging. Lokal lagring uten skybackup og eksport
forklares fortsatt ved søket. Feature-ViewModel eier sidevalget, uten ny IO
eller endringer i fullføring, autentisering og synk.


### 2026-10-05 – Diskret loggerekke på Hjem

Brukeren godkjente flamme og dagteller som et avgrenset unntak fra
gamification-avgrensningen. Rekken avledes lokalt fra aktive profileiers
matloggdatoer; etterregistrering og sletting påvirker resultatet. Ingen egen
tellerpersistens, nye synkhendelser, premier eller varsler innføres.


## 2026-10-05 – Fotografier og native sveiping i intro

Tekstbaserte eksempelkort erstattes av to faktiske Pexels-fotografier, bundlet
i asset-katalogen. Kilder og lisens er dokumentert i design-and-user-flow.
Native TabView med page-stil erstatter gest som bare byttet innhold etter slipp.
ViewModel beholder sidevalget; hver side ruller vertikalt ved stor tekst.


## 2026-10-05 – Typografiretning fra prototype 10

Brukeren valgte prototype 10: det rolige hierarkiet fra 09 med kraftigere,
avrundede hovedoverskrifter fra 05. Delte tokens bruker avrundede overskrifter
og vanlig systemfont i brødtekst og metadata. Store næringsverdier skilles fra
overskrifter med `heroValue`, middels vekt og tabellariske sifre. Native
tekststiler beholdes for Dynamic Type. Ingen nye fonter eller brukerinnstillinger.


## 2026-10-05 – Valgfritt navneforslag fra Apple

Apple-dialogen ber om navn og e-post. Delt navn beholdes kun i den lokale
kontoprofilen og tilbys med «Bruk navn fra Apple» under Personlige detaljer.
Eksisterende visningsnavn overskrives ikke; forslaget brukes først ved et
eksplisitt valg og kan redigeres eller fjernes før lagring. Navneforslaget
bevares ved sesjonsgjenoppretting for samme konto og fjernes med kontoprofilen
ved utlogging. Apple deler normalt navn bare ved første godkjenning, så
manglende navn er en vanlig tilstand og hindrer aldri innlogging.


## 2026-10-05 – Innlogging avslutter valgfri onboarding

Vellykket Apple- eller e-postinnlogging fra intro/første logging åpner Hjem
og lagrer onboarding som fullført for kontoen. Har den lokale profilen data,
fullføres overgangen først etter eksplisitt bekreftet kontokobling. Feil eller
avbrudd beholder lokal profil og onboarding. E-postregistrering beholder sin
eksisterende førstegangs- og bekreftelsesflyt.

## 2026-10-07 – Sletting av egne serverprodukter og gjenopptakbar lokal opprydding

Brukeren godkjente at egne serverprodukter slettes ved permanent kontosletting.
Dette erstatter tidligere beslutning om å beholde dem med fjernet eier-ID,
siden fritekst ikke er dokumentert anonymisert. Supabase får versjonert
purge-migrasjon; legacy-purge følger samme regel. Opprinnelig 30-dagersfrist
beholdes og forlenges ikke ved retry.

Klienten lagrer fremdrift per profileier før serverforespørselen og bekreftelse
før lokal sletting. Bekreftet opprydding gjenopptas ved oppstart; ubekreftede
forespørsler sletter ikke automatisk lokale data. Lokal sletting uten konto
bruker samme repository og eksisterende eieravgrensede transaksjon.
Produksjonsutrulling og faktisk backup-/loggretensjon krever separat kontroll.

### 2026-10-07 — Lokal gjenoppretting av manuell logging

Brukerautorisasjon: implementer utkastplanen. Ett registreringsutkast per profil
lagres i egen SQLite v8-tabell, med rå input og stabile produkt-/logg-ID-er.
Kompatibilitetstabellen product_drafts beholdes. Fortsett/Forkast gjenoppretter
manuell produktregistrering og mengdevalg; Lukk beholder utkastet. Produktets
lagring/stegovergang og loggens lagring/utkastfjerning er atomiske med eksisterende
synkhendelser. Utkast har ingen synkhendelser eller automatisk utløp.
Revisjonskontroll og update-only autosave hindrer eldre skriving og gjenoppståtte
utkast. Eksport er en additiv kategori i eksisterende v2. Ingen backend- eller
authkontrakt endres. Måltidsmalbygging og andre redigeringsflyter er senere scope.

Tillegg samme dag: Brukeren godkjente umiddelbar sperring av lesetilgang etter
sletteforespørsel. En lokal HTTP-test viste at gammelt JWT fortsatt kunne lese
produkter før purge. RLS krever nå både riktig eier og en aktiv profil, via
en parameterløs, security-definer-funksjon med fast search_path. Alle
brukereide lesepolicyer er oppdatert; service-role-purge påvirkes ikke.

## 2026-10-07 – Kontosletting uten fast ventetid

Brukeren godkjente å fjerne den faste 30-dagersfristen. Nye forespørsler er
umiddelbart kvalifisert for purge: domenedata slettes atomisk, deretter Auth.
Feil beholder slettemarkør og RLS-sperre og prøves igjen hvert femte minutt.
Soft-delete-feil opphever ikke lenger en allerede registrert sletteforespørsel.
Eksisterende forespørsler fremskyndes ikke av migrasjonen. API-responskoden
beholdes; tilleggsfeltet `deletionCompleted` beskriver faktisk første forsøk.
E-postmottaker er nithusank.2002@gmail.com. Resend-adapter er klargjort, men
ingen tjeneste, avtale, avsender eller secret er opprettet. Aktivering krever
dette og en verifisert leveransetest. Ingen brukerdata inngår i varsler.

## 2026-10-08 – Pilot med lokal bruk og Apple-konto

Brukeren godkjente å utsette e-postkontoer fordi eget SMTP ikke er aktivert.
`FeatureFlags.emailAuthenticationEnabled` er av; kontoskjermen viser Apple
uten e-post-/passordfelt eller registreringslenke. E-postimplementasjonen
beholdes for senere reaktivering etter leverandøravklaring og leveringstest.
Ingen Supabase-provider eller eksisterende konto endres. Dette er en
klientavgrensning, ikke en serverbasert sperre for e-postauth. Lokal bruk,
kontokobling og local-only-policy beholdes. Øvrige pilotporter gjelder fortsatt.

## 2026-10-08 – Privilegerte RPC-implementasjoner i internt skjema

Security Advisor varslet authenticated SECURITY DEFINER EXECUTE for
synk og kontostatus. Implementasjonene flyttes til `matlogg_internal`,
som ikke eksponeres via PostgREST. RLS-avhengigheter bevares med ALTER
FUNCTION SET SCHEMA. Offentlig synk-RPC beholder signaturen som SECURITY
INVOKER-wrapper; JWT-identitet, eierskap og transaksjonsgrenser er uendret.
Kontostatus har ikke lenger et offentlig RPC-endepunkt. Ingen arkitekturavvik.
Direkte synk-RPC omgår fortsatt Edge-kvoten; dette er fortsatt en blocker
før aktivering. Leaked-password protection krever planoppgradering og
endres ikke. Migrasjonen er bare verifisert i en isolert lokal database.

### 2026-10-09 – Historikktreff først i matsøk

Aktivt matsøk viser maksimalt tre relevante tidligere loggede produkter i
«Tidligere logget», sortert etter siste `loggedTime` med produkt-ID som stabil
tiebreaker. Vanlig søkeordmatching gjelder fortsatt. Et lokalt, profileieravgrenset
oppslag av produkt-ID og siste loggføring dekker hele tilgjengelige historikken
uten å laste loggobjekter eller gjøre databasekall per tastetrykk. Øvrige treff
beholder relevanssortering og dedupliseres på tvers av seksjonene. Tomt søk
beholder seks nylige varer. Hyppighetsvekting og synk-/backendendringer inngår ikke.

## 2026-10-12 – Felles databasekvote for synkhendelser

Edge beholder 30 batcher/minutt. Databasen begrenser alle apply-forsøk til
1500/minutt per JWT-eier (30 × 50), med samme teller for Edge og direkte RPC.
Replay og kjente avvisninger bruker kreditt; raterestriksjon skriver ikke domene
eller inbox. Telleren bruker eksisterende private ratevinduer og eksisterende
kontosletting/utløpsrydding. Atomisk upsert serialiserer konkurrerende forsøk.
Den opprinnelige transaksjonsfunksjonen blir intern og kan bare kalles av den
beskyttede wrapperen. Nødstopp og aktiv kontoeier kontrolleres før kvoten.
RATE_LIMITED i et delvis batch-svar beholdes lokalt for retry etter 60 sekunder,
med eksisterende maksimalt antall automatiske forsøk. Schema-versjon er fortsatt 1.
Utrulling skjer bak avslått serverflagg; oppdatert klient må være på plass før
opplasting åpnes. Hosted staging krever egen godkjenning av tilgangsendringen.

### 2026-10-12 — Tilberedte Open Food Facts-produkter

Tilberedningsstatus lagres separat fra gram/ml-grunnlag og bevares i logger
og måltidsmaler. Fallback bruker kun komplette tilberedte næringsverdier med
eksplisitt per-100-enhet. Første versjon tilbyr gram/ml ferdig tilberedt mat,
ingen automatisk tørrvekt-, pakke- eller porsjonsomregning. Dette gjør
produkter med bare tilberedt næring tilgjengelige uten å gjette vekten.

### 2026-10-18 – Lokale måltidskort med tre stiler

Lagrede måltider kan deles som bilde i Lys, Mørk eller Foto gjennom iOS sitt
delingsark. Kortet bygges fra et øyeblikksbilde av gjeldende mengder og lagret
næringsgrunnlag, med valgfritt lokalt måltidsbilde og kildeoversikt. Eksporten
er 1080 × 1920 piksler og holdes i minnet; ingen opplasting, URL, ny synkhendelse
eller endring av måltidsmalen. Stilpreferansen lagres lokalt. App-roten injiserer
rendering og preferanser; deling har egen ViewModel og legges ikke i AppState.


## 2026-10-19 – Operativ kontakt for personvern og sikkerhet

Brukeren bekreftet Nithusan Krishnasamymudali som operativ kontakt for både
personvernspørsmål og sikkerhetshendelser på eksisterende kontaktadresse
nithusank.2002@gmail.com. Rollene samler mottak, oppfølging og dokumentasjon
av rettighetskrav og hendelser. Dette er ikke en utnevnelse som formelt
personvernombud eller en generell autorisasjon til produksjonsendringer.
Rutine, stedfortreder og sakslogg følges opp i det interne datakartet.

## 2026-11-06 – Utvikling som tilpassbar lokal kortoversikt

Utvikling samler eksisterende mat-/næringsdata og vekt i to områder med
brukerstyrt synlighet og rekkefølge. Standard er mat først; vekt vises når
profilen har historikk eller selv velger kortet. Tilpass bruker et utkast med
Lagre/Avbryt. Lokale, profilbundne visningspreferanser lagres separat fra
domenedata og følger eksisterende overføring, eksport og sletting.

Dette gir en avgrenset første hub uten nye helseintegrasjoner, synkhendelser,
SQL-migrasjoner eller endrede kalorimål. Eksisterende repositories og
ViewModels beholder ansvar for fagdata; ny tilpasningsstate eies av en liten
feature-ViewModel med injisert repository ved app-roten. Apple Helse, aktivitet
og trening vurderes som en separat senere leveranse.

## 2026-11-06 – Valgfri lesing av dagens skritt fra Apple Helse

Brukerens nye scope inkluderer dagens skritt i Utvikling. Kortet velges i
Tilpass, og lesing aktiveres deretter med en egen brukerhandling. HealthKit
forespør bare `.stepCount` som lesetype, med tom mengde skrivetyper. Systemets
kumulative statistikk fra lokal midnatt til hentetid brukes, uten manuell
summering av råprøver, historikkimport eller nye målberegninger.

Skrittsummen lagres bare i feature-state og sendes ikke til server, eksport,
synkkø, analyse eller logger. Profilens lokale tilkoblingsvalg er en separat
preferanse som følger eksisterende eksport, overføring og sletting. Apples
lesetillatelse er app-/enhetsbundet; et lokalt valg må ikke presenteres som
bekreftet HealthKit-tilgang. Tomt resultat kan bety manglende data eller tilgang
og vises derfor aldri automatisk som null eller «avslått».

ViewModel og repository injiseres ved app-roten. Demomodus kobler ikke til ekte
Helse-data. Skjuling, frakobling, bakgrunn og profilbytte tømmer visningen og
avviser sene svar. Ingen bakgrunnslevering, HealthKit-skriving, opplasting eller
automatisk kalorijustering inngår. Fysisk verifisering av native tilgang og
signering er en releaseport.

Kilder for HealthKit-adferd:
[Apple – Authorizing access to health data](https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data),
[HKStatisticsQueryDescriptor](https://developer.apple.com/documentation/healthkit/hkstatisticsquerydescriptor).

## 2026-11-06 – Korriger Utvikling mot den valgte visuelle prototypen

Etter brukerens visuelle tilbakemelding prioriteres prototypens faktiske
hierarki og korttetthet: merkevarelinje, tittel, periode/datonavigasjon,
kompakt næringskort og Aktivitet/Vekt på én rad. Detaljer og handlinger flyttes
inn bak kortene. Kalenderdag/-uke/-måned leser eksisterende lokale dagsdata;
ingen nye datakilder, databaseendringer eller helsepermissioner innføres.

Periodens hovedtall/makroer er snitt av loggede dager. Dekning vises eksplisitt,
og uloggede/fremtidige dager konstrueres ikke som null. Endringen gjelder
presentasjon; matlogger og kalorimål endres ikke. Vektlinjen er nøytral, viser
bare reelle punkter i perioden, og kilde er MatLogg. Aktivitet er fortsatt
uttrykkelig dagens skritt; treningsøkter og ekstra helseimport er ikke bygget.

Visningspreferanse v2 leser v1 og normaliserer bare den tidligere
standardrekkefølgen til mat/aktivitet/vekt. Synlighet og tilkobling bevares;
eksisterende egendefinerte rekkefølger og nye v2-valg normaliseres ikke bort.
Dette er ingen endring i SQL- eller synkskjema. Feature-ViewModel eier
periode, avledede tall og vektsammendrag; profilbytte nullstiller navigasjonen.
## 2026-11-06 – Profilisolasjon, gjenopptakbar kontokobling og synkrekkefølge

Eldre globale personopplysninger uten sikker eierbinding tildeles ikke ved
lesing. De beholdes separat til brukeren uttrykkelig velger gjenoppretting
under Personlige detaljer. Eksisterende lagrede verdier prioriteres, og en
varig eiermarkør hindrer at avbrutt gjenoppretting flytter dem til en annen
profil. Ingen historisk eier gjettes fra sist innloggede konto.

Kontokobling lagrer lokal eier, kontoeier, onboardingvalg og fase lokalt.
Omstart gjenopptar bekreftelse eller en allerede bekreftet, idempotent flytting.
Avbryt venter på utlogging og bevarer avbruddsstatus ved feil. En annen konto
kan ikke overta den ventende flyttingen. Dette endrer ikke serverautentisering
eller åpner opplasting.

Synkkøen slipper bare gjennom første uavklarte hendelse per logisk ressurs.
Dead letter blokkerer etterfølgere inntil manuelt retry lykkes; den forkastes
ikke automatisk. Uavhengige ressurser fortsetter. Køvalg bruker lokal
innsettingsrekkefølge, ikke klientklokken. Dette bevarer opplastingskontrakt v1
og serverens event-ID-baserte deduplisering. Produksjonssynk forblir av.

### 2026-11-06 – Kategoriikoner for matvarer uten bilde

Bruk 15 lokale vektorikoner som visuell reserve, valgt via eksplisitt
kildespesifikk kategorikobling eller brukerens valg på egne produkter.
Råkategori bevares separat; ingen navnegjetting eller næringsutledning.
Egne produkter får et valgfritt, tømmbart valg med lokal utkastlagring og
additiv synkkontrakt (fravær bevarer, null tømmer). Produksjonssynk forblir av.

## 2026-11-07 – Skritt følger perioden i Utvikling

Aktivitet følger samme dag, uke eller måned som mat og vekt, også for tidligere
perioder. En avgrenset HealthKit-spørring henter dagssummer for valgt periode.
Kortet viser summen, og uke- og månedsdetaljene viser registrerte dager og
datadekning. En dag uten lesbare skrittdata har ingen søyle.

Tilgangen gjelder fortsatt lesing av skritt etter eksplisitt tilkobling.
Dagssummene holdes i minnet og forkastes ved periodeskifte, skjuling,
frakobling eller profilbytte. Dataflyten går fra visning via ViewModel og
repository til HealthKit.


## 2026-11-07 – Apple Helse som valgfri vektkilde i Utvikling

Vekt bruker separat lesetilgang til kroppsmåltypen `.bodyMass`. Kortet viser
nyeste måling før slutten av perioden, med kilde og punkter fra samme kilde.
MatLogg prioriteres ved likt tidspunkt. Detaljene holder målinger fra Helse
adskilt fra redigerbar MatLogg-historikk. Helse-målinger ligger bare i minnet
og inngår ikke i lagring, eksport, synk eller målberegning. Bare
tilkoblingsvalget lagres per profil. Skritt og vekt deler livssyklus for
tilkobling og avvisning av utdaterte svar.


## 2026-11-07 – Samle Apple Helse-tilkobling i Innstillinger

Profil → Innstillinger → Apple Helse samler separate valg for Skritt og Vekt.
Detaljene i Utvikling lenker til samme side før tilkobling. Tilpass styrer
kortvalg. Tilkoblingsvalgene bruker eksisterende profilnøkler. Det er mulig
å be om tilgang med skjulte kort. Selve lesingen krever et synlig kort i
Utvikling. Tillatelsesforespørsel og dataforespørsel har separate identiteter,
slik at skjuling stopper publisering av målinger og profilbytte forkaster
sene svar fra begge forespørsler.


## 2026-11-08 – Treningsøkter som valgfritt kort i Utvikling

Kortet bruker full bredde og legges sist i eksisterende kortoppsett uten å
endre synligheten. Brukeren aktiverer lesing separat i Apple Helse-
innstillingene. Perioden avgjøres av øktens starttid. Oversikten viser antall
og de to nyeste, med hele listen i detaljene. Bare økttype, starttid og
varighet brukes til visning, med en midlertidig rad-ID. Øktdata følger samme
livssyklus som skritt og vekt. Tilkoblingsvalget lagres lokalt per profil.

## 2026-11-09 – Fast rekkefølge i Utvikling

Tilpass styrer synlighet med én bryter per område. Fast rekkefølge gjør at
valgene fungerer likt på tvers av perioder, også når mat, skritt og trening
deler ett ukekort. Vekt står separat under ukekortet. Tidligere valg om
synlighet beholdes. V1 og v2 kan leses, og nye valg skrives som v2 med
standardrekkefølgen.

## 2026-11-11 – Spor Mat som offentlig navn

MatLogg videreføres som Spor Mat, som søsterapp til Spor Økonomi. Portefølje og nettside viser «tidligere MatLogg» gjennom den pågående jobbsøkingsperioden. Gamle nettadresser, bundle-ID-er, Keychain, lokal lagring, interne kodenavn og synkkontrakter beholdes. Dagens ikon og designsystem videreføres. Publisering og TestFlight-distribusjon avklares separat etter QA.


## 2026-11-14 – Apple Helse-eksport som utviklingsscope

Branchen `codex/apple-health-integration` bygger videre på dagens main.
Eksport av loggede kalorier/makroer og manuelt registrert vekt utvikles som to
uavhengige opt-in-valg under eksisterende Apple Helse-innstillinger. Dagens
minnebaserte lesing og onboarding beholdes; prototypens vedvarende vektimport
og alternative onboarding tas ikke videre. Eksport krever Debug-argumentet
`--enable-healthkit-export`; Release og domeneopplasting forblir avslått.
Nye/endrede registreringer etter aktivering kvalifiserer, uten automatisk
historikkeksport. Atomisk lokal outbox, stabile HealthKit-identiteter og
revisjoner håndterer endring, sletting, angre og retry. Ny SQLite-versjon er 9;
versjon 8 tilhører loggingutkast på main. Ingen serverkontrakt endres.
Fysisk enhet, native tilgang og release-go/no-go gjenstår før produksjon.

## 2026-11-14 – Kildesnapshot og dato i Helse-eksport (PR #7)

FoodLog lagrer valgfri nutritionSource som snapshot av næringsgrunnlaget ved
logging. Redigering, kopiering og angre bevarer snapshotet; ny logging med
oppdaterte produktverdier tar produktets kilde. Eldre logger dekodes med nil,
uten tilbakefylling fra dagens katalog. Feltet er lokal JSON-metadata og
inngår ikke i LogSyncPayload; canonical synkkontrakt v1 og backend er uendret.
Helse-eksport kombinerer valgt loggdag med loggedTime sitt klokkeslett. En
allerede samsvarende tidsverdi beholdes, inkludert ved gjentatt time under
sommertidsskifte. Datojusteringen endrer ikke lagrede historiske loggverdier.


## 2026-11-14 – Hjem samles med dagsloggen

Hjem viser alle varer og får sammenleggbare måltider samt dagsloggens flervalg,
lagring av måltider og dagsvalg. Separat navigasjon fra «Se dagslogg» og
måltidsoverskrifter fjernes for å unngå to nesten like arbeidsflater.
Eksisterende ViewModels og lokale skrivebaner gjenbrukes. Sammenfolding lagres
kun i skjermens levetid; ingen migrasjon, synkkontrakt eller opplastingspolicy endres.


## 2026-11-16 – Apple Helse-eksport i 2.0 (1)

Brukeren godkjente å inkludere eksisterende Helse-eksport i versjon 2.0,
build 1. Release viser delingsinnstillingene; hver profil velger fortsatt
kalorier/makroer og manuell vekt eksplisitt, uten automatisk historikkeksport.
Debug beholder launch-argumentet for å beskytte vanlig utviklingskjøring.
Local-first, atomisk outbox, stabile identiteter og avslått serveropplasting
er uendret. Fysisk QA er delvis brukerbekreftet (se testing.md); låst telefon,
VoiceOver, samlet Helse-sletting og den nye TestFlight-kandidaten gjenstår.
Et tidligere arkiv uten funksjonen må bygges på nytt. Build 1 kan bare
brukes dersom 2.0 (1) ikke allerede er lastet opp til Apple.


## 2026-11-16 – Eksplisitt eksport av valgt Helse-historikk

Brukeren godkjente periodevalg, forhåndsvisning og bekreftet eksport av
historiske matlogger og manuell vekt. Gjenbruker HealthIntegrationRepository,
LocalHealthExportStorage og eksisterende native eksportarbeider. Ny feature-
ViewModel eier valgene; lagringsactoren leser/kølegger i én SQLite-transaksjon.
Ingen domenedata eller serversynkhendelser endres. Profil, aktive delingsvalg,
innhold og forbindelsesidentitet kontrolleres igjen ved bekreftelse.
Et valgfritt SHA-256-fingeravtrykk i lokal eksport-JSON lar uendrede verdier
hoppes over etter at payload er fjernet. Ingen SQL-migrasjon eller endring av
canonical synkkontrakt v1. Eldre poster uten hash kan overføres én gang til
med samme stabile HealthKit-identitet og høyere revisjon, uten ny identitet.
Kansellerte ubekreftede revisjoner mister fingeravtrykket slik at historikken
kan prøve dem igjen. UI-QA bruker disponibel database og simulert native
klient, isolert fra vanlig app og ekte Helse-data. Nytt distribusjonsbygg og
native historikk-QA kreves før funksjonen sendes til testerne.

## 2026-11-25 – Eksplisitte feil ved historikklesing

**Beslutning:** Aktive historikk-, eksport-, gjenbruks-, kopierings- og
angreflyter bruker throwing lesemetoder. SQL-/dekodingsfeil skal ikke bli
et tomt eller delvis ernæringsresultat. Samme brukers/dags innhold beholdes
ved oppdateringsfeil; endret kontekst tømmer innholdet. Eldre ikke-kastende
API-er beholdes som kompatibilitetsgjeld, ikke som mønster for ny kode.

**Begrunnelse:** En tom logg er et gyldig domeneresultat og må kunne skilles
fra feil. Lagrings- og ViewModel-grensene gjør feilsituasjonene testbare.

**Konsekvens:** Kodekandidat `b9b8eb7` bevarer local-first, transaksjoner,
eierskap og avslått synk. Ingen skjema-/synkkontraktsendring. Legacy-backend
beholdes etter tidligere cutoverbeslutning; avhengigheter og foreslåtte
kriterier for separat avvikling er samlet i utbedringsplanen. Ingen ny
produksjons- eller synkaktiveringsgodkjenning.

## 2026-11-25 – Runde 2: én lesekontrakt og avgrenset LocalStore

**Beslutning:** Fjern de ikke-kastende historikk-/måltidsgrensesnittene og la
berørte domene-repositories formidle lese-/dekodingsfeil. Nødvendige
rader/kilder skal ikke gi delsummer eller en tilsynelatende komplett eksport.
Uleselige personopplysninger skal bevares også når et redigeringsskjema lagres.
Kun gjenoppbyggbar katalogcache bruker eksplisitt best-effort-fallback.

**Struktur:** LocalStore eier fortsatt privat tilkobling, kø og transaksjoner;
23 lesemetoder fordeles på History/Products/Profiles, med felles kontrollert
SQLiteReadStatement. Flyttingen holdes separat fra feilrettingen.

**Legacy:** Viderefør referansevedlikehold etter eksisterende cutoverkrav,
med konkret avviklingspakke i backend/README. Ingen CI-port svekkes og ingen
auth-/produksjonsavvikling er godkjent. Ukjent drift må avklares før sletting.

**Status:** Runde 2 ble startet etter brukerens nye instruks. Kodekandidat
`c86bb83` er lokalt implementert og avventer iOS-/visuell QA. Se kandidatoversikten
for faktisk testomfang; historiske runde 1-resultater lukker ikke nye porter.

## Avgrensning etter tilbakeføring – 27. november 2026

Bunnmenyen og profilnavigasjonen er tilbakeført til Hjem, Søk, Loggfør,
Utvikling og Profil. Søk er fortsatt en egen fane. Loggfør beholder den
samlede skjermen med søk, skanning, manuell registrering og gjenbruk
(Nylig brukt, Favoritter og Lagrede måltider). Etter vellykket logging lukkes
arket; kvittering og Angre vises på underliggende skjerm. Arket bruker de
opprinnelige høydene på 66 prosent og full høyde. Dette erstatter tidligere
beslutninger om tre plasser i bunnmenyen, profil i fullskjerm og gjentatt
logging uten lukking. Lokal lagring, datakilder og synkpolicy er uendret.

## 2026-11-27 – Bevar valgt dag ved retur til Hjem

Sammenslåing av main inn i unified-logging beholder den samlede skjermen og
opprinnelig fanenavigasjon. Hjems innlastingsoppgave skal ikke nullstille valgt
dag ved retur fra en annen fane; nullstilling er knyttet til faktisk profilbytte.
Fysisk UI-regresjon for Profil → lagrede måltider → Hjem feilet på valgt dato
før rettingen og bestod etterpå. Lagring, transaksjoner og synkpolicy er uendret.

## 2026-11-27 – Stopp feilkonfigurerte Release-bygg før kontooppretting

Build 4s ferdige app manglet Supabase-URL og offentlig klientnøkkel. Lokal
Release-konfigurasjon manglet i arbeidsområdet som ble brukt til arkivering.
Oppdatering viste onboarding og utilgjengelig Apple-innlogging; brukeren
bekreftet at dataene ble synlige igjen ved retur til build 3. Sletting er ikke
påvist, og nøyaktig profilbane i build 4 er ikke bevist.

Release-bygg har nå obligatorisk konfigurasjonskontroll før kompilering.
Kontrollen avviser manglende/uutvidede innstillinger, ugyldig HTTPS/callback,
servernøkler og reserverte QA-domener. Den samme validatoren kan kontrollere
ferdig app/arkiv-Info.plist før opplasting. Dette verifiserer konfigurasjonens
form, ikke faktisk tilgjengelighet eller kontoautorisasjon hos leverandøren.

Manglende konfigurasjon presenteres som en stoppfeil før normal appflyt.
AuthViewModel skal ikke opprette ny lokal profil, vise onboarding eller
utføre ventende sletting/kobling når kontooppsettet er utilgjengelig.
Eksisterende data og profilmarkører beholdes. Dette er ikke en ny rettighet
til å åpne en annens kontodata; korrekt session kreves som før. Gyldig
konfigurasjon krever ikke nett for eksisterende lokale funksjoner.

CI bruker eksplisitt syntetisk Debug-kontokonfigurasjon mot .invalid og
verifiserer både byggevalidator og blokkert/korrigert oppstart med bevarte
syntetiske data. Produksjonssynk forblir deaktivert. Ingen produksjonsmigrasjon,
arkivering eller opplasting inngår i rettelsen.

## 2026-11-30 – Én introskjerm med direkte valg

Førstegangsbruk viser «Logg første matvare» og «Gå til Hjem» på én intro.
Begge innganger krever ett trykk. Informasjonen om valgfri konto og lokal
lagring uten skybackup står på introen. Konto er en sekundær handling,
og mål settes valgfritt under Profil → Daglige mål. Begge valg fullfører
introen per profil. «Logg første matvare» åpner den vanlige Søk-fanen.

## 2026-12-18 – Samlet risikobasert PR-kontroll

Merge CI samler de eksisterende CI-suitene bak én statuskontroll som
rapporteres også for dokumentasjonsendringer. Behold alle eksisterende
Supabase/iOS-, legacy- og hemmelighetskontroller, med konservativt valg av
relevante suiter og en ikke-publiserende landingssidebuild. Gjenbruk
kommandoene i `package.json` fremfor dupliserte CLI-flagg. Ukjent scope,
feilet klassifisering og manglende påkrevde testresultater skal ikke
gi en grønn port. Se `docs/testing.md`. Grenregler aktiveres separat først
etter verifisert GitHub-kjøring; deploygodkjenning og lokal-only-policy er
uendret.

## 2026-12-29 – Begrenset offline-støtte for kontoeide matlogger

En åpen matlogg kan fortsatt brukes når nettfeil hindrer øktfornyelse.
Kaldstart uten nett krever en gyldig lagret kontoøkt eller en aktiv lokal
profil. Ved utløpt kontoøkt ber appen om nett og prøver å fornye økten for
samme eier når forbindelsen er tilbake. Matloggen skal overleve både
øktfeil og oppgradering. Se [offline-adferd](offline-behavior.md).
