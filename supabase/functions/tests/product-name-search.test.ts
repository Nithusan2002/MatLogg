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
