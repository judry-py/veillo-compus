import { pathToFileURL } from "node:url";

// sources.ts — constantes des domaines + liste blanche des flux RSS (Veillo Campus)
// Lance `npx tsx sources.ts` pour tester tous les flux.

export type DomainId =
  | "info"
  | "gestion"
  | "finance"
  | "commerce"
  | "droit"
  | "sante";

export interface DomainConfig {
  id: DomainId;
  name: string;
  categories: readonly string[];
}

export const DOMAINS: Record<DomainId, DomainConfig> = {
  info: {
    id: "info",
    name: "Informatique",
    categories: ["IA", "Cyber", "Développement"],
  },
  gestion: {
    id: "gestion",
    name: "Gestion",
    categories: ["RH", "Management", "Projets"],
  },
  finance: {
    id: "finance",
    name: "Finance",
    categories: ["SYSCOHADA", "Banque", "BEAC/COBAC"],
  },
  commerce: {
    id: "commerce",
    name: "Commerce",
    categories: ["Marketing", "Commerce", "Transport"],
  },
  droit: {
    id: "droit",
    name: "Droit",
    categories: ["OHADA", "Public", "Privé"],
  },
  sante: {
    id: "sante",
    name: "Santé",
    categories: ["Santé publique", "Soins", "Prévention"],
  },
};

export const DOMAIN_IDS: DomainId[] = Object.keys(DOMAINS) as DomainId[];

export interface Source {
  id: string;
  name: string;
  url: string;
  domain: DomainId;
  tier: "official" | "press";
  lang: "fr";
}

