import { useEffect, useRef, useState, type ReactNode } from "react";
import { AppScreenshot } from "./components/AppScreenshot";
import { DemoSection } from "./components/DemoApp";

const animationCaptions = [
  "Lettkokte havregryn.",
  "Finn varen i søket.",
  "Velg 60 g.",
  "60 g lagt til frokost.",
];

const TESTFLIGHT_URL = "https://testflight.apple.com/join/zyjV4nHm";

const mobileVideoQuery = "(max-width: 767px)";

function HeroVideo() {
  const video = useRef<HTMLVideoElement>(null);
  const [playing, setPlaying] = useState(false);
  const [finished, setFinished] = useState(false);
  const [scene, setScene] = useState(0);
  const [mobile, setMobile] = useState(() => window.matchMedia(mobileVideoQuery).matches);

  useEffect(() => {
    const preference = window.matchMedia("(prefers-reduced-motion: reduce)");
    const compact = window.matchMedia(mobileVideoQuery);
    function updatePlayback() {
      setMobile(compact.matches);
      if (compact.matches || preference.matches) video.current?.pause();
      else void video.current?.play().catch(() => {});
    }
    updatePlayback();
    preference.addEventListener("change", updatePlayback);
    compact.addEventListener("change", updatePlayback);
    return () => {
      preference.removeEventListener("change", updatePlayback);
      compact.removeEventListener("change", updatePlayback);
    };
  }, []);

  function togglePlayback() {
    const clip = video.current;
    if (!clip) return;
    if (clip.paused) {
      if (clip.ended) clip.currentTime = 0;
      setFinished(false);
      void clip.play().catch(() => {});
    } else {
      clip.pause();
    }
  }

  return (
    <figure className="mx-auto w-full breakfast-preview">
      <button className="hero-video-mobile-control" type="button" onClick={togglePlayback}>
        {playing ? "Pause video" : finished ? "Spill av igjen" : "Spill av"}
      </button>
      <div className="phone-frame hero-video-frame">
        <video
          ref={video}
          poster="./havregryntreff.jpg"
          aria-label="Spor Mat viser søk etter lettkokte havregryn og logger 60 gram til frokost"
          muted
          playsInline
          preload={mobile ? "none" : "auto"}
          onPlay={() => setPlaying(true)}
          onPause={() => setPlaying(false)}
          onEnded={() => setFinished(true)}
          onTimeUpdate={(event) => {
            const time = event.currentTarget.currentTime;
            setScene(time >= 5.63 ? 3 : time >= 2.67 ? 2 : time >= 1.74 ? 1 : 0);
          }}
        >
          <source src="./spor-mat-landing-30.mp4" type="video/mp4" />
        </video>
      </div>
      <figcaption className="hero-video-caption">
        <p className="breakfast-caption" key={scene}>{animationCaptions[scene]}</p>
        <button className="hero-video-desktop-control" type="button" onClick={togglePlayback}>
          {playing ? "Pause video" : finished ? "Spill av igjen" : "Spill av video"}
        </button>
      </figcaption>
    </figure>
  );
}

function Logo({ showFormerName = false }: { showFormerName?: boolean }) {
  return (
    <span className="flex items-center gap-2 font-bold">
      <img src="./matlogg-logo.png" alt="" width="40" height="40" className="h-10 w-10 rounded-xl" />
      <span>
        Spor Mat
        {showFormerName && <span className="block text-sm font-normal text-muted-foreground">Tidligere MatLogg</span>}
      </span>
    </span>
  );
}

function Modal({ open, onClose, title, children }: { open: boolean; onClose: () => void; title: string; children: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const d = ref.current; if (!d) return;
    if (open && !d.open) d.showModal();
    if (!open && d.open) d.close();
  }, [open]);
  return (
    <dialog ref={ref} onClose={onClose}
      aria-labelledby="contact-dialog-title" className="m-auto w-[min(92vw,440px)] rounded-3xl border bg-card p-0 text-foreground shadow-device">
      <div className="p-7">
        <div className="flex items-center justify-between gap-4">
          <h2 id="contact-dialog-title" className="text-xl font-bold">{title}</h2>
          <button type="button" onClick={onClose} aria-label="Lukk kontaktvinduet"
            className="grid size-11 shrink-0 place-items-center rounded-full border text-xl text-muted-foreground hover:bg-muted hover:text-foreground" autoFocus>
            <span aria-hidden="true">×</span>
          </button>
        </div>
        <div className="mt-3 space-y-2 text-muted-foreground">{children}</div>
      </div>
    </dialog>
  );
}

