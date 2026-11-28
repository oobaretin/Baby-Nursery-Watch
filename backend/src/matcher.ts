import type { MatchConfidence, NurseryItem, RecallMatch, RecallRecord, RecallSource } from "./types";

function normalize(text: string): string {
  return text
    .toLowerCase()
    .normalize("NFKD")
    .replace(/&/g, " and ")
    .replace(/[^a-z0-9]+/g, " ")
    .trim();
}

function tokens(text: string): Set<string> {
  return new Set(
    normalize(text)
      .split(/\s+/)
      .filter((t) => t.length >= 2)
  );
}

function tokenOverlap(needle: string, haystack: string): number {
  const a = tokens(needle);
  const b = tokens(haystack);
  let count = 0;
  for (const t of a) if (b.has(t)) count++;
  return count;
}

function modelHit(item: NurseryItem, corpus: string): boolean {
  const model = item.modelOrUPC ?? item.barcode ?? "";
  if (!model) return false;
  const n = normalize(corpus);
  if (n.includes(normalize(model))) return true;
  const digits = model.replace(/\D/g, "");
  return digits.length >= 4 && n.includes(digits);
}

function buildRationale(confidence: MatchConfidence, source: RecallSource, parts: string[]): string {
  const agency = source === "cpsc" ? "CPSC" : "FDA";
  const level = confidence === "strong" ? "Strong" : "Possible";
  const detail = parts.length ? parts.join(", ") : "keyword similarity";
  return `${level} ${agency} match based on ${detail}. Review the official notice before taking action.`;
}

function matchOne(item: NurseryItem, recall: RecallRecord): RecallMatch | null {
  const corpus = [recall.title, recall.summary, ...recall.brandHints, ...recall.productHints].join(" ");
  const brandScore = tokenOverlap(item.brand, corpus);
  const productScore = tokenOverlap(item.productName, corpus);
  const model = modelHit(item, corpus);

  let confidence: MatchConfidence | null = null;
  if (recall.source === "cpsc") {
    if (brandScore >= 1 && (productScore >= 1 || model)) confidence = "strong";
    else if (brandScore >= 1 || productScore >= 1 || model) confidence = "possible";
  } else {
    const strong = brandScore >= 1 && (productScore >= 1 || model);
    const possible = !strong && (brandScore >= 1 || productScore >= 1);
    confidence = strong ? "strong" : possible ? "possible" : null;
  }
  if (!confidence) return null;

  const parts: string[] = [];
  if (brandScore > 0) parts.push("brand overlap");
  if (productScore > 0) parts.push("product name overlap");
  if (model) parts.push("model/UPC mention");

  return {
    id: crypto.randomUUID(),
    itemID: item.id,
    recallID: recall.id,
    source: recall.source,
    confidence,
    headline: recall.title,
    rationale: buildRationale(confidence, recall.source, parts),
    officialURL: recall.officialURL ?? null,
    matchedAt: new Date().toISOString(),
    isRead: false,
  };
}

export function matchItems(items: NurseryItem[], recalls: RecallRecord[]): RecallMatch[] {
  const all: RecallMatch[] = [];
  for (const item of items) {
    for (const recall of recalls) {
      const hit = matchOne(item, recall);
      if (hit) all.push(hit);
    }
  }
  const map = new Map<string, RecallMatch>();
  for (const m of all) {
    const key = `${m.itemID}|${m.recallID}|${m.source}`;
    const prev = map.get(key);
    if (!prev || rank(m.confidence) > rank(prev.confidence)) map.set(key, m);
  }
  return [...map.values()];
}

function rank(c: MatchConfidence): number {
  return c === "strong" ? 2 : 1;
}