export const SOURCES: Source[] = [
  // ---------- INFO (5-8 flux) ----------
  { id: "certfr-actu", name: "CERT-FR (actualités)", url: "https://www.cert.ssi.gouv.fr/feed/", domain: "info", tier: "official", lang: "fr" },
  { id: "certfr-alertes", name: "CERT-FR (alertes)", url: "https://www.cert.ssi.gouv.fr/alerte/feed/", domain: "info", tier: "official", lang: "fr" },
  { id: "developpez", name: "Developpez.com", url: "https://www.developpez.com/index/rss", domain: "info", tier: "press", lang: "fr" },
  { id: "korben", name: "Korben", url: "https://korben.info/feed", domain: "info", tier: "press", lang: "fr" },
  { id: "lemagit", name: "LeMagIT", url: "https://www.lemagit.fr/rss/ContentSyndication.xml", domain: "info", tier: "press", lang: "fr" },
  { id: "numerama", name: "Numerama", url: "https://www.numerama.com/feed/", domain: "info", tier: "press", lang: "fr" },
  { id: "digital-africa", name: "Digital Business Africa", url: "https://www.digitalbusiness.africa/feed/", domain: "info", tier: "press", lang: "fr" },
  { id: "lemonde-pixels", name: "Le Monde Pixels", url: "https://www.lemonde.fr/pixels/rss_full.xml", domain: "info", tier: "press", lang: "fr" },

  // ---------- GESTION (5-8 flux) ----------
  { id: "parlonsrh", name: "Parlons RH", url: "https://www.parlonsrh.com/feed/", domain: "gestion", tier: "press", lang: "fr" },
  { id: "jdn", name: "Journal du Net", url: "https://www.journaldunet.com/rss/", domain: "gestion", tier: "press", lang: "fr" },
  { id: "bdm", name: "Blog du Modérateur", url: "https://www.blogdumoderateur.com/feed/", domain: "gestion", tier: "press", lang: "fr" },
  { id: "ecofin-gestion", name: "Agence Ecofin", url: "https://www.agenceecofin.com/component/obrss/agence-ecofin-full", domain: "gestion", tier: "press", lang: "fr" },
  { id: "gabonreview-gestion", name: "Gabonreview", url: "https://www.gabonreview.com/feed/", domain: "gestion", tier: "press", lang: "fr" },
  { id: "rfi-afrique-gestion", name: "RFI Afrique", url: "https://www.rfi.fr/fr/afrique/rss", domain: "gestion", tier: "press", lang: "fr" },
  { id: "lemonde-eco-gestion", name: "Le Monde Économie", url: "https://www.lemonde.fr/economie/rss_full.xml", domain: "gestion", tier: "press", lang: "fr" },

  // ---------- FINANCE (5-8 flux) ----------
  { id: "financialafrik", name: "Financial Afrik", url: "https://www.financialafrik.com/feed/", domain: "finance", tier: "press", lang: "fr" },
  { id: "sikafinance", name: "Sika Finance", url: "https://www.sikafinance.com/rss/actualites_bourse_brvm", domain: "finance", tier: "press", lang: "fr" },
  { id: "ecofin-finance", name: "Agence Ecofin Finance", url: "https://www.agenceecofin.com/component/obrss/agence-ecofin-full", domain: "finance", tier: "press", lang: "fr" },
  { id: "lemonde-afrique-fin", name: "Le Monde Afrique", url: "https://www.lemonde.fr/afrique/rss_full.xml", domain: "finance", tier: "press", lang: "fr" },
  { id: "journalducameroun-fin", name: "Journal du Cameroun", url: "https://fr.journalducameroun.com/feed", domain: "finance", tier: "press", lang: "fr" },
  { id: "lemonde-eco-fin", name: "Le Monde Économie", url: "https://www.lemonde.fr/economie/rss_full.xml", domain: "finance", tier: "press", lang: "fr" },
  { id: "rfi-afrique-fin", name: "RFI Afrique", url: "https://www.rfi.fr/fr/afrique/rss", domain: "finance", tier: "press", lang: "fr" },

  // ---------- COMMERCE (5-8 flux) ----------
  { id: "emarketing", name: "E-marketing.fr", url: "https://www.e-marketing.fr/feed", domain: "commerce", tier: "press", lang: "fr" },
  { id: "ecofin-commerce", name: "Agence Ecofin Commerce", url: "https://www.agenceecofin.com/component/obrss/agence-ecofin-full", domain: "commerce", tier: "press", lang: "fr" },
  { id: "financialafrik-com", name: "Financial Afrik", url: "https://www.financialafrik.com/feed/", domain: "commerce", tier: "press", lang: "fr" },
  { id: "gabonreview-com", name: "Gabonreview", url: "https://www.gabonreview.com/feed/", domain: "commerce", tier: "press", lang: "fr" },
  { id: "rfi-afrique-com", name: "RFI Afrique", url: "https://www.rfi.fr/fr/afrique/rss", domain: "commerce", tier: "press", lang: "fr" },
  { id: "lemonde-eco-com", name: "Le Monde Économie", url: "https://www.lemonde.fr/economie/rss_full.xml", domain: "commerce", tier: "press", lang: "fr" },
  { id: "journalducameroun-com", name: "Journal du Cameroun", url: "https://fr.journalducameroun.com/feed", domain: "commerce", tier: "press", lang: "fr" },

  // ---------- DROIT (5-8 flux) ----------
  { id: "village-justice", name: "Village de la Justice", url: "https://www.village-justice.com/articles/spip.php?page=backend", domain: "droit", tier: "press", lang: "fr" },
  { id: "senat-rapports", name: "Sénat (rapports)", url: "https://www.senat.fr/rss/rapports.rss", domain: "droit", tier: "official", lang: "fr" },
  { id: "lemonde-afrique-droit", name: "Le Monde Afrique", url: "https://www.lemonde.fr/afrique/rss_full.xml", domain: "droit", tier: "press", lang: "fr" },
  { id: "senat-textes", name: "Sénat (projets de loi)", url: "https://www.senat.fr/rss/textes.rss", domain: "droit", tier: "official", lang: "fr" },
  { id: "conseil-etat-actu", name: "Conseil d'État (actualités)", url: "https://www.conseil-etat.fr/outils/flux-rss/actualites-rss", domain: "droit", tier: "official", lang: "fr" },
  { id: "conseil-etat-jp", name: "Conseil d'État (jurisprudence)", url: "https://www.conseil-etat.fr/outils/flux-rss/analyses-de-jurisprudence-rss", domain: "droit", tier: "official", lang: "fr" },
  { id: "rfi-afrique-droit", name: "RFI Afrique", url: "https://www.rfi.fr/fr/afrique/rss", domain: "droit", tier: "press", lang: "fr" },

  // ---------- SANTE (5-8 flux) ----------
  { id: "inserm-actu", name: "Inserm (actualités)", url: "https://www.inserm.fr/actualite/feed/", domain: "sante", tier: "official", lang: "fr" },
  { id: "inserm-dossier", name: "Inserm (dossiers)", url: "https://www.inserm.fr/dossier/feed/", domain: "sante", tier: "official", lang: "fr" },
  { id: "futura-sante", name: "Futura Santé", url: "https://www.futura-sciences.com/rss/sante/actualites.xml", domain: "sante", tier: "press", lang: "fr" },
  { id: "sciences-avenir-sante", name: "Sciences et Avenir Santé", url: "https://www.sciencesetavenir.fr/sante/rss.xml", domain: "sante", tier: "press", lang: "fr" },
  { id: "rfi-sante", name: "RFI Priorité Santé", url: "https://www.rfi.fr/fr/podcasts/priorit%C3%A9-sant%C3%A9/podcast", domain: "sante", tier: "press", lang: "fr" },
  { id: "lemonde-sante", name: "Le Monde Santé", url: "https://www.lemonde.fr/sante/rss_full.xml", domain: "sante", tier: "press", lang: "fr" },
  { id: "rfi-afrique-sante", name: "RFI Afrique", url: "https://www.rfi.fr/fr/afrique/rss", domain: "sante", tier: "press", lang: "fr" },
];

// ---------- Vérification des flux ----------
export async function checkFeeds(): Promise<void> {
  const results = await Promise.all(
    SOURCES.map(async (s) => {
      try {
        const res = await fetch(s.url, {
          headers: { "User-Agent": "VeilloCampusBot/1.0" },
          signal: AbortSignal.timeout(20000),
        });
        const body = await res.text();
        const isFeed = /<(rss|feed|rdf:RDF)[\s>]/i.test(body);
        return `${res.ok && isFeed ? "OK  " : "FAIL"} [${res.status}] (${s.domain}) ${s.id} -> ${s.url}`;
      } catch (e) {
        return `FAIL [err] (${s.domain}) ${s.id} -> ${(e as Error).message}`;
      }
    })
  );
  results.forEach((result) => console.log(result));
}

const isDirectRun =
  process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href;
if (isDirectRun) {
  try {
    await checkFeeds();
  } catch (error: unknown) {
    console.error("Échec de la vérification des flux:", error);
    process.exitCode = 1;
  }
}
