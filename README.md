# Veillo Campus

Application Flutter & Node.js/TypeScript de veille informationnelle pour les étudiants en Centrafrique (fuseau `Africa/Bangui`).

## Architecture

- `lib/` : application Flutter (`com.judry.veillocampus`)
  - `core/constants/filieres.dart` : fichier unique des 6 domaines, 10 filières et catégories
  - `core/state/student_controller.dart` : authentification `FirebaseAuth`, profil `users/{uid}`, règle de changement de filière
  - `core/notifications/notification_service.dart` : canal `campus_news`, topics `campus_{domain}_digest` et `campus_{domain}_alerts` avec file de reprise hors ligne
  - `features/` : écrans Auth, Choix/Confirmation de filière, Accueil, Détail, Explorer, Favoris (hors ligne), Profil
- `sources.ts`, `collector.ts`, `summarizer.ts`, `run.ts` : backend Node.js/TypeScript
- `firestore.rules` & `firestore.indexes.json` : sécurité et index composite (`domain` + `published_at` DESC)
- `.github/workflows/news.yml` : crons `23 */6 * * *` et `7 7 * * *` (08h07 Bangui) + `workflow_dispatch`

## Domaines et filières

| Domaine | Filières | Catégories |
|---|---|---|
| `info` | Informatique de gestion | IA, Cyber, Développement |
| `gestion` | GRH ; Science de gestion ; Gestion des projets | RH, Management, Projets |
| `finance` | Comptabilité gestion ; Banque finance | SYSCOHADA, Banque, BEAC/COBAC |
| `commerce` | Marketing et commerce international ; Logistique transport | Marketing, Commerce, Transport |
| `droit` | Droit (public et privé) | OHADA, Public, Privé |
| `sante` | LSI (sciences infirmières) | Santé publique, Soins, Prévention |

## Installation & Déploiement

### 1. Firebase (projet `veillo-compus`)
1. Activer **Authentication** (E-mail / Mot de passe), **Cloud Firestore** et **Cloud Messaging (FCM)**.
2. Générer la config FlutterFire :
   ```bash
   flutterfire configure --project=veillo-compus
   ```
3. Déployer les règles et l'index Firestore :
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes --project=veillo-compus
   ```
4. Créer le document `config/app` dans Firestore avec `{ "filiereChangeDays": 60 }`.

### 2. Backend & GitHub Actions
1. `npm install`
2. Tester les flux RSS : `npx tsx sources.ts`
3. Dans les secrets GitHub (`Settings -> Secrets and variables -> Actions`), configurer :
   - `FIREBASE_SERVICE_ACCOUNT` (JSON du compte de service de `veillo-compus`)
   - `GEMINI_API_KEY` (nouvelle clé API Gemini)

### 3. Build APK Release & Sauvegarde de la clé
1. Le keystore `android/app/veillo-campus-release.jks` et `android/key.properties` sont exclus de Git (`.gitignore`).
2. **Sauvegarde obligatoire** : copier `veillo-campus-release.jks`, `key.properties` et les mots de passe dans un gestionnaire de secrets / coffre chiffré hors du dépôt (perdre cette clé empêche toute mise à jour de l'APK sur les appareils).
3. Construire l'APK universel :
   ```bash
   flutter build apk --release
   ```

## Cahier de recette

| Cas | Procédure | Résultat attendu |
|---|---|---|
| Inscription | Saisir nom, e-mail, mot de passe puis choisir une filière | Compte Auth + `users/{uid}` créé (`lastFiliereChangeAt: null`), arrivée sur Accueil |
| Reconnexion | Fermer et rouvrir l'app, ou se déconnecter puis se reconnecter | Session persistante ; un compte sans profil revient au choix de filière |
| Isolation par domaine | Se connecter avec deux comptes de domaines différents (ex. `info` vs `droit`) | Chaque compte ne reçoit que les articles et catégories de son domaine |
| Changement de filière | Profil → Changer de filière → Confirmer | Écran de confirmation exact, `lastFiliereChangeAt = serverTimestamp`, rafraîchissement du fil |
| Refus pendant le délai | Tenter un 2e changement avant `config/app.filiereChangeDays` | Bouton désactivé avec date du prochain changement + refus Firestore (`permission-denied`) |
| Notifications | Tester avant/après changement de filière et via les interrupteurs | Abonnement basculé sur `campus_{nouveauDomaine}_*`, toucher la notif ouvre l'article, 0 notif après déconnexion |
| Favoris hors ligne | Ajouter un article aux favoris, couper le réseau, ouvrir Favoris | L'article reste consultable intégralement hors ligne |
| Suppression du compte | Profil → Supprimer mon compte (+ mot de passe) | `users/{uid}` et compte Auth supprimés, retour à l'écran de connexion |
