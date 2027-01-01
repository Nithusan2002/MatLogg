Personvernerklaering – Spor Mat
Sist oppdatert: 16. november 2026

Spor Mat het tidligere MatLogg. Navnebyttet endrer ikke hvordan personopplysninger behandles.

Spor Mat er en norsk iOS-app for enkel mat- og naeringslogging. Vi tar personvern pa alvor og samler inn minst mulig data for at appen skal fungere.

1. Hvem er ansvarlig?

Behandlingsansvarlig: Nithusan Krishnasamymudali (Spor Mat)
Kontakt: nithusank.2002@gmail.com

2. Hvilke data behandler vi?

Konto og innlogging
  - Matlogger, vann, mål, vekt, favoritter, egne produkter, lagrede måltider og bilder lagres foreløpig bare på enheten, også når du har konto. Ingen skybackup eller gjenoppretting fra konto tilbys.
  - Du kan bruke Spor Mat lokalt uten konto. Da lagres mat-, mål- og vektdata på enheten under en tilfeldig lokal profil-ID.
  - Dagens kontoskjerm tilbyr Apple-innlogging. E-post-/passordinnlogging er utsatt. For eksisterende e-postkontoer håndterer Supabase Auth e-post, bruker-ID, e-postbekreftelse og en sikkert avledet passordhash. Vi lagrer aldri passordet i klartekst og krever ikke navn. Du kan valgfritt lagre et visningsnavn under Personlige detaljer. Det lagres lokalt per profil og synkroniseres ikke.
  - Ved Apple-innlogging handterer Supabase Apple sin stabile kontoidentifikator, e-postadressen Apple deler og en Spor Mat-bruker-ID. Vi mottar ikke Apple-passordet ditt.
  - Apple-dialogen ber også om navn. Hvis du deler navn, beholdes det lokalt sammen med kontoprofilen som et forslag til valgfritt visningsnavn. Navnet sendes ikke til Supabase av Spor Mat. Du velger selv om forslaget skal brukes under Personlige detaljer, og kan endre eller fjerne visningsnavnet. Forslaget fjernes sammen med kontoprofilen ved utlogging; Apple deler normalt navn bare ved første godkjenning.
  - Hvis Apple og en bekreftet e-postkonto har samme verifiserte e-postadresse, kan Supabase automatisk koble identitetene til samme konto.

Det du logger i appen
  - Fødselsdato og øvrige felt i Personlige detaljer er valgfrie og lagres lokalt per profil. Hvis du oppgir fødselsdato, kan den inngå i grunnlaget for veiledende målforslag. Automatiske målforslag krever et komplett, støttet beregningsgrunnlag for voksne.
  - Vannregistreringer: ett glass per registrering, med dato, tidspunkt og profileier. Ingen antatt mengde i ml.
  - Logginnslag (dato, maltid, produkt/ravare, mengde).
  - Lagrede maltider du oppretter for gjenbruk, inkludert navn, matvarer,
    mengder og lagret naeringsgrunnlag/kilde.
  - Mal (kalorier og makroer) og innstillinger (f.eks. haptics/lyd og kildevisning).
  - Valgfri fremgang/vektlogg dersom du velger a bruke den.
  - Skann-historikk (strekkoder du har skannet) for raskere gjenbruk.

Valgfri visning av skritt, vekt og treningsøkter fra Apple Helse
  - I Profil → Innstillinger → Apple Helse kan du slå på Skritt, Vekt og Treningsøkter hver for seg. Appen ber om lesetilgang til datatypen du valgte og henter målinger når kortet vises i Utvikling. Helse er knyttet til denne iPhonen. Hver Spor Mat-profil velger hvilke datatyper som skal kobles til.
  - Appen viser skritt for valgt dag, uke eller måned og vektmålinger med dato og kilde. For vekt kan appen vise siste måling før perioden når den mangler nyere data. Manuelle vektregistreringer i Spor Mat vises separat. Treningsøkter vises med type, starttid og varighet for valgt periode.
  - Skritt, vekt og treningsøkter fra Helse holdes midlertidig i appens minne og brukes bare til visning i Utvikling. Spor Mat lagrer eller laster ikke opp Helse-data og bruker dem ikke i målberegning, eksport, analyse eller logger. Kildedataene forblir i Helse.
  - Tilkoblingsvalgene lagres lokalt per profil og inngår i eksport og sletting av profilens innstillinger. Ved skjuling, bakgrunn eller profilbytte tømmes de viste dataene. Du kan stoppe lesing for profilen ved å slå av bryteren i Apple Helse-innstillingene i Spor Mat. Systemets lesetillatelse styres i Helse.
  - Et tomt resultat kan skyldes manglende registreringer eller lesetilgang. Helse-data inngår ikke i Spor Mats JSON-eksport eller i sletting av Spor Mat-data.

