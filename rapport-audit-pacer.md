# Rapport d'audit de sécurité : application Pacer

**Cible :** https://pacer.varro.be
**Date :** 26 novembre 2026
**Type de test :** boîte grise, autorisé, non destructif, compte unique (compte A)
**Référentiels :** OWASP WASVS 4.0, OWASP Top 10 2021, OWASP API Security Top 10 2023, CWE
**Journal d'exécution :** `pentest-log.md` (199 commandes horodatées)

---

## 1. Synthèse

### 1.1 Conclusion générale

L'application Pacer a un **niveau de sécurité globalement bon** pour une application de cette taille. **Aucune vulnérabilité critique ni élevée** n'a été identifiée.

Tous les contrôles d'autorisation testables avec un seul compte sont corrects côté serveur :
- authentification exigée sur toutes les routes de l'API ;
- accès aux objets limité au propriétaire de la session ;
- validation stricte des entrées ;
- protection anti-CSRF ;
- cookie de session correctement configuré ;
- jetons API soumis à des permissions (scopes) réellement appliquées.

Les écarts relevés relèvent du **durcissement en profondeur** : en-tête HSTS absent, politique CSP permissive, énumération de comptes à l'inscription, protection anti-force-brute non vérifiable, et absence de gestion du mot de passe (changement et réinitialisation).

### 1.2 Tableau de bord des constats

| Réf. | Constat | Sévérité | CVSS 3.1 (indicatif) | OWASP / CWE |
|---|---|---|---|---|
| F1 | En-tête `Strict-Transport-Security` absent | **Moyenne** | 5.9 | A05 · CWE-319 / CWE-523 |
| F2 | Énumération des comptes via l'inscription | **Faible** | 5.3 → ajusté 3.7 | A07 · CWE-204 |
| F3 | Limitation des tentatives de connexion non observable | **Faible (à confirmer)** | jusqu'à 7.5 si absente | A07 · CWE-307 |
| F4 | CSP autorisant `'unsafe-inline'` pour les scripts | **Faible** | 3.1 | A05 · CWE-1021 / CWE-79 (défense en profondeur) |
| F5 | Pas de réinitialisation ni de changement de mot de passe | **Faible** | n/a (fonctionnel) | A07 · CWE-620 / CWE-640 |
| F6 | Vérifications de mot de passe secondaires possiblement non limitées | **Faible (à confirmer)** | 4.2 | A07 · CWE-307 |
| F7 | Traitement incohérent des champs inconnus (`PUT /api/workouts/:id`) | Information | n/a | API3:2023 · CWE-915 (potentiel) |
| F8 | `tools/list` MCP ignore les scopes du jeton | Information | n/a | API5:2023 |
| F9 | Script Cloudflare Web Analytics bloqué par la CSP | Information | n/a | n/a |

**Répartition :** 0 critique · 0 élevée · 1 moyenne · 5 faibles · 3 informatives.

---

## 2. Périmètre, règles et méthodologie

### 2.1 Périmètre

- **Dans le périmètre :** `pacer.varro.be` (front-end, API `/api/*`, serveur MCP `/mcp`).
- **Hors périmètre :** les services tiers appelés par le backend (OpenRouter, Anthropic, Strava, Whoop, iCloud CalDAV, Cloudflare), et les données de tout autre utilisateur.

### 2.2 Règles d'engagement respectées

| Règle | Application |
|---|---|
| Non destructif | Aucune suppression ; les modifications faites sur le compte A ont été restaurées ou révoquées |
| Débit ≤ 2 req/s | Délai de 0,6 s entre chaque requête, appliqué par un script dédié |
| ≤ 5 tentatives de connexion | 5 utilisées : 1 valide, 2 avec mauvais mot de passe sur A, 1 avec un e-mail inexistant, 1 avec le mot de passe correct pour la création de jetons |
| Pas de déni de service | Aucun test de charge, de bombe XML (« billion laughs ») ni de requête volumineuse non bornée |
| Secrets jamais journalisés | Mot de passe lu depuis un fichier temporaire (supprimé) ; jeton capturé une fois dans la réponse puis caviardé ; e-mail anonymisé dans le journal publié |

### 2.3 Méthodologie