const FAQ = [
  ["Er Spor Mat tilgjengelig?", "Du kan teste Spor Mat på iPhone via TestFlight. Appen er fortsatt under utvikling og er foreløpig ikke lansert i App Store."],
  ["Må jeg ha konto?", "Nei. Du kan logge mat på iPhonen uten å opprette konto. Innlogging er valgfritt og gir foreløpig ikke skybackup."],
  ["Hvor lagres dataene mine?", "Matloggen ligger på iPhonen. Spor Mat har foreløpig ikke sikkerhetskopi i skyen eller synk mellom enheter. Du kan lagre en kopi som JSON-fil, men appen kan ikke hente inn data fra den igjen. Du kan miste loggen hvis du sletter appen eller mister telefonen."],
];

function Faq() {
  const [open, setOpen] = useState<number | null>(0);
  return (
    <section id="faq" className="mx-auto max-w-3xl px-5 py-16 sm:py-20">
      <p className="eyebrow">Spørsmål</p>
      <h2 className="mt-3 text-4xl font-bold tracking-tight">Ofte stilte spørsmål</h2>
      <div className="mt-10 divide-y rounded-3xl border bg-card">
        {FAQ.map(([q, a], i) => (
          <div key={q}>
            <h3>
              <button id={`fq-${i}`} aria-expanded={open === i} aria-controls={`fa-${i}`} onClick={() => setOpen(open === i ? null : i)}
                className="flex min-h-16 w-full items-center justify-between gap-4 px-6 text-left font-semibold">
                {q}<span className={`text-xl text-primary transition ${open === i ? "rotate-45" : ""}`} aria-hidden>+</span>
              </button>
            </h3>
            <div id={`fa-${i}`} role="region" aria-labelledby={`fq-${i}`} hidden={open !== i} className="px-6 pb-6 text-muted-foreground">{a}</div>
          </div>
        ))}
      </div>
    </section>
  );
}

function Feature({ eyebrow, title, children, visual, flip }: { eyebrow: string; title: string; children: ReactNode; visual: ReactNode; flip?: boolean }) {
  return (
    <div className="feature-panel grid items-center gap-12 rounded-[2.5rem] border p-7 sm:p-12 lg:grid-cols-2">
      <div className={flip ? "lg:order-2" : ""}>
        <p className="eyebrow">{eyebrow}</p>
        <h3 className="mt-3 text-3xl font-bold tracking-tight sm:text-4xl">{title}</h3>
        <div className="mt-4 max-w-md space-y-3 text-muted-foreground">{children}</div>
      </div>
      <div className={flip ? "lg:order-1" : ""}>{visual}</div>
    </div>
  );
}