Produktdata
  - Nar du skanner eller aktivt slar opp et inntastet strekkodenummer som ikke finnes lokalt, sendes strekkoden til Open Food Facts for a hente produktinformasjon. For GS1 Data Matrix sendes bare produktnummeret (GTIN); dato, lotnummer og andre sporbarhetsfelt lagres eller sendes ikke.
  - Ravaredelen fra Matvaretabellen folger med appen og sokes lokalt pa enheten. Nar du aktivt sender inn et navnesok etter merkevarer, kan søketeksten sendes til Open Food Facts eller via Supabase til Kassalapp, avhengig av betakonfigurasjonen. Søk sendes ikke for hvert tastetrykk.
  - I TestFlight-bygg med Kassalapp-bilder aktivert kan Søk, produktkort, «Nylig logget» og dagboken hente produktbilder automatisk når en katalogvare vises. I Søk gjelder det også favoritter og lokale treff som vises mens du skriver. Oppslaget sender varens offentlige strekkode via Spor Mats Supabase-tjeneste til Kassalapp. Ved behov går et oppslag om bildelenke til Open Food Facts. Tjenestene mottar vanlig teknisk tilkoblingsinformasjon. Appen sender bare strekkoden som produktidentifikator i bildeoppslaget.
  - Eldre, mellomlagrede strekkodetreff kan oppdateres fra Open Food Facts i bakgrunnen når de brukes. Du kan også be om oppdaterte produktdata selv. Oppdateringen sender produktnummer og teknisk tilkoblingsinformasjon.
  - Produktbilder fra eksterne kataloger kan hentes fra nettadressen i produktdataene når bildet vises og ikke finnes i lokal cache. Bildeserveren mottar IP-adressen og forespørselen om bildet. Spor Mat legger ikke kontoens innloggingstoken ved bildekallet.
  - Eksterne katalogtreff kan lagres lokalt pa enheten for raskere oppslag. Brukeropprettede produkter lagres lokalt og lastes ikke opp i denne versjonen.

Deling
  - «Lagre bilde» lagrer måltidskortet direkte i Bilder. Spor Mat ber bare om tilgang til å legge til bilder når du velger dette, og leser ikke bildebiblioteket. Kopien ligger utenfor Spor Mat og fjernes ikke når appdata slettes. Hvis du bruker iCloud Bilder, kan kopien synkroniseres av Apple etter dine innstillinger.
  - Når du velger å dele et lagret måltid, lager appen et bilde lokalt med måltidsnavn, valgfritt måltidsbilde og de næringsverdiene du velger å inkludere. Kalorier, protein, karbohydrater og fett kan slås av hver for seg, og valgene huskes lokalt på enheten. Du forhåndsviser innholdet og velger selv mottaker i iOS sitt delingsark. Kortet inneholder ikke profilinformasjon, mål, vekt eller original fotometadata. Spor Mat laster ikke kortet opp til en server; videre behandling følger tjenesten du velger å dele til.

3. Hvorfor behandler vi dataene?

Vi bruker data for a:
  - La deg logge mat og se historikk over tid.
  - La deg lagre og gjenbruke egne maltider uten a velge hver matvare pa nytt.
  - Vise garsdagens maltid som et valgfritt forslag til raskere logging. Dette beregnes lokalt pa enheten, uten a sende spisehistorikk til en ekstern AI-tjeneste. Et forslag lagres som et nytt maltid bare nar du velger a loggfore det.
  - Knytte lokale data til kontoen etter at du bekrefter det. Kontokobling gir ikke opplasting eller skybackup. Gjenoppretting og synk mellom enheter er ikke tilgjengelig.
  - Gi raskere oppslag ved skanning (cache/historikk).
  - Forbedre datakvalitet (f.eks. markere kilde og handtere “ikke funnet”/brukeropprettede produkter).
  - Gjore appen stabil og sikker.

4. Rettslig grunnlag (GDPR)

Vi behandler data fordi:
  - Konto og autentisering behandles for å levere tjenesten (GDPR artikkel 6 nr. 1 bokstav b).
  - Vekt, ernæringsmål og tilknyttet spisehistorikk håndteres som helseopplysninger. Data som bare ligger på enheten, er ikke tilgjengelige for oss gjennom appen.
  - Skysynk er deaktivert i dagens versjon. Før opplasting av helseopplysninger åpnes, skal både grunnlag etter artikkel 6 og unntak etter artikkel 9 være avklart og dokumentert. Tjenestebehov alene er ikke tilstrekkelig etter artikkel 9. Dersom uttrykkelig samtykke brukes, skal det innhentes før opplasting, og brukeren skal kunne trekke det tilbake og fortsette lokal logging.
  - Det samles ikke inn bruksanalyse eller krasjrapporter gjennom et slikt SDK i dagens versjon.

