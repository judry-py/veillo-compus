// run.ts — exécuté par GitHub Actions (collecte, résumés Gemini séquentiels, Firestore, FCM)
import { pathToFileURL } from "node:url";
import { initializeApp, cert } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { GoogleGenAI } from "@google/genai";
import { createHash } from "node:crypto";

import { collectArticles } from "./collector.js";
import { summarizeDomain, Article } from "./summarizer.js";
import { DOMAIN_IDS, DOMAINS, DomainId } from "./sources.js";

// ---------- Configuration ----------
const GEMINI_API_KEY = process.env.GEMINI_API_KEY;
const SERVICE_ACCOUNT = process.env.FIREBASE_SERVICE_ACCOUNT;
if (!GEMINI_API_KEY || !SERVICE_ACCOUNT) {
  throw new Error("GEMINI_API_KEY et FIREBASE_SERVICE_ACCOUNT sont requis");
}

initializeApp({ credential: cert(JSON.parse(SERVICE_ACCOUNT)) });
const db = getFirestore();

const DIGEST_HOUR = 8; // 08h07 heure de Bangui
const BREAKING_MIN_IMPORTANCE = 4;
const MAX_ALERTS_PER_DOMAIN_PER_RUN = 2;
const FIRESTORE_BATCH_LIMIT = 400;
const FORCE_DIGEST = process.env.FORCE_DIGEST === "true";

const idFromKey = (key: string) =>
  createHash("sha1").update(key).digest("hex").slice(0, 20);

function banguiNow() {
  const now = new Date();
  const hour = Number.parseInt(
    new Intl.DateTimeFormat("fr-FR", {
      timeZone: "Africa/Bangui",
      hour: "numeric",
      hour12: false,
    }).format(now),
    10
  );
  const date = new Intl.DateTimeFormat("sv-SE", {
    timeZone: "Africa/Bangui",
  }).format(now); // YYYY-MM-DD
  return { hour, date };
}

type BatchWriteOp = (batch: FirebaseFirestore.WriteBatch) => void;

async function commitInBatches(ops: BatchWriteOp[]): Promise<void> {
  for (let i = 0; i < ops.length; i += FIRESTORE_BATCH_LIMIT) {
    const batch = db.batch();
    const slice = ops.slice(i, i + FIRESTORE_BATCH_LIMIT);
    slice.forEach((op) => op(batch));
    await batch.commit();
  }
}

// ---------- Pipeline : collecte → Gemini (séquentiel) → Firestore ----------
async function runPipeline(date: string): Promise<Article[]> {
  const raw = await collectArticles();
  if (raw.length === 0) {
    throw new Error(
      "Aucun article collecté : tous les flux RSS ont échoué ou sont vides"
    );
  }

  // seen_urls par domaine + url
  const seenKeys = raw.map((a) => `${a.domain}:${a.url}`);
  const seenRefs = seenKeys.map((k) =>
    db.collection("seen_urls").doc(idFromKey(k))
  );
  const snaps = seenRefs.length ? await db.getAll(...seenRefs) : [];
  const fresh = raw.filter((_, i) => !snaps[i].exists);
  console.log(`${raw.length} collectés, ${fresh.length} nouveaux`);
  if (fresh.length === 0) return [];

  const ai = new GoogleGenAI({ apiKey: GEMINI_API_KEY });
  const okDomains = new Set<DomainId>();
  const articles: Article[] = [];

  // Appels séquentiels par domaine : un domaine en échec ne bloque pas les autres
  for (const domain of DOMAIN_IDS) {
    try {
      const items = await summarizeDomain(ai, domain, fresh);
      okDomains.add(domain);
      articles.push(...items);
      console.log(`[${domain}] ${items.length} article(s) retenu(s)`);
    } catch (e) {
      console.error(`Gemini en échec pour ${domain}:`, e);
    }
  }

  if (okDomains.size === 0) {
    throw new Error(
      "Gemini a échoué pour tous les domaines (voir les erreurs ci-dessus)"
    );
  }

  const ops: BatchWriteOp[] = [];
  for (const a of articles) {
    a.id = idFromKey(`${a.domain}:${a.source_url}`);
    const ref = db.collection("articles").doc(a.id);
    ops.push((b) => b.set(ref, { ...a, date }, { merge: true }));
  }

  const expireAt = new Date(Date.now() + 3 * 24 * 3600 * 1000);
  for (const a of fresh) {
    if (!okDomains.has(a.domain)) continue;
    const ref = db.collection("seen_urls").doc(idFromKey(`${a.domain}:${a.url}`));
    ops.push((b) => b.set(ref, { expireAt }));
  }

  await commitInBatches(ops);
  console.log(
    `${articles.length} articles écrits en Firestore (${ops.length} opérations, lots <= ${FIRESTORE_BATCH_LIMIT})`
  );

  return articles;
}

