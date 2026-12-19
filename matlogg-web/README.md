# Spor Mat landingsside

Spor Mat het tidligere MatLogg. Nettsiden forklarer navnebyttet og viser hvordan appen fungerer.

Vite bygger forsiden fra `index.html`, `src/landing.css` og `src/landing.js`. Appbildene og de lettere forhåndsvisningene ligger i `public/landing/`. Videoen vises fra `public/spor-mat-landing-30.mp4`. Personvernsiden bruker fortsatt React og Tailwind.

Krever Node.js 22.12 eller nyere.

```sh
cd matlogg-web
npm ci
npm run dev
npm run build
npm run preview
```

Landingssiden publiseres på [spormat.no](https://spormat.no/) via GitHub
Pages. Workflowen `.github/workflows/landing-pages.yml` bygger og publiserer siden
ved endringer i `matlogg-web/` på `main` eller ved manuell kjøring.

«Prøv betaen på iPhone» åpner [TestFlight](https://testflight.apple.com/join/zyjV4nHm).
Forsiden viser egne appbilder med demodata, et ekte skannerbilde og et skjermopptak.
Bildekilder og lisenslenker finnes på [personvernsiden](https://spormat.no/personvern.html)
og i `public/bildekilder.txt`. Kontaktlenken åpner e-post til `spormat.app@gmail.com`.
Tidligere lenker under `https://nithusan.no/MatLogg/` videresender til det nye
domenet. Siden har fortsatt `noindex, nofollow`.

Forsiden bruker statiske filer og sender ingen analysedata. Publisering krever separat avklaring.