5. Lagring og “offline-first”

Spor Mat er “offline-first”. Mat-, mål- og vektdata lagres lokalt på enheten. Skysynk er deaktivert i dagens versjon; disse dataene lastes derfor ikke opp av synkfunksjonen. Konto og autentisering bruker Supabase når du velger å logge inn. Du kan bruke lokal logging uten konto eller nettilgang.

6. Deling med tredjepart

Vi kan dele begrensede data med:
  - Supabase som databehandler for konto og autentisering. Database, Edge Functions, backup og opplastingssynk er del av serverplattformen, men opplastingssynk er deaktivert i dagens appversjon. Supabase brukes med en valgt EØS-region for konto og autentisering. Support og teknisk drift kan innebære behandling utenfor EØS. Supabase beskriver overføringsmekanismer og sikkerhetstiltak i sin [databehandleravtale](https://supabase.com/legal/customer-resources/data-processing-addendum) og [informasjon om dataresidens](https://supabase.com/legal/privacy-resources/data-residency-and-transfers-faq).
  - Open Food Facts for oppslag av produktdata nar du aktivt soker etter merkevarer, skanner eller slar opp et inntastet strekkodenummer, inkludert nar du ber om oppdaterte produktdata. Foresporselen inneholder soketekst eller strekkode og vanlig teknisk tilkoblingsinformasjon som IP-adresse og appens identifikasjon. Sok i den medfolgende Matvaretabellen-katalogen skjer lokalt og deles ikke med Matvaretabellen.
  - I betabygg med Kassalapp-navnesøk aktivert sendes aktivt innsendt søketekst via Supabase til Kassalapp for å finne strekkoder. Kassalapp mottar søketeksten og teknisk tilkoblingsinformasjon fra Supabase. Appen sender ingen konto-ID, matlogg eller næringsverdier i oppslaget. Open Food Facts kan motta strekkoden for å hente næringsdata, eller søketeksten hvis det første oppslaget ikke gir brukbare treff.
  - Eventuelle leverandorer for drift (hosting/database) som behandler data pa vare vegne.

Vi selger ikke persondata.

7. Valgfrie data: analytics og krasjrapporter

Det er ikke koblet inn et SDK for bruksanalyse eller krasjrapportering i dagens appversjon. Bryterne under Profil → Personvern & valg lagrer bare valget lokalt; de starter ingen slik innsamling.

Før en eventuell tjeneste tas i bruk, skal leverandør, datatyper, formål, lagring og nødvendige valg eller samtykker beskrives. Opplysninger skal ikke omtales som anonyme uten dokumentert anonymisering. Matlogger, vekt, mål, synkpayloads og kontoidentifikatorer skal ikke sendes til analyse- eller krasjrapportering.

8. Kamera og andre tillatelser
  - Kamera brukes når du selv starter skanning eller velger «Ta bilde» ved manuell produktregistrering. iOS spør om kameratilgang før første bruk.
  - Måltidsbilder er valgfrie og velges gjennom iOS sin bildevelger uten tilgang til hele biblioteket. Bildet komprimeres uten original fotometadata og lagres bare lokalt med det lagrede måltidet. Det lastes ikke opp eller synkroniseres. Bildet er med i lokal dataeksport og fjernes ved sletting av måltidet eller lokale profildata.
  - Produktbilder er valgfrie. Du kan ta et bilde eller velge ett bilde gjennom iOS sin bildevelger uten å gi tilgang til hele bildebiblioteket. Bildet komprimeres uten original fotometadata og lagres med produktet i den lokale databasen. Det lastes ikke opp eller synkroniseres. Egne produkter og tilhørende produktbilder inngår i lokal dataeksport. Ved sletting av lokale profildata fjernes også de lagrede produktbildene.

9. Hvor lenge lagrer vi data?

Lokale profildata beholdes på enheten til du sletter dem; dette gjelder også uten konto. Lokal sletting kan måtte gjenopptas ved tekniske feil eller avbrudd, som beskrevet i punkt 10. Serverkontoen markeres for sletting, innlogging sperres og kontodata forsøkes slettet permanent i samme forespørsel, uten fast ventetid. Ved tekniske feil prøver en slettejobb igjen hvert femte minutt. Egne produkter som er knyttet til kontoen på serveren, slettes også ved permanent kontosletting. Du kan nar som helst:
  - Eksportere lokale data som JSON.
  - Slette konto og tilknyttede data (se punkt 10).

Sletting av konto bekrefter ikke samtidig sletting av alle tekniske logger hos leverandørene. Fullstendige lagrings- og slettefrister for slike logger er ikke ferdig avklart. Offentlige produktbilder kan ligge i en egen lokal cache, separat fra de private profilbildene i databasen.

10. Dine rettigheter

Du har rett til:
  - Innsyn i data vi har om deg.
  - Retting av feil.
  - Sletting av data (“retten til a bli glemt”).
  - Dataportabilitet (eksport av data).
  - A trekke tilbake samtykke til valgfrie data nar som helst.

Du kan gjore dette i appen (Profil → Innstillinger) eller ved a kontakte oss pa e-post.
  - Uten konto kan du velge «Slett alle lokale data». Dette fjerner data for den aktive lokale profilen, inkludert bilder og personlige detaljer.
  - Med konto kan du velge «Slett konto» for å be om serversletting og fjerne lokale profildata. «Fjern lokale data» fjerner bare data på denne iPhonen.
  - Kontosletting krever nett for bekreftelse fra serveren. Hvis serverslettingen er bekreftet, men lokal opprydding avbrytes, forsøker appen lokal opprydding igjen ved neste oppstart. Du kan også fullføre den fra velkomstskjermen uten ny innlogging.
  - Hvis serversvaret uteblir, kan kontostatus være usikker. Lokal sletting alene bekrefter ikke serversletting; kontakt oss for kontroll.
  - Kopier av eksporter du selv har lagret eller delt utenfor appen, må slettes der de er lagret.

11. Kontakt og klage

Kontakt oss pa nithusank.2002@gmail.com.
Du kan ogsa klage til Datatilsynet hvis du mener behandlingen bryter regelverket.

Lokal lagring og eksport
  - Data kan gå tapt hvis du sletter appen eller mister telefonen. Enhetens eventuelle sikkerhetskopier styres av Apple-/iOS-innstillingene dine; Spor Mat har ikke demonstrert gjenoppretting fra dem.
  - Du kan eksportere data som JSON under Profil. Eksportfilen kan inneholde sensitive opplysninger og bilder. Du velger delingsmottaker. Appen støtter ikke import av filen.

Uferdige registreringer
  - Når du registrerer en matvare manuelt, lagres et utkast på denne iPhonen med
    feltene du fyller ut, valgt bilde og dato/måltid, slik at du kan fortsette
    etter et avbrudd. Utkast lastes bare for den aktuelle lokale profilen og
    sendes ikke til en server. Det inngår i eksport av dine lokale data.
  - Utkastet beholdes til du forkaster det, fullfører loggingen eller sletter
    profilens lokale data. Et produkt du allerede har lagret, beholdes når du
    forkaster utkastet. Utkast gir ingen skybackup, og de siste endringene kan
    gå tapt dersom appen avsluttes før lokal lagring er fullført.


Valgfri eksport til Apple Helse
  - Fra versjon 2.0 kan du velge å dele kalorier/makroer fra matloggen og manuelt registrert vekt hver for seg. Du kan i tillegg velge å dele tilgjengelig mettet, enumettet og flerumettet fett, sukkerarter, kostfiber og natrium, også ved manuell historikkdeling. Appen ber om valgt skrivetilgang når du lagrer valgene. Har du delt detaljert næringsinnhold fra før, må du lagre valget på nytt for å be om tilgang til enumettet og flerumettet fett. Eksisterende lesing fra Helse er uendret.
  - Nye eller endrede registreringer etter aktivering overføres med lagret verdi, enhet og tidspunkt. Tidligere historikk deles ikke automatisk. Med «Del tidligere registreringer» kan du velge periode og datagrupper, se antall registreringer og bekrefte en egen overføring av verdiene som er lagret i matloggen. En lokal kø beholder ventende verdier for nye forsøk; etter fullføring beholdes bare identitet, revisjon, overføringsstatus og et fingeravtrykk av eksportgrunnlaget for å unngå unødvendig gjentatt overføring. Dette sendes ikke til Spor Mats server.
  - Stopp av deling beholder allerede delte data i Helse. Du kan separat slette denne profilens delte data fra Helse før du sletter Spor Mat-profilen. Sletting av Spor Mat-data fjerner ikke automatisk kopier i Helse. Tilgang og videre bruk av andre apper styres i Helse og av Apples innstillinger.
