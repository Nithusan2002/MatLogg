export async function productNameSearch(
  request: Request,
  key: string | undefined,
  reserve: () => Promise<boolean>,
  upstream: typeof fetch = fetch,
): Promise<Response> {
  const reply = (body: unknown, status = 200) =>
    Response.json(body, { status, headers: { "Cache-Control": "no-store" } });
  if (request.method !== "POST") {
    return reply({ code: "method_not_allowed" }, 405);
  }
  if (!key) return reply({ code: "search_unavailable" }, 503);

  let query: string;
  let barcode: unknown;
  let includeImages = false;
  try {
    if (!request.body) return reply({ code: "invalid_query" }, 400);
    const reader = request.body.getReader();
    const decoder = new TextDecoder();
    let text = "";
    let size = 0;
    while (true) {
      const chunk = await reader.read();
      if (chunk.done) break;
      size += chunk.value.length;
      if (size > 1024) {
        await reader.cancel();
        return reply({ code: "invalid_query" }, 400);
      }
      text += decoder.decode(chunk.value, { stream: true });
    }
    const body = JSON.parse(text + decoder.decode());
    barcode = body?.barcode;
    includeImages = body?.includeImages === true;
    query = typeof body?.query === "string" ? body.query.trim() : "";
  } catch {
    return reply({ code: "invalid_query" }, 400);
  }
  if (barcode !== undefined) {
    if (query || !isValidBarcode(barcode)) {
      return reply({ code: "invalid_barcode" }, 400);
    }
    try {
      if (!await reserve()) return reply({ code: "rate_limited" }, 429);
      const response = await upstream(
        new URL(`https://kassal.app/api/v1/products/ean/${barcode}`),
        {
          headers: { Authorization: `Bearer ${key}` },
          redirect: "error",
          signal: AbortSignal.timeout(2200),
        },
      );
      if (response.status === 404) return reply({ barcode, imageURL: null });
      if (!response.ok) return reply({ code: "image_unavailable" }, 503);
      const body = await response.json();
      if (body?.data?.ean !== barcode || !Array.isArray(body.data.products)) {
        return reply({ code: "image_unavailable" }, 503);
      }
      if (body.data.is_medicine === true) return reply({ barcode, imageURL: null });
      for (const offer of body.data.products) {
        if (!offer || offer.is_medicine === true ||
            (offer.ean != null && offer.ean !== barcode)) continue;
        const imageURL = productImageURL(offer.image);
        if (imageURL && new URL(imageURL).pathname.startsWith(`/${barcode}/`)) {
          return reply({ barcode, imageURL });
        }
      }
      return reply({ barcode, imageURL: null });
    } catch {
      return reply({ code: "image_unavailable" }, 503);
    }
  }

  if (query.length < 2 || query.length > 100) {
    return reply({ code: "invalid_query" }, 400);
  }

  try {
    if (!await reserve()) return reply({ code: "rate_limited" }, 429);
    const url = new URL("https://kassal.app/api/v1/products");
    url.searchParams.set("search", query);
    url.searchParams.set("size", "20");
    const response = await upstream(url, {
      headers: { Authorization: `Bearer ${key}` },
      redirect: "error",
      signal: AbortSignal.timeout(2200),
    });
    if (!response.ok) return reply({ code: "search_unavailable" }, 503);
    const body = await response.json();
    if (!Array.isArray(body?.data)) {
      return reply({ code: "search_unavailable" }, 503);
    }
    const candidates = new Map<string, string | null>();
    for (const offer of body.data.slice(0, 20)) {
      if (
        offer && !offer.is_medicine && typeof offer.ean === "string" &&
        /^(?:[0-9]{8}|[0-9]{12,14})$/.test(offer.ean)
      ) {
        if (!candidates.has(offer.ean)) {
          candidates.set(offer.ean, includeImages ? productImageURL(offer.image) : null);
        }
      }
      if (candidates.size === 5) break;
    }
    if (!includeImages) return reply([...candidates.keys()]);
    return reply(Array.from(candidates, ([barcode, imageURL]) => ({ barcode, imageURL })));
  } catch {
    return reply({ code: "search_unavailable" }, 503);
  }
}

function isValidBarcode(value: unknown): value is string {
  if (typeof value !== "string" || !/^(?:[0-9]{8}|[0-9]{12,14})$/.test(value)) {
    return false;
  }
  let total = 0;
  for (let i = value.length - 1; i >= 0; i--) {
    const position = value.length - 1 - i;
    total += Number(value[i]) * (position % 2 === 0 ? 1 : 3);
  }
  return total % 10 === 0;
}

function productImageURL(value: unknown): string | null {
  if (typeof value !== "string" || value.length > 1024) return null;
  try {
    const url = new URL(value);
    return url.protocol === "https:" && url.hostname === "bilder.ngdata.no" &&
        !url.username && !url.password && !url.port ? url.href : null;
  } catch {
    return null;
  }
}

if (import.meta.main) {
  const { serviceClient } = await import("../_shared/client.ts");
  Deno.serve((request) =>
    productNameSearch(
      request,
      Deno.env.get("KASSALAPP_NAME_SEARCH_API_KEY"),
      async () => {
        const { data, error } = await serviceClient().rpc(
          "reserve_product_name_search_v1",
        );
        if (error || typeof data !== "boolean") {
          throw new Error("Search budget unavailable");
        }
        return data;
      },
    )
  );
}
