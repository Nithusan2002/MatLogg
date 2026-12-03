# Spor Mat landingsside

Tidligere MatLogg. Navneovergangen er implementert lokalt 11. november 2026. `/MatLogg/`, personvernlenker og ikon beholdes. Nytt navn innebærer ingen endret databruk. Publisering avklares separat.

Statisk presentasjonsside for dagens Spor Mat-app, med utgangspunkt i Lovable-prototypen. React, Vite og Tailwind; ingen Lovable-konto, runtime, database, analyse eller betapåmelding kreves. De statiske appvisningene er faktiske simulatorbilder fra den lokale utviklingsversjonen, tatt 2026-11-21 med verifisert demomodus (fiktive data). Bildene ligger i `public/screenshots/`. Stegvelgeren og Forrige/Neste-knappene bytter mellom ekte bilder av én loggingflyt; siden simulerer ikke søk eller logging.

Krever Node.js 22.12 eller nyere.

```sh
cd matlogg-web
npm ci
npm run dev
npm run build
```

Prototypen er publisert på https://spormat.no/ via GitHub Pages. Workflowen `.github/workflows/landing-pages.yml` bygger og publiserer kun denne siden ved endringer i `matlogg-web/` på `main`, eller via manuell kjøring. Personvern og kontaktadresse er tilgjengelig; bildekilder og lisenslenker finnes på personvernsiden og i `public/bildekilder.txt`. Primærhandlingen åpner en manuell bildedemo; siden tar ikke imot betapåmelding. Før lansering må faktisk drift og personverntekst godkjennes, beta- eller App Store-lenke velges og `noindex` vurderes. Personvernsiden ligger på https://spormat.no/personvern.html. Tidligere lenker under `https://nithusan.no/MatLogg/` videresender til det nye domenet. Lokal redigering publiserer ikke; push til `main` utløser publiseringsworkflowen.

Designkilde: Lovable-prosjekt `84794cb2-b1b1-4308-a80f-f740a521b073`, commit `900d926778abd72bc2a5fddf2dddffc906487660`. Kopiert via fil-API, tilpasset til statisk bygging uten plattformkode.


Innholdet er kontrollert mot appkoden 2026-11-02: lokal bruk uten konto, dokumenterte porsjoner, gjenlogging, flervalg i dagboken, vann, valgfrie mål og måltidskort. Personvernsiden omtaler valgfri fødselsdato, eksterne produktbilder og brukerinitiert deling/lagring av måltidskort. Nettsiden endrer ingen dataflyt i appen.

Oppdatert lokalt 21. november 2026: kortere hero og innhold, navnebytte i footer, rett telefon og manuell trestegsdemo som starter med søk. Nye appbilder er tatt med `LandingCaptureUITests` på en isolert iPhone 16-simulator med fiktive demodata. Opptakstesten følger nå samlet dagslogg på Hjem. Rå testresultater og nettleserskjermbilder fra QA holdes utenfor repoet. Ingen endret datainnsamling eller appfunksjonalitet. Publisering krever separat avklaring.
