export type MatchConfidence = "strong" | "possible";

export type RecallSource = "fdaFood" | "fdaDevice" | "cpsc";

export interface NurseryItem {
  id: string;
  category: string;
  brand: string;
  productName: string;
  modelOrUPC?: string | null;
  barcode?: string | null;
}

export interface RecallRecord {
  id: string;
  source: RecallSource;
  title: string;
  summary: string;
  brandHints: string[];
  productHints: string[];
  officialURL?: string | null;
}

export interface RecallMatch {
  id: string;
  itemID: string;
  recallID: string;
  source: RecallSource;
  confidence: MatchConfidence;
  headline: string;
  rationale: string;
  officialURL?: string | null;
  matchedAt: string;
  isRead: boolean;
}

export interface Env {
  RECALL_CACHE: KVNamespace;
  DEVICE_REGISTRY: KVNamespace;
  APNS_TEAM_ID?: string;
  APNS_KEY_ID?: string;
  APNS_PRIVATE_KEY?: string;
  APNS_TOPIC?: string;
  /** Bearer token for POST /v1/admin/refresh — set via `wrangler secret put ADMIN_SECRET` */
  ADMIN_SECRET?: string;
}