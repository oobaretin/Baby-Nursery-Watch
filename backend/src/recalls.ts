import type { RecallRecord, RecallSource } from "./types";

const FDA_FOOD = "https://api.fda.gov/food/enforcement.json?limit=100";
const FDA_DEVICE = "https://api.fda.gov/device/enforcement.json?limit=100";
const CPSC = "https://www.saferproducts.gov/RestWebServices/Recall?format=json&RecallDescription=child";

interface FDARow {
  recall_number?: string;
  product_description?: string;
  recalling_firm?: string;
  reason_for_recall?: string;
  code_info?: string;
}

interface CPSCRow {
  RecallID?: number;
  Title?: string;
  Description?: string;
  URL?: string;
  Products?: Array<{ Name?: string; Model?: string }>;
  Manufacturers?: Array<{ Name?: string }>;
}

function mapFDA(rows: FDARow[], source: RecallSource): RecallRecord[] {
  return rows.map((row) => {
    const id = row.recall_number ?? crypto.randomUUID();
    const title = row.product_description ?? "FDA enforcement action";
    const summary = [row.reason_for_recall, row.code_info].filter(Boolean).join(" ");
    const brand = row.recalling_firm ?? "";
    return {
      id: `fda-${source}-${id}`,
      source,
      title,
      summary: summary || title,
      brandHints: brand ? [brand] : [],
      productHints: [title],
      officialURL: `https://api.fda.gov/food/enforcement.json?search=recall_number:${id}`,
    };
  });
}

function mapCPSC(rows: CPSCRow[]): RecallRecord[] {
  return rows.map((row) => ({
    id: `cpsc-${row.RecallID ?? 0}`,
    source: "cpsc" as const,
    title: row.Title ?? "CPSC recall",
    summary: row.Description ?? row.Title ?? "",
    brandHints: (row.Manufacturers ?? []).map((m) => m.Name).filter(Boolean) as string[],
    productHints: [
      ...(row.Products ?? []).map((p) => p.Name).filter(Boolean) as string[],
      ...(row.Products ?? []).map((p) => p.Model).filter(Boolean) as string[],
    ],
    officialURL: row.URL ?? null,
  }));
}

export async function fetchGovernmentRecalls(): Promise<RecallRecord[]> {
  const [foodRes, deviceRes, cpscRes] = await Promise.all([
    fetch(FDA_FOOD),
    fetch(FDA_DEVICE),
    fetch(CPSC),
  ]);
  const foodJson = (await foodRes.json()) as { results?: FDARow[] };
  const deviceJson = (await deviceRes.json()) as { results?: FDARow[] };
  const cpscJson = (await cpscRes.json()) as CPSCRow[];
  return [
    ...mapFDA(foodJson.results ?? [], "fdaFood"),
    ...mapFDA(deviceJson.results ?? [], "fdaDevice"),
    ...mapCPSC(Array.isArray(cpscJson) ? cpscJson : []),
  ];
}

export async function refreshRecallCache(kv: KVNamespace): Promise<RecallRecord[]> {
  const recalls = await fetchGovernmentRecalls();
  await kv.put(
    "recalls:latest",
    JSON.stringify({ fetchedAt: new Date().toISOString(), recalls }),
    { expirationTtl: 60 * 60 * 12 }
  );
  return recalls;
}

export async function getCachedRecalls(kv: KVNamespace): Promise<{ fetchedAt: string; recalls: RecallRecord[] }> {
  const raw = await kv.get("recalls:latest");
  if (raw) return JSON.parse(raw) as { fetchedAt: string; recalls: RecallRecord[] };
  const recalls = await refreshRecallCache(kv);
  return { fetchedAt: new Date().toISOString(), recalls };
}