1. **Reconnaissance :** récupération des 8 bundles JS, recherche des source maps, extraction des routes, des clés et des secrets, identification de l'architecture.
2. **Couche HTTP :** en-têtes de sécurité, CORS, cookies, TLS, fichiers exposés.
3. **Authentification :** connexion, inscription, déconnexion, stockage de la session, énumération, limitation de débit.
4. **Contrôle d'accès :** chaque route avec et sans session, jetons forgés ou révoqués, identifiants étrangers (UUID aléatoires), affectation de masse.
5. **Entrées :** injection SQL, XXE, CSV, XSS stockée (vérifiée dans un vrai navigateur Chromium), traversée de chemin, limites de taille.
6. **IA et intégrations tierces :** exposition des clés, autorisation côté serveur, liste blanche de modèles, quotas.

### 2.4 Limites du test

- **Un seul compte :** l'IDOR inter-comptes n'a pu être testé qu'avec des identifiants aléatoires (voir §6).
- **Proxy d'egress :** l'environnement de test passe par un proxy qui intercepte le TLS. Les mesures TLS reflètent donc le proxy, pas Cloudflare, et le HTTP en clair n'est pas joignable.
- **Plafond de 5 connexions :** il empêche de conclure sur la présence d'une limitation anti-force-brute.

---

## 3. Reconnaissance et architecture

### 3.1 Pile technique identifiée