async function cleanupCollection(name: string) {
  const old = await db
    .collection(name)
    .where("expireAt", "<", new Date())
    .limit(FIRESTORE_BATCH_LIMIT)
    .get();
  if (old.empty) return;
  const batch = db.batch();
  old.docs.forEach((d) => batch.delete(d.ref));
  await batch.commit();
  console.log(`${old.size} anciennes entrées ${name} supprimées`);
}

async function cleanupExpired() {
  await cleanupCollection("seen_urls");
  await cleanupCollection("sent_alerts");
}

// ---------- Notifications ----------
async function sendAlerts(articles: Article[]) {
  const candidates = articles.filter(
    (a) => a.importance >= BREAKING_MIN_IMPORTANCE
  );
  if (candidates.length === 0) return;

  // Vérification anti-doublon persistée par article
  const alertRefs = candidates.map((a) =>
    db.collection("sent_alerts").doc(a.id)
  );
  const snaps = await db.getAll(...alertRefs);
  const unsent = candidates.filter((_, i) => !snaps[i].exists);
  if (unsent.length === 0) return;

  const byDomain = new Map<DomainId, Article[]>();
  for (const a of unsent) {
    const list = byDomain.get(a.domain) ?? [];
    list.push(a);
    byDomain.set(a.domain, list);
  }

  const ops: BatchWriteOp[] = [];
  const expireAt = new Date(Date.now() + 7 * 24 * 3600 * 1000);
  let sentCount = 0;

  for (const [domain, list] of byDomain.entries()) {
    list.sort((a, b) => b.importance - a.importance);
    const toSend = list.slice(0, MAX_ALERTS_PER_DOMAIN_PER_RUN);
    for (const a of toSend) {
      await getMessaging().send({
        topic: `campus_${domain}_alerts`,
        notification: {
          title: `🚨 ${DOMAINS[domain].name} · Info importante`,
          body: a.title,
        },
        data: { articleId: a.id, domain },
      });
      const ref = db.collection("sent_alerts").doc(a.id);
      ops.push((b) => b.set(ref, { sentAt: new Date().toISOString(), expireAt }));
      sentCount++;
    }
  }

  if (ops.length > 0) {
    await commitInBatches(ops);
  }
  console.log(`${sentCount} alerte(s) importante(s) envoyée(s)`);
}

async function sendDigestsForDate(date: string): Promise<void> {
  const since = new Date(Date.now() - 24 * 3600 * 1000).toISOString();

  for (const domain of DOMAIN_IDS) {
    try {
      const stateRef = db.collection("digest_state").doc(domain);
      const stateSnap = await stateRef.get();
      if (!FORCE_DIGEST && stateSnap.data()?.lastSentDate === date) {
        continue;
      }

      const snap = await db
        .collection("articles")
        .where("domain", "==", domain)
        .where("published_at", ">=", since)
        .orderBy("published_at", "desc")
        .limit(50)
        .get();

      const list = snap.docs.map((d) => d.data() as Article);
      if (list.length === 0) {
        console.warn(`[${domain}] Digest non envoyé : aucun article récent`);
        continue;
      }

      const ranked = [...list].sort((a, b) => b.importance - a.importance);
      const top = ranked[0];

      await getMessaging().send({
        topic: `campus_${domain}_digest`,
        notification: {
          title: `⚡ ${DOMAINS[domain].name} · L'essentiel du jour`,
          body: top.title,
        },
        data: { articleId: top.id, domain },
      });

      await stateRef.set(
        { lastSentDate: date, sentAt: new Date().toISOString() },
        { merge: true }
      );
      console.log(`[${domain}] Digest envoyé pour ${date}`);
    } catch (e) {
      console.error(`[${domain}] Échec envoi digest :`, e);
    }
  }
}

// ---------- Main ----------
async function main() {
  const { hour, date } = banguiNow();
  console.log(`Exécution Veillo Campus (Bangui ${date}, heure=${hour})`);

  const articles = await runPipeline(date);
  await cleanupExpired();

  // Alertes importantes même pendant le run du digest, sans doublon
  await sendAlerts(articles);

  if (FORCE_DIGEST || hour === DIGEST_HOUR) {
    await sendDigestsForDate(date);
  }
}

const isDirectRun =
  process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href;
if (isDirectRun) {
  main().catch((err) => {
    console.error("Erreur fatale :", err);
    process.exitCode = 1;
  });
}
