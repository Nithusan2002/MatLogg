import { productNameSearch } from "../product-name-search/index.ts";

const request = (query: string) =>
  new Request("https://qa.invalid", {
    method: "POST",
    body: JSON.stringify({ query }),
  });

Deno.test("returns deduplicated barcode candidates only", async () => {
  const response = await productNameSearch(
    request("grandiosa"),
    "qa",
    () => Promise.resolve(true),
    () =>
      Promise.resolve(Response.json({
        data: [
          { ean: "7039010019804", image: "https://qa.invalid/image" },
          { ean: "7039010019804" },
          { ean: "7039010019828", is_medicine: true },
          { ean: "invalid" },
        ],
      })),
  );
  if (
    response.status !== 200 ||
    JSON.stringify(await response.json()) !== '["7039010019804"]'
  ) {
    throw new Error("Expected one barcode without image metadata");
  }
});

Deno.test("fails closed without key, within quota or on invalid input", async () => {
  const denied = () => Promise.resolve(false);
  let called = false;
  const upstream = () => {
    called = true;
    return Promise.resolve(new Response());
  };
  for (
    const [query, key, expected] of [
      ["grandiosa", undefined, 503],
      ["grandiosa", "qa", 429],
      ["x".repeat(1200), "qa", 400],
    ] as const
  ) {
    if (
      (await productNameSearch(request(query), key, denied, upstream))
        .status !== expected
    ) {
      throw new Error("Unexpected validation or quota response");
    }
  }
  if (called) throw new Error("Unexpected upstream call");
});

const barcode = "7039010019828";
const barcodeRequest = (value: unknown = barcode) =>
  new Request("https://qa.invalid", {
    method: "POST",
    body: JSON.stringify({ barcode: value }),
  });

Deno.test("uses the exact EAN endpoint and returns only its approved image", async () => {
  const response = await productNameSearch(
    barcodeRequest(),
    "qa",
    () => Promise.resolve(true),
    (input) => {
      if (String(input) !== `https://kassal.app/api/v1/products/ean/${barcode}`) {
        throw new Error("Expected exact EAN lookup");
      }
      return Promise.resolve(Response.json({
        data: {
          ean: barcode,
          products: [
            { image: "https://bilder.ngdata.no/7039010019804/meny/large.jpg" },
            { image: `https://qa.invalid/${barcode}/large.jpg` },
            { ean: "7039010019804", image: `https://bilder.ngdata.no/${barcode}/wrong.jpg` },
            { image: `https://bilder.ngdata.no/${barcode}/meny/large.jpg` },
          ],
        },
      }));
    },
  );
  const body = await response.json();
  if (
    response.status !== 200 || body.barcode !== barcode ||
    body.imageURL !== `https://bilder.ngdata.no/${barcode}/meny/large.jpg`
  ) throw new Error("Expected only the approved image for this EAN");
});

Deno.test("enforces checksum and quota before an image lookup", async () => {
  const unexpected = () => {
    throw new Error("Unexpected upstream call");
  };
  const denied = () => Promise.resolve(false);
  for (const [value, status] of [["7039010019829", 400], [barcode, 429]] as const) {
    const result = await productNameSearch(barcodeRequest(value), "qa", denied, unexpected);
    if (result.status !== status) throw new Error("Unexpected image lookup status");
  }
});

Deno.test("distinguishes image misses from wrong EANs and upstream errors", async () => {
  for (
    const [upstream, status] of [
      [() => new Response(null, { status: 404 }), 200],
      [() => Response.json({ data: { ean: barcode, products: [] } }), 200],
      [() => Response.json({ data: { ean: "7039010019804", products: [] } }), 503],
      [() => new Response(null, { status: 429 }), 503],
    ] as const
  ) {
    const result = await productNameSearch(
      barcodeRequest(), "qa", () => Promise.resolve(true),
      () => Promise.resolve(upstream()),
    );
    if (result.status !== status) throw new Error("Unexpected image lookup status");
    if (status === 200 && (await result.json()).imageURL !== null) {
      throw new Error("Expected confirmed absence of an approved image");
    }
  }
});
