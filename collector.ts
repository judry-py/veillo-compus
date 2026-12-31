// collector.ts — collecte les articles des dernières 24 h depuis SOURCES
import { pathToFileURL } from "node:url";
import Parser from "rss-parser";
import { SOURCES, Source, DomainId } from "./sources.js";

export interface RawArticle {
  sourceId: string;
  sourceName: string;
  tier: Source["tier"];
  domain: DomainId;
  lang: Source["lang"];
  title: string;
  url: string;
  publishedAt: Date;
  excerpt: string;
  imageUrl?: string;
}

type CustomItem = {
  "media:content"?: { $?: { url?: string } } | Array<{ $?: { url?: string } }>;
  "media:thumbnail"?: { $?: { url?: string } } | Array<{ $?: { url?: string } }>;
};

const parser = new Parser<Record<string, unknown>, CustomItem>({
  timeout: 20000,
  headers: { "User-Agent": "VeilloCampusBot/1.0" },
  customFields: {
    item: ["media:content", "media:thumbnail"],
  },
});

const MAX_AGE_MS = 24 * 60 * 60 * 1000;
const MAX_PER_SOURCE = 10;
const EXCERPT_LENGTH = 1500;

function decodeEntities(text: string): string {
  return text
    .replaceAll("&nbsp;", " ")
    .replaceAll("&amp;", "&")
    .replaceAll("&quot;", '"')
    .replaceAll("&#39;", "'")
    .replaceAll("&apos;", "'")
    .replaceAll("&rsquo;", "’")
    .replaceAll("&lsquo;", "‘")
    .replaceAll("&ldquo;", "«")
    .replaceAll("&rdquo;", "»")
    .replaceAll("&ndash;", "–")
    .replaceAll("&mdash;", "—")
    .replaceAll("&hellip;", "…")
    .replace(/&#(\d+);/g, (_, dec) => {
      const code = Number.parseInt(dec, 10);
      return Number.isFinite(code) ? String.fromCodePoint(code) : _;
    })
    .replace(/&#x([0-9a-f]+);/gi, (_, hex) => {
      const code = Number.parseInt(hex, 16);
      return Number.isFinite(code) ? String.fromCodePoint(code) : _;
    });
}

function clean(text = "", maxLength = EXCERPT_LENGTH): string {
  return decodeEntities(text.replace(/<[^<>]*>/g, " "))
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, maxLength);
}

function normalizeUrl(url: string): string {
  try {
    const u = new URL(url);
    u.hash = "";
    [...u.searchParams.keys()]
      .filter((k) => k.startsWith("utm_"))
      .forEach((k) => u.searchParams.delete(k));
    return (u.origin + u.pathname).replace(/\/$/, "").toLowerCase() + u.search;
  } catch {
    return url;
  }
}

function normalizeTitle(title: string): string {
  return title
    .toLowerCase()
    .replace(/[^a-z0-9àâçéèêëîïôûù ]/g, "")
    .replace(/\s+/g, " ")
    .trim();
}

function extractImageUrl(item: Parser.Item & CustomItem): string | undefined {
  const enc = item.enclosure;
  if (enc?.url && (!enc.type || enc.type.startsWith("image/"))) {
    return enc.url;
  }
  const media = item["media:content"] ?? item["media:thumbnail"];
  const first = Array.isArray(media) ? media[0] : media;
  const url = first?.$?.url;
  if (url && /^https?:\/\//i.test(url)) return url;
  return undefined;
}

async function fetchSource(source: Source, since: number): Promise<RawArticle[]> {
  const feed = await parser.parseURL(source.url);
  return (feed.items ?? [])
    .map((item) => {
      const date = new Date(item.isoDate ?? item.pubDate ?? "");
      return {
        sourceId: source.id,
        sourceName: source.name,
        tier: source.tier,
        domain: source.domain,
        lang: source.lang,
        title: clean(item.title ?? "", 300),
        url: (item.link ?? "").trim(),
        publishedAt: date,
        excerpt: clean(item.contentSnippet ?? item.content ?? item.summary),
        imageUrl: extractImageUrl(item),
      };
    })
    .filter(
      (a) =>
        a.title &&
        a.url &&
        !Number.isNaN(a.publishedAt.getTime()) &&
        a.publishedAt.getTime() >= since
    )
    .sort((a, b) => b.publishedAt.getTime() - a.publishedAt.getTime())
    .slice(0, MAX_PER_SOURCE);
}

export async function collectArticles(): Promise<RawArticle[]> {
  const since = Date.now() - MAX_AGE_MS;

  // Un flux en panne ne bloque pas les autres
  const results = await Promise.allSettled(
    SOURCES.map((s: Source) => fetchSource(s, since))
  );

  const all: RawArticle[] = [];
  results.forEach((r: PromiseSettledResult<RawArticle[]>, i: number) => {
    if (r.status === "fulfilled") all.push(...r.value);
    else console.warn(`Flux en échec: ${SOURCES[i].id} — ${r.reason}`);
  });

  // Dédoublonnage par domaine : les sources officielles passent avant la presse
  all.sort((a, b) => {
    if (a.tier === b.tier) return 0;
    return a.tier === "official" ? -1 : 1;
  });

  const seenUrls = new Set<string>();
  const seenTitles = new Set<string>();
  const unique: RawArticle[] = [];
  for (const a of all) {
    const u = `${a.domain}:${normalizeUrl(a.url)}`;
    const t = `${a.domain}:${normalizeTitle(a.title)}`;
    if (seenUrls.has(u) || seenTitles.has(t)) continue;
    seenUrls.add(u);
    seenTitles.add(t);
    unique.push(a);
  }

  return unique.sort((a, b) => b.publishedAt.getTime() - a.publishedAt.getTime());
}

const isDirectRun =
  process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href;
if (isDirectRun) {
  try {
    const articles = await collectArticles();
    console.log(`${articles.length} articles collectés`);
    articles
      .slice(0, 8)
      .forEach((a) =>
        console.log(`- [${a.domain}] ${a.title} (${a.sourceName})`)
      );
  } catch (error: unknown) {
    console.error("Échec de la collecte:", error);
    process.exitCode = 1;
  }
}