export default function App() {
  const [menu, setMenu] = useState(false);
  const menuButton = useRef<HTMLButtonElement>(null);
  const [dlg, setDlg] = useState<null | "contact">(null);
  const close = () => setDlg(null);
  const links = [["#funksjoner", "Funksjoner"], ["#faq", "Spørsmål"]];

  return (
    <div className="overflow-x-clip">
      <a href="#main" className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:rounded-full focus:bg-card focus:p-3">Hopp til innhold</a>
      <header className="sticky top-0 z-40 border-b bg-background/85 backdrop-blur" onKeyDown={(event) => {
        if (event.key === "Escape" && menu) {
          event.preventDefault();
          setMenu(false);
          menuButton.current?.focus();
        }
      }}>
        <nav className="mx-auto flex h-16 max-w-6xl items-center justify-between px-5" aria-label="Hovedmeny">
          <a href="#top" className="flex min-h-11 items-center" onClick={() => setMenu(false)}><Logo /></a>
          <div className="hidden items-center gap-8 md:flex">
            {links.map(([h, l]) => <a key={h} href={h} className="text-sm text-muted-foreground hover:text-foreground">{l}</a>)}
            <a href={TESTFLIGHT_URL} className="btn-primary !min-h-11 text-sm">Bli med i betaen <span aria-hidden>↗</span></a>
          </div>
          <button ref={menuButton} className="grid h-11 w-11 place-items-center rounded-full border md:hidden" aria-expanded={menu} aria-controls="mobilmeny" aria-label={menu ? "Lukk meny" : "Åpne meny"} onClick={() => setMenu(!menu)}>
            <span aria-hidden className="text-lg">{menu ? "✕" : "☰"}</span>
          </button>
        </nav>
          <nav id="mobilmeny" aria-label="Mobilmeny" hidden={!menu} className="border-t bg-background px-5 pb-5 md:hidden">
            {links.map(([h, l]) => <a key={h} href={h} onClick={() => setMenu(false)} className="flex min-h-12 items-center border-b">{l}</a>)}
            <a href={TESTFLIGHT_URL} onClick={() => setMenu(false)} className="btn-primary mt-4 w-full">Bli med i betaen <span aria-hidden>↗</span></a>
          </nav>
      </header>

      <main id="main">
        <section id="top" className="hero-section mx-auto grid max-w-6xl items-center gap-6 px-5 py-8 sm:py-10 lg:grid-cols-[1.15fr_1fr]">
          <div>
            <h1 className="text-4xl font-bold leading-[1.08] tracking-tight sm:text-6xl">
              Logg maten raskt. <span className="hero-highlight block">Finn matvarene du kjenner.</span>
            </h1>
            <p className="mt-4 max-w-lg text-base text-muted-foreground sm:text-lg">Søk etter norske matvarer eller skann strekkoden. Matloggen lagres på iPhonen, og du kan bruke appen uten konto.</p>
            <div className="mt-5 flex flex-col items-start gap-2">
              <a href="#slik" className="btn-primary w-full sm:w-auto">Se demo <span aria-hidden>→</span></a>
              <p className="text-sm text-muted-foreground">Spor Mat er under utvikling.</p>
            </div>
          </div>
          <div className="hero-stage">
            <div className="hero-orbit" aria-hidden="true" />
            <div className="hero-phone"><HeroVideo /></div>
          </div>
        </section>

        <ul className="mx-auto grid max-w-6xl gap-4 px-5 sm:grid-cols-3">
          {[["01", "Finn maten raskt", "Søk i norske råvarer eller skann en strekkode."], ["02", "Bruk måltider igjen", "Lagre måltider du spiser ofte."], ["03", "Se hva du har spist", "Se maten samlet, med eller uten mål."]].map(([n, t, d]) => (
            <li key={t} className="benefit-card rounded-3xl border bg-card p-6"><span className="eyebrow">{n}</span><p className="mt-5 text-xl font-semibold">{t}</p><p className="text-sm text-muted-foreground">{d}</p></li>
          ))}
        </ul>

        <DemoSection />

        <section className="mx-auto max-w-6xl px-5 pb-16" aria-labelledby="beta-title">
          <div className="rounded-3xl border bg-card p-6 sm:flex sm:items-center sm:justify-between sm:gap-6 sm:p-8">
            <div>
              <h2 id="beta-title" className="text-2xl font-bold tracking-tight">Test Spor Mat på iPhone</h2>
              <p className="mt-2 text-muted-foreground">Installer betaen via TestFlight og gi oss gjerne tilbakemelding der.</p>
            </div>
            <a href={TESTFLIGHT_URL} className="btn-primary mt-4 w-full shrink-0 sm:mt-0 sm:w-auto">
              Bli med i betaen <span aria-hidden>↗</span>
            </a>
          </div>
        </section>

        <section id="funksjoner" className="mx-auto max-w-6xl space-y-8 px-5">
          <section className="meal-story" aria-labelledby="meal-story-title">
            <div className="meal-story-heading">
              <p className="eyebrow">Lagrede måltider</p>
              <h2 id="meal-story-title">Favorittfrokosten din.<br /><span>Klar igjen i morgen.</span></h2>
              <p>Spiser du ofte det samme til frokost? Lagre måltidet og legg det til i loggen neste gang. Du velger dato og måltid og kan angre etterpå.</p>
            </div>
            <div className="meal-story-pictures">
              <figure className="meal-photo meal-photo-breakfast">
                <img src="./meals/yoghurt.jpg" alt="Illustrasjon av yoghurt med havre, blåbær og banan" width="640" height="640" loading="lazy" />
                <figcaption><span>01 / Frokost</span><strong>Yoghurt med havre og bær</strong></figcaption>
              </figure>
              <figure className="meal-photo meal-photo-dinner">
                <img src="./meals/salmon.jpg" alt="Illustrasjon av laks med poteter og brokkoli" width="640" height="640" loading="lazy" />
                <figcaption><span>02 / Middag</span><strong>Laks med poteter</strong></figcaption>
              </figure>
            </div>
            <div className="meal-story-app">
              <AppScreenshot screen="meals" label="Lagrede måltider" />
            </div>
            <p className="meal-image-note">Måltidsbildene er laget med KI.</p>
          </section>
          <Feature flip eyebrow="Utvikling" title="Se hvordan det går over tid" visual={
            <AppScreenshot screen="overview" label="Utvikling – mat, skritt, vekt og treningsøkter" />
          }>
            <p>Se oversikten for en dag, en uke eller en måned. Du velger selv hva du vil vise. Mål og vekt er valgfrie.</p>
            <p>Hvis du kobler til Apple Helse, kan du se skritt, vekt og treningsøkter i Spor Mat. Du kan også legge inn vekten selv.</p>
          </Feature>
          <Feature eyebrow="Lokalt" title="Logg mat også uten nett" visual={
            <AppScreenshot screen="diary" label="Dagbok – dagens måltider lagret på iPhonen" />
          }>
            <p>Matloggen og lagrede matvarer ligger på iPhonen. Du kan logge maten du allerede har lagret, også uten nett.</p>
            <p>Du kan trenge nett for å finne nye produkter. Appen tilbyr ikke skybackup eller synk mellom enheter. Data kan gå tapt hvis du sletter appen eller mister telefonen.</p>
          </Feature>
        </section>

        <Faq />
      </main>

      <footer className="border-t">
        <div className="mx-auto flex max-w-6xl flex-col gap-3 px-5 py-7 sm:flex-row sm:items-start sm:justify-between">
          <Logo showFormerName />
          <nav aria-label="Bunnmeny" className="flex flex-wrap items-center gap-x-5 text-sm text-muted-foreground sm:-mt-2">
            <a href="./personvern.html" className="inline-flex min-h-11 items-center hover:text-foreground hover:underline underline-offset-4">Personvern</a>
            <button onClick={() => setDlg("contact")} className="min-h-11 hover:text-foreground hover:underline underline-offset-4">Kontakt</button>
            <a href="https://www.instagram.com/spormat.app/" aria-label="Spor Mat på Instagram" className="inline-flex h-11 w-11 items-center justify-center rounded-full hover:bg-muted hover:text-foreground">
              <svg aria-hidden="true" className="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
                <rect x="3" y="3" width="18" height="18" rx="5" />
                <circle cx="12" cy="12" r="4" />
                <circle cx="17.4" cy="6.7" r="1" fill="currentColor" stroke="none" />
              </svg>
            </a>
          </nav>
        </div>
      </footer>

      <Modal open={dlg === "contact"} onClose={close} title="Kontakt Spor Mat">
        <p className="select-text font-medium text-foreground">spormat.app@gmail.com</p>
        <p className="text-sm">Ikke send matlogger, vekt eller andre helseopplysninger på e-post.</p>
        <a className="btn-primary mt-4 w-full" href="mailto:spormat.app@gmail.com">Send e-post</a>
      </Modal>
    </div>
  );
}
