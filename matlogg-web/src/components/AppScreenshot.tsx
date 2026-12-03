type Screen = "home" | "meals" | "search" | "overview" | "flow-search" | "flow-amount" | "flow-log" | "diary";

export function AppScreenshot({ screen, label, priority = false }: {
  screen: Screen;
  label: string;
  priority?: boolean;
}) {
  return (
    <figure className="mx-auto w-full max-w-[300px] lg:max-w-[350px]">
      <div className="phone-frame">
        <img
          src={`./screenshots/${screen}.png`}
          alt={`Skjermbilde fra Spor Mat: ${label}. Viser eksempeldata.`}
          width={1179}
          height={2556}
          loading={priority ? "eager" : "lazy"}
          fetchPriority={priority ? "high" : "auto"}
          className="block h-auto w-full rounded-[1.9rem]"
        />
      </div>
      <figcaption className="mt-4 text-center text-xs leading-relaxed text-muted-foreground">
        {label} · skjermbilde fra appen med eksempeldata
      </figcaption>
    </figure>
  );
}
