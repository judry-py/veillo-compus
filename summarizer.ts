// summarizer.ts — Gemini sélectionne et résume les articles collectés par domaine
import { GoogleGenAI, Type } from "@google/genai";
import { RawArticle } from "./collector.js";
import { DOMAINS, DomainId } from "./sources.js";

const MODEL = "gemini-3.1-flash-lite";
const MAX_CANDIDATES_PER_DOMAIN = 15;
const MAX_SELECTED_PER_DOMAIN = 5;
const MAX_RETRIES_429 = 4;

export interface Article {
  id: string;
  domain: DomainId;
  category: string;
  title: string;
  summary: string;
  key_points: string[];
  impact: string;
  source_name: string;
  source_url: string;
  source_tier: "official" | "press";
  published_at: string;
  generated_at: string;
  reading_time: number;
  importance: number; // 1 (mineur) à 5 (majeur)
  image_url?: string;
}

const responseSchema = {
  type: Type.ARRAY,
  items: {
    type: Type.OBJECT,
    properties: {
      index: { type: Type.INTEGER },
      title: { type: Type.STRING },
      category: { type: Type.STRING },
      summary: { type: Type.STRING },
      key_points: { type: Type.ARRAY, items: { type: Type.STRING } },
      impact: { type: Type.STRING },
      importance: { type: Type.INTEGER },
    },
    required: [
      "index",
      "title",
      "category",
      "summary",
      "key_points",
      "impact",
      "importance",
    ],
  },
};

function buildPrompt(domain: DomainId, candidates: RawArticle[]): string {
  const cfg = DOMAINS[domain];
  const categoriesList = cfg.categories.join(", ");
  const list = candidates
    .map(
      (a, i) =>
        `[${i}] (${a.tier}) ${a.sourceName} — ${a.title}\n${
          a.excerpt || "(pas d'extrait)"
        }`
    )
    .join("\n\n");

  return `Tu es rédacteur d'une application de veille universitaire ("Veillo Campus") pour des étudiants en Centrafrique (espace CEMAC / OHADA).
Domaine : ${cfg.name}.
Catégories autorisées pour ce domaine : ${categoriesList}.

Parmi les articles ci-dessous, choisis au maximum les ${MAX_SELECTED_PER_DOMAIN} plus pertinents pour un étudiant de ce domaine. Privilégie les actualités africaines, CEMAC, OHADA/SYSCOHADA, BEAC/COBAC, les textes officiels et les faits concrets ; ignore le contenu promotionnel.

Pour chaque article choisi, rédige EN FRANÇAIS :
- index : le numéro entre crochets de l'article source
- title : titre clair et factuel (max 90 caractères)
- category : exactement une des valeurs suivantes : ${categoriesList}
- summary : 2 à 3 phrases fidèles à la source. Indique explicitement le pays concerné (d'après la source). Si une règle juridique ou réglementaire est évoquée et ne s'applique que hors de l'espace OHADA, précise-le clairement dans le résumé.
- key_points : 3 points clés courts
- impact : 1 phrase concrète expliquant ce que cela change pour un étudiant de ce domaine
- importance : entier de 1 à 5 :
  * 5 = urgent et concernant directement les étudiants du domaine
  * 4 = changement majeur
  * 3 ou moins = le reste (3 = intéressant, 1-2 = mineur).

Règles strictes :
- Base-toi UNIQUEMENT sur le titre et l'extrait fournis. N'invente aucun chiffre, nom, lieu, texte de loi ni date absent de la source.
- Si l'extrait est trop pauvre, reste prudent et général.

ARTICLES :
${list}`;
}

function isRateLimitError(err: unknown): boolean {
  if (!err || typeof err !== "object") return false;
  const e = err as { status?: number; code?: number; message?: string };
  if (e.status === 429 || e.code === 429) return true;
  return /429|RESOURCE_EXHAUSTED|rate limit/i.test(e.message ?? "");
}

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function generateWithRetry(
  ai: GoogleGenAI,
  prompt: string
): Promise<string> {
  let delayMs = 4000;
  for (let attempt = 0; attempt <= MAX_RETRIES_429; attempt++) {
    try {
      const response = await ai.models.generateContent({
        model: MODEL,
        contents: prompt,
        config: {
          responseMimeType: "application/json",
          responseSchema,
          temperature: 0.2,
        },
      });
      return response.text ?? "[]";
    } catch (err) {
      if (isRateLimitError(err) && attempt < MAX_RETRIES_429) {
        console.warn(
          `[Gemini] Erreur 429, nouvelle tentative dans ${delayMs} ms (essai ${
            attempt + 1
          }/${MAX_RETRIES_429})`
        );
        await sleep(delayMs);
        delayMs *= 2;
        continue;
      }
      throw err;
    }
  }
  throw new Error("Échec Gemini après réessais 429");
}

function normalizeCategory(domain: DomainId, raw: unknown): string {
  const allowed = DOMAINS[domain].categories;
  if (typeof raw === "string") {
    const match = allowed.find(
      (c) => c.toLowerCase() === raw.trim().toLowerCase()
    );
    if (match) return match;
  }
  return allowed[0];
}

export async function summarizeDomain(
  ai: GoogleGenAI,
  domain: DomainId,
  articles: RawArticle[]
): Promise<Article[]> {
  const filtered = articles.filter((a) => a.domain === domain);
  const sorted = [...filtered].sort((a, b) => {
    if (a.tier === b.tier) {
      return b.publishedAt.getTime() - a.publishedAt.getTime();
    }
    return a.tier === "official" ? -1 : 1;
  });
  const candidates = sorted.slice(0, MAX_CANDIDATES_PER_DOMAIN);
  if (candidates.length === 0) return [];

  const text = await generateWithRetry(ai, buildPrompt(domain, candidates));
  const parsed = JSON.parse(text);
  if (!Array.isArray(parsed)) {
    throw new Error(`Réponse Gemini invalide pour ${domain}`);
  }

  const now = new Date().toISOString();
  const result: Article[] = [];
  const usedIndices = new Set<number>();

  for (const item of parsed) {
    const idx = item?.index;
    if (typeof idx !== "number" || idx < 0 || idx >= candidates.length) continue;
    if (usedIndices.has(idx)) continue;
    usedIndices.add(idx);

    const src = candidates[idx];
    const summary = String(item.summary ?? "").trim();
    const keyPoints = Array.isArray(item.key_points)
      ? item.key_points.map((k: unknown) => String(k).trim()).filter(Boolean).slice(0, 4)
      : [];
    const wordCount = (summary + " " + keyPoints.join(" ")).split(/\s+/).length;

    const article: Article = {
      id: "",
      domain,
      category: normalizeCategory(domain, item.category),
      title: String(item.title ?? src.title).trim().slice(0, 120),
      summary,
      key_points: keyPoints,
      impact: String(item.impact ?? "").trim(),
      source_name: src.sourceName,
      source_url: src.url,
      source_tier: src.tier,
      published_at: src.publishedAt.toISOString(),
      generated_at: now,
      reading_time: Math.max(1, Math.round(wordCount / 180)),
      importance: Math.min(
        5,
        Math.max(1, Math.round(Number(item.importance) || 3))
      ),
    };
    if (src.imageUrl) {
      article.image_url = src.imageUrl;
    }
    result.push(article);
  }

  return result;
}
