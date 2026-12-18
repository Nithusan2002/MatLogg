---
name: ios-swiftui
description: Bruk ved endringer eller review av SwiftUI, navigasjon, UI-state, tilgjengelighet og iOS-tester.
---

# iOS og SwiftUI

Les `project-manifest.yaml` fra repo-roten hvis det ikke allerede er lest i oppgaven. Bruk manifestet for felles prosjektkontekst og henvisninger; les bare relevante autoritative kilder.

Les berørte filer under `platforms.ios.root`, relevante UX-spesifikasjoner og eksisterende tester før endring.

- Plasser feature-UI under `platforms.ios.paths.views`; delte visuelle primitives hører hjemme i `Components/` under `platforms.ios.paths.design_system`.
- Bruk semantiske tokens fra `Colors.swift` og `Typography.swift` under designsystemet. Kontroller Dynamic Type, kontrast, VoiceOver-labels, touchflater og reduced-motion der det er relevant.
- Følg `sources_of_truth.architecture`: Views viser state og videresender brukerhandlinger til feature-ViewModels. ViewModels bruker repositories ved datatilgang; services håndterer avgrenset infrastruktur. `AppState` koordinerer appomfattende state.
- Bruk Swift Concurrency for IO og respekter main-actor-grenser. Ikke blokker UI-tråden.
- Bevar local-first-adferd og tydelige loading-, tom-, offline- og feiltilstander.

Verifiser med relevante Swift Testing-tester og `xcodebuild` for riktig scheme/destinasjon når omfanget tilsier det. UI-tester prioriteres for kritiske ende-til-ende-flyter.

Velg installert QA-simulator med `xcrun simctl list devices available`. Bruk de målrettede `xcodebuild`-eksemplene og miljøkravene i `sources_of_truth.testing_and_release`, med `platforms.ios.project` og `scheme`, valgt QA-destinasjon og `-only-testing:` for berørt suite. Behold `-parallel-testing-enabled NO` og `CODE_SIGNING_ALLOWED=NO` ved denne typen simulatorverifisering. Ved synlige UI-endringer, inspiser berørt skjerm i simulator når mulig, inkludert relevante tekststørrelser og bunnmeny-klaring. Rapporter hvis visuell kontroll ikke kunne utføres.

## Lesefeil og kontekst

Følg feilkontrakten i `sources_of_truth.architecture`. ViewModel eier
loading/feil/retry; vellykket tomtilstand må skilles fra lesefeil. Behold
sist lastede data bare for samme profil/kontekst og vis feilstatus. Tøm gammel
kontekst ved profil-/datobytte. Request-ID/kansellering skal beskytte både
suksess- og feilsvar. Test første feil, refresh-feil, retry og utdaterte svar
der dette berøres. Ved autorisert fysisk testing brukes separat QA-app med
isolert lager/nøkkelring; UI-tester erstatter ikke manuell VoiceOver.
