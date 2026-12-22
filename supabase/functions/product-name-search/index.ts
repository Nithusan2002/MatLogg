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
    query = typeof body?.query === "string" ? body.query.trim() : "";
  } catch {
    return reply({ code: "invalid_query" }, 400);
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
    const codes = new Set<string>();
    for (const offer of body.data.slice(0, 20)) {
      if (
        offer && !offer.is_medicine && typeof offer.ean === "string" &&
        /^(?:[0-9]{8}|[0-9]{12,14})$/.test(offer.ean)
      ) codes.add(offer.ean);
      if (codes.size === 5) break;
    }
    return reply([...codes]);
  } catch {
    return reply({ code: "search_unavailable" }, 503);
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