| Composant | Constat |
|---|---|
| Front-end | **vinext** (framework RSC compatible Next.js) avec rendu côté client ; les données sont chargées après connexion |
| Hébergement | **Cloudflare Workers**, derrière le proxy Cloudflare (`server: cloudflare`, `cf-ray`) |
| Backend | **API JSON maison, même origine**, sous `/api/*` : **54 routes** extraites des bundles |
| Base de données | Pas de BaaS (ni Supabase ni Firebase) ; schéma relationnel déduit de l'export (≈ 45 tables : `workouts`, `goals`, `ai_interactions`, `audit_events`…) |
| Authentification | E-mail et mot de passe (12 caractères minimum), puis cookie de session opaque `__Host-pacer` |
| Accès programmatique | Serveur **MCP** sur `/mcp` (Streamable HTTP) et jetons personnels `pcr_…` (68 caractères, 90 jours) |
| Scopes de jetons | `read`, `recommend`, `import:draft`, `health:sync`, `plan:read` |
| Tiers côté serveur | OpenRouter (IA partagée, modèle DeepSeek), Anthropic (clé personnelle facultative), Strava, Whoop, iCloud CalDAV |
| Validation | **Zod** (messages d'erreur caractéristiques : `Unrecognized key`, `Invalid option`…) |

### 3.2 Exposition côté client

| Contrôle | Résultat |
|---|---|
| Secrets dans les bundles (clés API, JWT, `sk-…`, `AIza…`, `pk_…`, `whsec_…`, variables d'environnement) | **Aucun** |
| Source maps (`*.js.map`) | **404** sur les 8 chunks |
| `process.env` / `import.meta.env` intégrés au code | **Aucun** |
| `robots.txt` | Version Cloudflare par défaut ; balise `noindex, nofollow` sur la page |

### 3.3 Cartographie des routes (extrait)

- **Authentification :** `/api/auth/login`, `/api/auth/signup`, `/api/auth/logout`, `/api/session`, `/api/account` (DELETE)
- **Données sportives :** `/api/workouts[/:id[/details]]`, `/api/goals[/:id]`, `/api/plan`, `/api/training-sessions`, `/api/readiness`, `/api/health-metrics`, `/api/gear`
- **Import / export :** `/api/imports`, `/api/export`, `/api/analytics[/export]?days=`
- **IA :** `/api/ai-key`, `/api/ai/status`, `/api/ai/extract`, `/api/coach/{chat,brief,weekly,adjust,season,reviews/:id,settings}`
- **Intégrations :** `/api/integrations`, `/api/calendar/{connect,disconnect,refresh,settings,status,sync}`
- **Jetons :** `/api/tokens[/:id]`, serveur `/mcp`

---

## 4. Constats détaillés

### F1 — Absence de l'en-tête HSTS

| | |
|---|---|
| **Sévérité** | Moyenne |
| **CVSS 3.1** | 5.9 (AV:A/AC:H/PR:N/UI:R/S:U/C:H/I:H/A:N, ajusté au contexte) |
| **Référence** | OWASP A05:2021 (mauvaise configuration de sécurité) · CWE-319 · CWE-523 |
| **Composant** | Toutes les réponses de `pacer.varro.be` |

**Description.** Les réponses portent un ensemble solide d'en-têtes de sécurité, mais pas `Strict-Transport-Security`.

**Preuve.** En-têtes reçus sur `GET /` (extrait) :
```
content-security-policy: default-src 'self'; script-src 'self' 'unsafe-inline'; ...
x-frame-options: DENY
x-content-type-options: nosniff
referrer-policy: strict-origin-when-cross-origin
permissions-policy: camera=(), microphone=(), geolocation=(self)
(aucun strict-transport-security)
```

**Scénario d'attaque.**
1. Un utilisateur tape `pacer.varro.be` dans un navigateur sur un Wi-Fi public.
2. Le navigateur tente d'abord `http://`.
3. Un attaquant sur le même réseau intercepte la requête et fait tomber le TLS (attaque de type sslstrip).
4. Il sert la page de connexion en clair, puis récupère l'e-mail et le mot de passe saisis.

Le préfixe `__Host-` et l'attribut `Secure` protègent le cookie une fois qu'il est posé, mais pas le formulaire servi lors de la première visite rétrogradée.

**Impact.** Vol des identifiants, puis prise de contrôle du compte et accès à des données de santé (fréquence cardiaque, douleurs, sommeil, fatigue, GPS des sorties).

**Recommandation.**
- Cloudflare → SSL/TLS → Edge Certificates :
  - activer **HSTS** avec `max-age=31536000; includeSubDomains` ;
  - activer **Always Use HTTPS** ;
  - fixer **Minimum TLS Version = 1.2**.
- Ensuite, une fois tous les sous-domaines de `varro.be` en HTTPS : ajouter `preload` et soumettre le domaine sur hstspreload.org.

**Effort :** très faible (5 minutes). **Priorité :** 1.

---

### F2 — Énumération des comptes via l'inscription

| | |
|---|---|
| **Sévérité** | Faible |
| **Référence** | OWASP A07:2021 (échecs d'identification et d'authentification) · CWE-204 (écart de réponse observable) |
| **Composant** | `POST /api/auth/signup` |

**Description.** La connexion ne permet pas de savoir si un compte existe : le message est générique et le temps de réponse comparable. L'inscription, en revanche, répond différemment selon que l'adresse est déjà enregistrée ou non.

**Preuve.**

| Requête | Statut | Réponse | Temps |
|---|---|---|---|
| Login, e-mail existant, mauvais mot de passe | 401 | `Adresse ou mot de passe incorrect.` | 0,90–1,19 s |
| Login, e-mail inexistant | 401 | `Adresse ou mot de passe incorrect.` | 0,84 s |
| **Signup, e-mail existant** | **400** | **`Impossible de créer ce compte. Utilisez la connexion si vous possédez déjà un compte.`** | 0,89 s |
| Signup, nouvel e-mail (comportement attendu d'après le code client) | 200 | `{"confirmationRequired": true}` | n/a |

**Impact.**
- Un attaquant peut vérifier, pour une liste d'adresses, lesquelles ont un compte Pacer.
- Cela facilite le phishing ciblé et le credential stuffing.
- Cela révèle aussi l'usage d'une application de santé, ce qui est sensible au regard du RGPD (art. 9, données concernant la santé).

**Recommandation.**
- Renvoyer **toujours** `200 {"confirmationRequired": true}`.
- Si l'adresse existe déjà, envoyer un e-mail à son titulaire : « Une inscription a été tentée avec votre adresse. Si c'était vous, connectez-vous. »
- Limiter le débit de `signup` par adresse IP.

**Effort :** faible. **Priorité :** 4.

---

### F3 — Limitation des tentatives de connexion non observable

| | |
|---|---|
| **Sévérité** | Faible (à confirmer ; deviendrait **Élevée** si elle est absente) |
| **Référence** | OWASP A07:2021 · CWE-307 (restriction insuffisante des tentatives d'authentification) · OWASP ASVS V2.2.1 |
| **Composant** | `POST /api/auth/login` |

**Description.** Trois échecs consécutifs sur le compte A n'ont produit :
- aucun statut `429` ;
- aucun en-tête `Retry-After`, `RateLimit-*` ou `X-RateLimit-*` ;
- aucun CAPTCHA ou Turnstile ;
- aucun allongement du délai de réponse.

Avec le plafond de 5 tentatives, on ne peut **ni confirmer ni infirmer** la présence d'un verrouillage déclenché plus tard (par exemple à 5 ou 10 échecs).

**Impact potentiel.** Sans limitation, un attaquant peut tester des mots de passe en masse (credential stuffing à partir de fuites publiques). Le minimum de 12 caractères réduit le risque face à la force brute pure, mais pas face à la réutilisation de mots de passe déjà fuités.

**Recommandation.**
1. **Vérifier dans le code** s'il existe un compteur d'échecs.
2. S'il n'y en a pas :
   - compteur par compte : par exemple 5 échecs par 15 minutes, puis un délai exponentiel ;
   - compteur par IP : par exemple 20 échecs par 15 minutes ;
   - stockage : Durable Object ou KV Cloudflare, ou à défaut une règle **WAF Rate Limiting** sur `POST /api/auth/login` comme rustine immédiate ;
   - réponse `429` avec `Retry-After` ;
   - Cloudflare Turnstile après 3 échecs.
3. Notifier l'utilisateur par e-mail en cas de rafale d'échecs.

**Effort :** moyen. **Priorité :** 2.

---

### F4 — Politique CSP autorisant `'unsafe-inline'`

| | |
|---|---|
| **Sévérité** | Faible |
| **Référence** | OWASP A05:2021 · CWE-1021 · OWASP ASVS V14.4.3 |
| **Composant** | En-tête `Content-Security-Policy` |

**Preuve.**
```
script-src 'self' 'unsafe-inline'
```
Il n'y a pas non plus de directive `object-src`, qui retombe sur `default-src 'self'` ; c'est acceptable, mais `'none'` est préférable.

**Description.** Aucune XSS n'a été trouvée (§5), mais si un défaut d'échappement apparaît plus tard, `'unsafe-inline'` laissera s'exécuter les scripts injectés en ligne et les URL `javascript:`. La CSP ne joue alors plus son rôle de seconde barrière.

**Impact.** Pas d'impact direct aujourd'hui ; c'est une perte de défense en profondeur. Une future XSS permettrait d'agir au nom de la victime : lecture de ses données de santé, création d'un jeton API, suppression de données. Le cookie `HttpOnly` resterait toutefois inaccessible.

**Recommandation.**
- Remplacer `'unsafe-inline'` par des **nonces générés à chaque réponse** :
  `script-src 'self' 'nonce-<aléatoire>' 'strict-dynamic'`
  - Les scripts inline du framework (script de thème et `self[Symbol.for("vinext.navigationRuntime")]…`) doivent recevoir l'attribut `nonce`.
  - À défaut, des **hashes SHA-256** fonctionnent pour le script de thème, qui est statique.
- Ajouter `object-src 'none'`.
- Déployer d'abord en `Content-Security-Policy-Report-Only` pour valider.

**Effort :** moyen (dépend du support des nonces par vinext). **Priorité :** 5.

---

### F5 — Pas de réinitialisation ni de changement de mot de passe

| | |
|---|---|
| **Sévérité** | Faible |
| **Référence** | OWASP A07:2021 · CWE-620 (changement de mot de passe non vérifié) · CWE-640 · OWASP ASVS V2.5 |
| **Composant** | Fonctionnalité absente |

**Preuve.** Les bundles ne contiennent que les routes `/api/auth/login`, `/api/auth/signup`, `/api/auth/logout` et `DELETE /api/account`. Aucune route ni interface « mot de passe oublié », « réinitialiser » ou « changer le mot de passe » n'existe ; la recherche des termes `reset`, `forgot`, `oubli` et `réinitialis` ne donne rien.

**Impact.**
- Un utilisateur qui pense son mot de passe compromis **ne peut pas le changer** ; sa seule option est de supprimer son compte et ses données.
- Un utilisateur qui oublie son mot de passe perd l'accès à ses données.

**Recommandation.**
- **Changement de mot de passe (utilisateur connecté) :**
  - exiger le mot de passe actuel ;
  - appliquer la même politique que l'inscription (12 caractères minimum ; idéalement une vérification contre Have I Been Pwned avec k-anonymat) ;
  - **révoquer toutes les autres sessions et tous les jetons API** ;
  - notifier l'utilisateur par e-mail.
- **Réinitialisation :**
  - jeton à usage unique d'au moins 128 bits, stocké **haché**, valable 30 minutes au plus ;
  - réponse générique qui ne révèle pas si le compte existe ;
  - limitation de débit par e-mail et par IP ;
  - révocation des sessions après réinitialisation.

**Effort :** moyen. **Priorité :** 3.

---

### F6 — Vérifications de mot de passe secondaires possiblement non limitées

| | |
|---|---|
| **Sévérité** | Faible (à confirmer) |
| **Référence** | CWE-307 · OWASP ASVS V2.2.1 |
| **Composant** | `POST /api/tokens` et `DELETE /api/account` (champ `password` dans le corps de la requête) |

**Description.** Ces deux actions sensibles redemandent le mot de passe, ce qui est une bonne pratique. Cependant, si ces vérifications n'utilisent pas le même compteur d'échecs que la connexion, elles forment un **oracle de mot de passe hors limitation**.

**Scénario.** Quelqu'un dispose d'une session volée (appareil partagé resté connecté, ou vol de cookie) et devine le mot de passe sans déclencher la protection du login. Il peut ensuite le réutiliser sur d'autres services, ou s'en servir pour créer un jeton API persistant de 90 jours.

**Non testé :** des mauvais mots de passe envoyés à ces routes constitueraient une tentative de devinette, ce qui sort des règles d'engagement.

**Recommandation.** Centraliser la vérification dans une seule fonction `verifyPassword(userId, pwd)` qui alimente le **même compteur d'échecs** que le login, avec verrouillage commun.

**Effort :** faible. **Priorité :** 2 (à traiter avec F3).

---

### F7 — Traitement incohérent des champs inconnus

| | |
|---|---|
| **Sévérité** | Information |
| **Référence** | OWASP API3:2023 (autorisation au niveau des propriétés) · CWE-915 (potentiel) |

**Preuve.**

| Requête | Réponse | Effet |
|---|---|---|
| `PATCH /api/goals/:id` avec `{"user_id":"0000…"}` | `400 Unrecognized key: "user_id"` | Schéma strict ✅ |
| `PUT /api/workouts/:id` avec `{…, "user_id":"0000…"}` | `200 {"ok":true}` | Champ **ignoré** silencieusement : la séance appartient toujours au compte A (vérifié, version 2 → 3) |
| `POST /api/tokens` avec `expiresAt: 2099` et `user_id` | `201` | Champs ignorés : l'expiration à 90 jours est imposée côté serveur ✅ |

**Impact.** Aucun aujourd'hui. Le risque est pour la maintenance : une refonte qui ferait `db.update({...body})` transformerait ce comportement permissif en **affectation de masse** (prise de propriété d'objets, élévation de privilèges).

**Recommandation.**
- Appliquer `.strict()` sur **tous** les schémas Zod des requêtes.
- Continuer à dériver `user_id` exclusivement de la session.
- Ajouter un test automatisé par route qui vérifie qu'un champ inconnu renvoie 400.

---

### F8 — `tools/list` MCP ne filtre pas selon les scopes

| | |
|---|---|
| **Sévérité** | Information |
| **Référence** | OWASP API5:2023 (autorisation au niveau des fonctions) : simple exposition, pas de contournement |

**Preuve.**
- Un jeton limité au scope `read` liste les 6 outils, dont `recommend_workout` et `submit_workout_draft`.
- Leur appel renvoie bien `403 "Permission insuffisante."`. **L'application des scopes est donc correcte** ; seul l'affichage est trop large.

**Recommandation.** Filtrer `tools/list` selon les scopes du jeton, pour que les assistants IA ne proposent pas des actions vouées à l'échec.

---

### F9 — Script Cloudflare Web Analytics bloqué par la CSP

| | |
|---|---|
| **Sévérité** | Information |

**Preuve.** Console Chromium :
```
Loading the script 'https://static.cloudflareinsights.com/beacon.min.js/…' violates CSP directive script-src
```

**Recommandation.** Pour une application traitant des données de santé, **désactiver** l'injection automatique de Web Analytics dans Cloudflare plutôt que d'élargir la CSP. Sinon, autoriser `static.cloudflareinsights.com` dans `script-src` et `cloudflareinsights.com` dans `connect-src`.

---

## 5. Contrôles conformes (sans constat)

### 5.1 Couche HTTP

| Contrôle | Méthode | Résultat |
|---|---|---|
| En-têtes de sécurité | `GET /` et `/api/*` | ✅ CSP, `X-Frame-Options: DENY`, `frame-ancestors 'none'`, `nosniff`, `Referrer-Policy`, `Permissions-Policy`, `Cache-Control: no-store` sur l'API (HSTS manquant → F1) |
| CORS | Preflight `OPTIONS` et `GET` avec `Origin: https://evil.example` sur `/api/profile`, `/api/session` et `/mcp` | ✅ Aucun en-tête `Access-Control-Allow-*` renvoyé |
| Fichiers sensibles | `.env`, `.env.local`, `.git/config`, `.git/HEAD`, `wrangler.toml/.jsonc`, `package.json`, `backup.zip`, `db.sqlite`, `.DS_Store`, traversée `/_next/static/chunks/../../../` | ✅ Tous en 404 |
| Routes inconnues de l'API | `/api/health`, `/api/admin` | ✅ 401 : l'authentification est vérifiée **avant** le routage, sans indiquer quelles routes existent |

### 5.2 Session et cookie

| Attribut | Valeur | Évaluation |
|---|---|---|
| Nom | `__Host-pacer` | ✅ Le préfixe `__Host-` impose Secure, Path=/ et l'absence de Domain (pas de fixation via un sous-domaine) |
| `Secure` / `HttpOnly` | Oui / Oui | ✅ |
| `SameSite` | Lax | ✅ |
| Valeur | Opaque, 64 caractères | ✅ Pas un JWT décodable |
| Durée | 7 jours (Max-Age 604800) | ✅ Acceptable (voir recommandation sur l'inactivité, §7) |
| Émission | Nouvelle valeur à chaque connexion | ✅ |
| Déconnexion | Cookie effacé (`Max-Age=0`), **et l'ancien cookie rejoué donne 401** | ✅ Invalidation côté serveur |
| Cookie forgé | 64 zéros | ✅ 401 |

### 5.3 Protection CSRF

| Requête | Résultat |
|---|---|
| `PATCH /api/goals/:id` avec `Origin: https://evil.example` | ✅ `403 "Origine de la requête refusée."` |
| Même requête sans en-tête Origin, en `Content-Type: text/plain` | ✅ 403 |

La vérification d'Origin, combinée à `SameSite=Lax` et au JSON obligatoire, donne une protection solide.

### 5.4 Authentification et contrôle d'accès

| Contrôle | Résultat |
|---|---|
| 33 routes GET sans session | ✅ 401 partout |
| Jeton Bearer envoyé sur l'API à cookie | ✅ 401 (les deux mécanismes d'authentification sont bien séparés) |
| `/mcp` sans jeton, avec un jeton invalide, avec un JWT `alg:none`, ou avec le cookie de session seul | ✅ 401 dans tous les cas |
| Jeton révoqué | ✅ Rejeté immédiatement (401) |
| UUID aléatoires en GET/PATCH/PUT/DELETE sur goals, workouts, tokens, coach/reviews, activity-analysis, et sur l'outil MCP `get_workout_details` | ✅ 404 « introuvable », aucune donnée renvoyée |
| `GET /api/workouts/<n'importe quoi>` (y compris `1`, `../profile`, `' OR 1=1--`) | ✅ Le paramètre est ignoré ; la route renvoie uniquement la liste de l'appelant |
| Format des identifiants | ✅ UUID v4 (122 bits d'aléa), non séquentiels et non devinables |
| Export RGPD `/api/export` (717 Ko) | ✅ Un seul `user_id` et un seul e-mail (compte A) ; **aucun** jeton OAuth Strava, mot de passe CalDAV ni clé IA |
| Scopes des jetons sur MCP | ✅ 403 en dehors du scope |
| Création de jeton avec le scope `admin` | ✅ 400 (liste blanche de 5 scopes) |
| Création de jeton avec `expiresAt` ou `user_id` injectés | ✅ Ignorés (expiration à 90 jours imposée) |
| Élévation via `PATCH /api/profile {"role":"admin"}` | ✅ 404 (route inexistante) |
| Création de jeton API | ✅ Exige une ressaisie du mot de passe ; le secret n'est affiché qu'une seule fois |

### 5.5 Validation des entrées

| Vecteur | Test | Résultat |
|---|---|---|
| Injection SQL | Chemins, arguments MCP, paramètre `days` | ✅ Rejetée par la validation des types (UUID, nombre) ; aucune erreur SQL divulguée |
| XXE | Import GPX avec entité interne puis externe (`file:///etc/hostname`) | ✅ `400 "DOCTYPE et entités XML sont interdits."` |
| CSV | Guillemets, formule `=HYPERLINK`, HTML | ✅ Parseur strict (`Guillemet inattendu dans le CSV.`) |
| Injection de formules dans l'export CSV | Contenu de `/api/analytics/export` | ✅ Uniquement des colonnes numériques et énumérées, aucun texte libre |
| Traversée de chemin | `format: "../../etc"` dans l'import | ✅ 400 (énumération) |
| Valeurs hors bornes | `offset: -1`, `days: -1`, `days: 99999`, `days: 30'` | ✅ 400 |
| Taille | Message de chat de 60 000 caractères | ✅ `400 ≤ 1500 caractères`, ce qui évite l'amplification des coûts IA |

### 5.6 XSS (Cross-Site Scripting)

| Contrôle | Résultat |
|---|---|
| Recherche de puits dangereux dans le code applicatif | ✅ Aucun `dangerouslySetInnerHTML` ni `innerHTML` en dehors des internes de React |
| Liens « Sources » du coach IA | ✅ L'IA fournit seulement un identifiant (`R01`…) ; les URL viennent d'une **liste blanche statique** de DOI. Aucune injection d'URL `javascript:` possible |
| **XSS stockée vérifiée dans Chromium** | Charge utile `<img src=x onerror="…alert(1)"><svg onload=alert(2)>"><script>alert(3)</script>` enregistrée dans les notes d'une séance, puis application chargée avec la session et vue Journal ouverte, formulaire d'édition compris. ✅ **Aucune boîte de dialogue, aucun `<img>` injecté, aucune exécution** ; la charge apparaît uniquement comme valeur inerte d'un champ de formulaire. Note d'origine restaurée ensuite |

### 5.7 IA et clés tierces

| Contrôle | Résultat |
|---|---|
| Clé OpenRouter partagée | ✅ Uniquement côté serveur, jamais exposée |
| Quotas | ✅ Appliqués côté serveur, par utilisateur et globalement, avec 3 compartiments (`core` 5/20, `coach` 15/150, `chat` 40/400 par jour) |
| `PUT /api/ai-key` : modèle arbitraire (`evil/model`, `openai/gpt-9-ultra`) | ✅ 400 (liste blanche de 3 modèles Claude) |
| `PUT /api/ai-key` : clé au mauvais format | ✅ 400 (`sk-ant-` obligatoire) |
| `PUT /api/ai-key` : fausse clé au bon format | ✅ **Vérifiée auprès du fournisseur avant d'être stockée**, refusée (`503 credentials`) et non enregistrée |
| `GET /api/ai-key` | ✅ Ne renvoie jamais la clé (`personal: null`) |

---

## 6. Tests non réalisés et pourquoi

### 6.1 Tests nécessitant un second compte (compte B)

| Test | Pourquoi c'est important |
|---|---|
| **IDOR réel :** accéder avec la session de A aux UUID **existants** de B sur chaque route `:id` (goals, workouts, `workouts/:id/details`, coach/reviews, activity-analysis, tokens, MCP `get_workout_details`) | Les UUID aléatoires prouvent seulement que « inexistant donne 404 », pas que « existe mais appartient à B donne 404 » |
| `DELETE /api/tokens/:id_de_B` | Révocation d'un jeton d'autrui |
| `POST /api/workouts/:id/details` avec l'`import_job_id` de B | Rattacher les données d'import d'autrui à sa propre séance |
| Références croisées `recommendation_id` et `planned_workout_id` dans les training-sessions | Fuite indirecte d'informations |
| Agrégats (`/api/analytics`, contexte envoyé au coach IA) | Vérifier qu'aucune donnée d'autrui n'est mélangée |
| XSS ou injection de prompt entre utilisateurs | Aucune fonction sociale ou partagée n'a été identifiée, donc risque probablement faible |

### 6.2 Autres limites

| Test | Raison | Action recommandée |
|---|---|---|
| Configuration TLS (versions, suites, certificat) | Le proxy de l'environnement de test intercepte le TLS | SSL Labs ou `testssl.sh` depuis un réseau libre |
| Redirection HTTP → HTTPS | HTTP en clair injoignable depuis l'environnement | Vérifier manuellement (`curl -I http://pacer.varro.be`) |
| Seuil de la limitation de connexion | Plafond de 5 tentatives | Revue de code ou test dédié sur un compte jetable |
| Calendrier iCloud, Strava, Whoop | Nécessitent de connecter de vrais comptes tiers (hors périmètre) | **Revue de code** : validation du paramètre OAuth `state` ; vérification que `readCalendars` et `writeCalendar` sont comparés à la liste découverte par le serveur, et non utilisés comme URL libres (**risque de SSRF envoyant le mot de passe d'application iCloud vers un hôte malveillant**) ; chiffrement au repos des refresh tokens et des mots de passe CalDAV |
| Contournement des quotas IA, injection de prompt | Pour ne pas consommer le budget IA partagé | Test ciblé ; l'impact reste limité aux données de l'utilisateur, le contexte étant borné côté serveur |
| Routes iPhone et Apple Watch (`health:sync`, `plan:read`) | Absentes du bundle web | Tester depuis l'application iOS |

---

## 7. Plan de remédiation priorisé

| Priorité | Action | Constat | Effort | Échéance suggérée |
|---|---|---|---|---|
| **P1** | Activer HSTS, Always Use HTTPS et TLS 1.2 minimum dans Cloudflare | F1 | 5 min | Immédiat |
| **P2** | Confirmer ou implémenter la limitation par compte et par IP sur le login **et** sur toutes les vérifications de mot de passe (règle WAF en rustine immédiate) | F3, F6 | ½–1 jour | < 2 semaines |
| **P3** | Ajouter le changement et la réinitialisation du mot de passe, avec révocation des sessions et des jetons | F5 | 1–2 jours | < 1 mois |
| **P4** | Rendre la réponse de l'inscription identique pour tous les e-mails, avec notification par e-mail | F2 | ½ jour | < 1 mois |
| **P5** | CSP avec nonces ou hashes au lieu de `'unsafe-inline'`, `object-src 'none'`, résolution du beacon Cloudflare | F4, F9 | 1 jour | < 2 mois |
| **P6** | `.strict()` sur tous les schémas Zod, filtrage de `tools/list` par scope | F7, F8 | ½ jour | Prochaine itération |
| **P7** | Campagne complémentaire avec un compte B, scan TLS externe, revue de code des intégrations CalDAV et OAuth | §6 | 1–2 jours | < 2 mois |

**Recommandations complémentaires (bonnes pratiques) :**
- Ajouter un **délai d'inactivité** aux sessions (par exemple 24 h d'inactivité) en plus de la durée absolue de 7 jours.
- Proposer une **vue des sessions actives** avec un bouton « déconnecter les autres appareils ».
- Envisager une **double authentification** (TOTP ou passkeys), compte tenu du caractère sensible des données de santé.
- Publier un fichier `/.well-known/security.txt` (contact pour signaler une vulnérabilité).
- Journaliser les événements de sécurité (échecs de connexion, création et révocation de jetons, suppression de compte) dans `audit_events`, qui ne trace aujourd'hui que les modifications de données.

---

## 8. Traces laissées sur le compte A

| Élément | État final |
|---|---|
| 3 jetons API de test (`pentest-readonly`, 2 × `x`) | Créés puis **révoqués** ; ils restent visibles avec le statut « Révoqué » |
| Notes de la séance `79515220…` | Charge XSS temporaire, puis **texte d'origine restauré** (le compteur de version est passé de 2 à 5) |
| Clé Anthropic factice | Refusée, **rien n'a été enregistré** |
| Session | **Déconnectée** en fin de test |

---

## 9. Conclusion

Pacer a une posture de sécurité **au-dessus de la moyenne** pour une application de ce type. Plusieurs choix de conception sont exemplaires :
- authentification vérifiée avant le routage ;
- isolation stricte des données par session ;
- validation systématique avec Zod ;
- rejet explicite du XML avec DOCTYPE ;
- vérification des clés IA avant stockage ;
- vraie séparation des scopes pour les jetons MCP.

Les points d'amélioration portent surtout sur le **durcissement des parcours d'authentification** (limitation de débit, gestion du mot de passe, énumération) et sur la **configuration du transport** (HSTS). La mesure P1 se règle en quelques minutes ; l'ensemble P1 à P4 représente moins d'une semaine de travail. Une **seconde campagne avec deux comptes** reste nécessaire pour valider formellement l'absence d'IDOR entre utilisateurs, seul angle mort significatif de cet audit.
