# Blueprint de migration Offline-First — MobileStoreApp (BouTiKa)

> **Étape 2 / 4 — Plan de migration.** Aucun code applicatif n'est encore écrit : ce document attend votre feu vert.
> Décisions d'entrée validées (§7 de l'audit) :
> 1. **Backend modifiable** → le contrat serveur peut évoluer (idempotence, `updatedAt`, `?since=`, 401/402 distincts, refresh token).
> 2. **Périmètre d'écriture hors-ligne = noyau métier** : ventes, dépenses, retraits, réassort. Boutiques, catégories, produits, employés, abonnements restent **en ligne pour l'écriture**, hors-ligne pour la lecture.
> 3. **Conflits** : *« le serveur gagne toujours lors de la descente (Pull), tandis que c'est le serveur qui arbitre et tranche lors de la remontée (Push) selon la nature de l'échec. »*
> 4. **Vente hors-ligne autorisée**, `orderId` généré côté client (UUID) et adopté par le serveur.

---

## 1. Principes directeurs (traduction de la doc Flutter dans *ce* dépôt)

| Principe officiel | Application concrète ici |
|---|---|
| Le **Repository** est le point de coordination unique | Un repository par feature, seul autorisé à parler au local *et* au distant. Les 9 `lib/shared/services/*` deviennent des **Remote Data Sources** internes (transport uniquement), et perdent `BuildContext`. |
| La **base locale est la SSOT** de l'UI | Les ViewModels n'observent plus que Drift. Aucun écran ne fait d'appel réseau direct (fin des 9 instanciations de `store_detail_screen.dart`). |
| **Streams réactifs** | `select().watch()` de Drift ; les 11 `ChangeNotifier` existants s'abonnent et appellent `notifyListeners()`. **Aucune refonte du state management** : `ChangeNotifier` + `AnimatedBuilder` reste la convention. |
| Séparation stricte | `UI → ViewModel (ChangeNotifier) → Repository → { LocalDataSource (Drift), RemoteDataSource (ApiClient) }` + un **moteur de synchronisation** transversal qui n'est appelé *que* par les repositories. |

**Deux règles non négociables :**
- Toute écriture locale et son enqueue dans l'outbox se font dans **une seule transaction SQLite**. Pas de « write puis enqueue » séparé : une coupure entre les deux créerait une mutation fantôme jamais poussée.
- Le moteur de synchronisation **ne connaît aucune feature**. Il manipule des opérations décrites par leur type d'entité ; les repositories fournissent un `PushHandler` par entité.

---

## 2. Choix de la base locale : **Drift (SQLite)**

### Comparaison argumentée sur ce dépôt précis

| Critère | Drift | sqflite brut | Hive / Isar |
|---|---|---|---|
| Requêtes relationnelles (rapports par période, jointures commande↔contenus↔produit) | ✅ SQL typé | ✅ mais SQL en chaînes, non typé | ❌ pas de jointures → agrégation en Dart |
| **Streams réactifs** exigés par la doc | ✅ `watch()` natif | ❌ à réimplémenter | ✅ mais sur des collections, pas des jointures |
| **Transaction multi-tables** (entité + outbox, atomique) | ✅ | ✅ | ⚠️ limité |
| Migrations versionnées d'un schéma qui va bouger | ✅ outillage `MigrationStrategy` | ❌ à écrire à la main | ⚠️ |
| Ordre chronologique strict de l'outbox | ✅ `AUTOINCREMENT` = séquence fiable | ✅ | ⚠️ pas de garantie de séquence |
| Coût d'adoption | codegen `build_runner` (absent aujourd'hui) | nul | nul |

**Décision : Drift.** Le déclencheur décisif est l'exigence « écriture locale + enqueue atomiques » combinée aux rapports par période : sans SQL relationnel ni transactions, le moteur de synchronisation reposerait sur des garanties qu'il devrait reconstruire à la main. Le coût est l'introduction de `build_runner` — assumé, il servira aussi aux futurs DTOs.

**Alternatives écartées** : Hive/Isar (agrégation des rapports coûteuse, séquence d'outbox non garantie) ; sqflite brut (perte du typage et des streams, contraire au « travail d'orfèvre » demandé).

### Dépendances à ajouter (versions résolues par `flutter pub add`, jamais figées à l'aveugle)

```bash
flutter pub add drift drift_flutter sqlite3_flutter_libs \
                flutter_secure_storage connectivity_plus uuid
flutter pub add --dev build_runner drift_dev
```

- `flutter_secure_storage` : **JWT + refresh token** dans le Keystore/Keychain (l'audit a montré que le token est aujourd'hui un `static String?` en mémoire).
- `connectivity_plus` : **signal d'opportunité uniquement**, jamais source de vérité (cf. règle 5 de vos contraintes : le Wi-Fi peut être sans Internet). La vérité reste le résultat réel des requêtes.
- `uuid` : `localId` des entités et `idempotencyKey` des opérations.
- Nettoyage au passage : `dio` (inutilisé) et `utils/exception_handler.dart` (code mort important `main.dart`) → **supprimés**.

---

## 3. Arborescence cible

```
lib/
├── core/
│   ├── config/app_config.dart              (modifié : délais, TTL, backoff, URL unique)
│   ├── data/
│   │   ├── local/
│   │   │   ├── app_database.dart           (Drift, connexion, migrations)
│   │   │   ├── app_database.g.dart         (généré)
│   │   │   └── tables/                     (définitions de tables + mixin SyncColumns)
│   │   ├── remote/
│   │   │   ├── api_client.dart             (réhabilité : http.Client injecté, Result typé)
│   │   │   ├── api_result.dart             (succès / échec transitoire / échec définitif)
│   │   │   └── response_envelope.dart      (normalise .values.first, ArrayList, Order…)
│   │   └── session/
│   │       └── session_store.dart          (secure storage : token, refresh, profil)
│   ├── sync/
│   │   ├── sync_operation.dart             (modèle d'outbox)
│   │   ├── sync_queue.dart                 (enqueue transactionnel, lecture ordonnée)
│   │   ├── sync_engine.dart                (orchestrateur, single-flight)
│   │   ├── retry_policy.dart               (backoff exponentiel + jitter)
│   │   ├── error_classifier.dart           (transitoire vs définitif vs auth)
│   │   ├── push_handler.dart               (interface par entité)
│   │   └── sync_status.dart                (état observable pour l'UI)
│   └── di/app_dependencies.dart            (InheritedWidget — pas de nouveau package)
├── data/
│   ├── stores/   { store_dao.dart, store_repository.dart, store_remote_data_source.dart }
│   ├── catalog/  { category_*, product_*, stock_* }
│   ├── sales/    { order_*, order_content_*, sale_repository.dart }
│   ├── spending/ { spending_* }
│   ├── withdrawals/ { withdrawal_* }
│   ├── employees/   { employee_* }
│   └── sync/sync_metadata_dao.dart
├── features/…                              (screens + controllers adaptés, widgets inchangés)
└── shared/models/…                         (entités de domaine conservées)
```

Les fichiers `lib/shared/services/*.dart` **survivent transitoirement** comme `RemoteDataSource` (renommés, `BuildContext` retiré, retour typé) puis sont supprimés au fil des lots.

---

## 4. Schéma local

### 4.1 Mixin commun à toute entité synchronisée

```dart
mixin SyncColumns {
  TextColumn get localId   => text()();                    // UUID v4, PK locale
  TextColumn get remoteId  => text().nullable()();          // id serveur, NULL tant que non poussé
  IntColumn  get updatedAt => integer()();                  // epoch ms UTC — horloge locale
  IntColumn  get serverUpdatedAt => integer().nullable()(); // updatedAt serveur (arbitrage Pull)
  IntColumn  get syncedAt  => integer().nullable()();
  IntColumn  get syncStatus => intEnum<SyncStatus>()();     // synced / pendingCreate / pendingUpdate / pendingDelete / failed / conflict
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))(); // soft-delete
}
```

- **PK = `localId`** partout. `remoteId` unique (index partiel), `NULL` = « pas encore connu du serveur ».
- **Horodatage UTC systématique** (correctif du risque 13 de l'audit) ; conversion `toLocal()` réservée à l'affichage, jamais au stockage ni au filtrage.
- **Suppression = soft-delete** : la ligne reste pour que les rapports historiques restent cohérents, `isDeleted` masque côté requêtes.

### 4.2 Tables

| Table | Colonnes métier (en plus du mixin) | Notes |
|---|---|---|
| `stores` | `name`, `location`, `employerRemoteId` | `subscription` en table 1-1 |
| `subscriptions` | `storeLocalId` (FK unique), `plan`, `startDate`, `expirationDate`, `duration` | pilote `subscription_status_calculator` (déjà pur) |
| `categories` | `storeLocalId`, `name`, `description` | FK logique → `stores.localId` |
| `products` | `storeLocalId`, `categoryLocalId`, `name`, `buyingPrice`, `sellingPrice` | |
| `stocks` | `productLocalId` (FK unique), `baseStock`, `totalSell`, `buyingPrice`, `sellingPrice`, `previousStock`, `date` | **valeurs serveur autoritaires, jamais décrémentées localement** — voir §6.3 |
| `employees` | `storeLocalId`, `firstname`, `lastname`, `email`, `phone`, `username` | |
| `orders` | `storeLocalId`, `status`, `createdAt`, `makerRemoteId`, `clientId` (UUID = id futur côté serveur) | `clientId` **unique** : clé d'idempotence et d'adoption d'id |
| `order_contents` | `orderLocalId`, `productLocalId`, `qty`, `unitPrice` | prix figé au moment de la vente |
| `spendings` | `storeLocalId`, `description`, `price`, `createdAt`, `personRemoteId` | |
| `withdrawals` | `storeLocalId`, `amount`, `message`, `date` | |

### 4.3 Outbox (le cœur)

```dart
class SyncOperations extends Table {
  IntColumn   get id            => integer().autoIncrement()();  // ⚠️ SÉQUENCE = ordre chronologique
  TextColumn  get entityType    => text()();                     // 'spending' | 'order' | 'orderContent' | …
  TextColumn  get entityLocalId => text()();
  TextColumn  get operation     => text()();                     // 'create' | 'update' | 'delete'
  TextColumn  get payload       => text()();                     // snapshot JSON au moment de la mutation
  TextColumn  get idempotencyKey=> text()();                     // UUID, UNIQUE
  IntColumn   get state         => intEnum<OperationState>()();  // pending|inflight|failed|dead|blocked|conflict
  IntColumn   get attemptCount  => integer().withDefault(const Constant(0))();
  IntColumn   get nextAttemptAt => integer()();                  // epoch ms (backoff)
  IntColumn   get createdAt     => integer()();
  IntColumn   get dependsOnId   => integer().nullable()();       // op parente (ordre → contenus)
  IntColumn   get lastStatusCode=> integer().nullable()();
  TextColumn  get lastError     => text().nullable()();
}

class SyncCursors extends Table {   // fraîcheur par entité
  TextColumn get entityType   => text()();
  IntColumn  get lastPulledAt => integer().nullable()();
  IntColumn  get lastPushAt   => integer().nullable()();
  @override Set<Column> get primaryKey => {entityType};
}
```

Index : `(state, nextAttemptAt)` pour la sélection des opérations dues ; `(entityType, entityLocalId)` pour le garbage-collect après succès.

### 4.4 Résolution d'identifiants

Pas de table de correspondance séparée : la correspondance vit **dans l'entité elle-même** (`localId` → `remoteId` rempli à la première poussée réussie). Au moment de pousser une opération, le `PushHandler` **réécrit le payload** :

1. résout les FK locales citées (`categoryLocalId` → `category.remoteId`) ;
2. si un parent n'a pas encore de `remoteId` → l'opération est marquée `blocked`, en attente du parent (jamais envoyée avec un id temporaire) ;
3. envoie le `Idempotency-Key` (= `idempotencyKey`) et, pour la vente, le `clientId`/UUID que le serveur adopte ;
4. à la réponse, écrit `remoteId` + `serverUpdatedAt` + `syncStatus = synced`, puis supprime l'opération — **dans une seule transaction**.

---

## 5. Moteur de synchronisation

### 5.1 Machine d'états d'une opération

```
                 ┌──────────── succès ────────────► [supprimée]
pending ──► inflight ──► échec transitoire ──► failed ──(backoff)──► pending
   │            │
   │            ├──► échec définitif (4xx hors 401/402/409) ──► dead   (arbitrage serveur, UI notifiée)
   │            ├──► 401 ──► refresh token ──► replay une fois ; échec refresh ──► blocked (re-login)
   │            ├──► 402 ──► blocked (abonnement expiré, file intacte)
   │            └──► 409 (vente) ──► conflict (serveur tranche : vente rejetée, stock serveur restauré)
   └── parent sans remoteId ──► blocked
```

### 5.2 Classification des erreurs (`error_classifier.dart`)

| Cause | Classe | Effet |
|---|---|---|
| `TimeoutException`, `SocketException`, `ClientException` de connexion | **transitoire** | backoff |
| HTTP 5xx, 408, 429 | **transitoire** | backoff (429 : respect d'un `Retry-After` si présent) |
| HTTP 401 | **auth** | refresh puis replay unique ; sinon pause de la file |
| HTTP 402 | **abonnement** | pause de la file, remontée UI, file **conservée** |
| HTTP 400 / 404 / 422 | **définitif** | `dead`, surface UI |
| HTTP 409 sur vente | **arbitrage serveur** | `conflict`, la vente locale devient `rejected`, stock = valeur serveur |

C'est l'application littérale de votre règle : **le Pull est écrasé par le serveur, le Push est arbitré par le serveur selon la nature de l'échec.**

### 5.3 Backoff

`delay = min(baseDelay × 2^attempt, maxDelay)` avec **jitter ±20 %** (évite la synchronisation en troupeau au retour réseau). Plafond à `maxAttempts` (défaut 8) → `dead` + badge UI, jamais de boucle infinie silencieuse. Paramètres centralisés dans `AppConfig`.

### 5.4 Ordre chronologique garanti

`SELECT * FROM sync_operations WHERE state IN (pending, failed) AND nextAttemptAt <= now ORDER BY id ASC`. La séquence `id` (SQLite `AUTOINCREMENT`) est monotone et survit aux redémarrages : l'ordre de saisie utilisateur est **exactement** l'ordre de rejeu, y compris pour deux dépenses créées hors-ligne à 20 s d'intervalle. Les dépendances (`dependsOnId`) et les FK non résolues suspendent (`blocked`) sans jamais réordonner.

### 5.5 Single-flight & déclencheurs

- Un seul `run()` à la fois (verrou interne) ; un appel concurrent retourne le `Future` en cours.
- Déclencheurs : après chaque écriture locale ; au retour de connectivité ; au `AppLifecycleState.resumed` ; rafraîchissement périodique (`Timer` 5 min, cf. doc § *Writing a synchronization task*) ; pull-to-refresh manuel.
- **Pas de `workmanager`** dans un premier temps : le gain (sync app fermée) ne justifie pas le coût batterie/complexité tant que le noyau n'est pas stable. Décision réversible.

### 5.6 Pull (descente) — « le serveur gagne »

`GET …?since=<lastPulledAt>` par entité → **upsert qui écrase** les colonnes locales, **sauf** pour une ligne possédant une opération `pending|inflight|failed|blocked` dans l'outbox : sa version locale est **préservée**, son `serverUpdatedAt` est seulement mémorisé. La divergence est alors résolue à la remontée, par le serveur. Les tombstones serveur (`deletedAt`) → `isDeleted = true` localement.

### 5.7 Fraîcheur (TTL) par entité

| Entité | TTL de pull | Justification |
|---|---|---|
| `stores`, `subscriptions` | 5 min + à chaque retour au premier plan | peu volatil, critique à l'ouverture |
| `categories`, `products`, `stocks` | 2 min | consulté en permanence en caisse |
| `orders`, `spendings`, `withdrawals` | par période : pull si période non couverte par `sync_cursors` | requêtes historiques, cache par fenêtre |

---

## 6. Refonte des couches (détail du geste)

### 6.1 `ApiClient` réhabilité

Le fichier existe déjà (`lib/core/services/api_client.dart`) mais n'est appelé nulle part. Il est **promu** et durci :
- injection d'un `http.Client` (⇒ `MockClient` possible en test, correctif du risque 4) ;
- suppression de toute dépendance à `BuildContext` ;
- retour d'un `ApiResult<T>` scellé : `ApiSuccess<T>` / `ApiFailure` portant `statusCode`, catégorie d'erreur, corps brut ;
- `ResponseEnvelope` pour absorber les formes historiques (`.values.first`, `['ArrayList']`, `['Order']`, `['Product']`, `['withdrawals']`) — c'est ce qui permet de refactorer sans casser le contrat existant ;
- `401` et `402` **distingués** (correctif du risque 6), avec point d'accroche `onUnauthorized` pour le refresh.

### 6.2 `BuildContext` sorti de la couche données

Les 9 services ne prendront plus `context` : ils **retournent** leurs erreurs. Les messages premium (`showErrorMessage`, `showSubscriptionExpiredMessage`) migrent vers les ViewModels, qui seuls connaissent le contexte. C'est ce qui rend les services testables — condition du lot 1.

### 6.3 Lecture & stock : la décision qui évite les conflits

Le serveur est autoritaire sur `baseStock` / `totalSell`. Pour afficher un stock juste **pendant** une file de ventes hors-ligne, on n'écrit pas dans `stocks` : le stock disponible est **dérivé**.

```
disponible(produit) = stocks.baseStock
                    - stocks.totalSell
                    - Σ(order_contents.qty des commandes locales en attente)
                      - quantité des opérations 'restock' encore non poussées
```

Avantage décisif : à la réconciliation, **rien à annuler**. Si le serveur répond 409 (rupture), le retrait de la commande de la file fait remonter le stock tout seul, sans compensation manuelle. Le seuil `AppConfig.lowStockThreshold = 10` et `StockLevel` restent inchangés.

### 6.4 Repositories

Un repository par feature, exposant :
- `Stream<T>` (ou `List<T>` via stream) pour les lectures observables ;
- `Future<Result<T>>` pour les écritures : écriture locale + enqueue atomiques, puis `syncEngine.kick()` **sans await** (l'UI ne dépend pas du réseau) ;
- `Future<void> refresh()` pour forcer un pull.

Les ViewModels existants gardent **leur API publique** : `expenses`, `totalAmount`, `periodLabel`, `isLoading`… L'UI de `spending_screen`, `withdrawal_screen`, etc. n'aura quasiment pas à bouger.

---

## 7. Contrat backend à faire évoluer (vous avez confirmé que c'est possible)

| # | Évolution | Sert | Criticité |
|---|---|---|---|
| B1 | Accepter `Idempotency-Key` sur POST/PATCH/DELETE ; sur clé déjà vue, renvoyer **la même ressource** (200) au lieu de recréer | rejeu sans doublon après réponse perdue | 🔴 indispensable |
| B2 | Adopter le UUID client : `POST /v1/orders` accepte `clientId` comme identifiant, `POST /v1/orderContents` aussi | vente hors-ligne | 🔴 indispensable |
| B3 | Exposer `updatedAt` (ISO UTC) sur chaque ressource + `?since=` sur les GET de liste | pull incrémental | 🔴 indispensable |
| B4 | Tombstones : inclure les suppressions dans les réponses `?since=` (`deletedAt`) | propager les suppressions | 🟠 fort |
| B5 | Séparer **401** (token invalide/expiré) de **402** (abonnement expiré) + `POST /auth/refresh` | reprise réseau sans déconnexion | 🟠 fort |
| B6 | `Retry-After` sur 429/503 | backoff correct | 🟡 moyen |
| B7 | Réponse unique des `orderContents` : `{"data": …}` | lisibilité du parsing | 🟡 moyen |

**Tolérance client** : le moteur fonctionne **sans** B1–B4 (mode dégradé : pull complet, rejeu avec dédoublonnage local par `idempotencyKey` en mémoire + vérification avant renvoi). Chaque évolution serveur est activée par un drapeau de `AppConfig` (`supportsIdempotency`, `supportsSince`, …), ce qui permet de livrer le client **avant** le backend sans blocage mutuel.

---

## 8. Découpage en lots (aucune régression entre deux lots)

Chaque lot est autonome, livrable, et laisse l'application **fonctionnelle en ligne** même si le lot suivant n'arrive jamais.

| Lot | Contenu | Écritures offline activées | Risque | Critère d'acceptation |
|---|---|---|---|---|
| **L0 — Socle** | Dépendances, `build_runner`, schéma Drift complet + migrations v1, `ApiClient` réhabilité (`http.Client` injecté, `ApiResult`), `ResponseEnvelope`, `SessionStore` (secure storage), suppression du code mort (`dio`, `exception_handler`), `AppDependencies` | ❌ (rien de visible) | Faible | `flutter analyze` vert, DB ouverte/fermée en test mémoire, 0 changement d'écran |
| **L1 — Moteur** | `SyncQueue`, `SyncEngine`, `RetryPolicy`, `ErrorClassifier`, `SyncStatus` + tests purs | ❌ | Moyen (cœur) | Tests de la matrice §9 sur fake remote, sans aucun écran |
| **L2 — Session** | Persistance JWT/refresh, écran de démarrage qui entre **hors-ligne** si session valide, `logout()` complet, profil en cache | Lecture seule | Moyen | App relancée sans réseau ⇒ arrive sur la liste des boutiques en cache |
| **L3 — Dépenses** | Repository + DAO + migration du `ExpensesController`; filtrage par période **en SQL** | ✅ create / update / delete | Faible | Dépense créée hors-ligne visible immédiatement, poussée au retour réseau, total inchangé |
| **L4 — Retraits** | Idem, avec `PUT` (contrat existant conservé) | ✅ CRUD | Faible | Idem L3 |
| **L5 — Boutiques / catégories / employés** | Lecture offline + cache ; **écriture en ligne uniquement**, avec message explicite hors-ligne | Lecture seule | Moyen (écrans `store_detail` 2 290 l.) | `store_detail` n'instancie plus aucun service ; hors-ligne, le bouton d'ajout explique pourquoi |
| **L6 — Catalogue, stock, réassort** | Produits en lecture offline ; **réassort hors-ligne** (seule écriture du lot) ; stock dérivé (§6.3) | ✅ réassort | Moyen | Produits visibles hors-ligne, réassort en file, stock disponible correct sans réseau |
| **L7 — Ventes** | Vente hors-ligne complète : UUID client, `order` + `orderContents` chaînés par `dependsOnId`, statut `CREDIT` après succès, gestion 409 | ✅ ventes | **Élevé** | Vente hors-ligne → file ordonnée → serveur arbitre → statut local final cohérent |
| **L8 — Rapports & UI d'état** | Rapports calculés sur la DB locale (calculateurs purs réutilisés), bannière de synchro discrète, badges « en attente », écran de résolution des opérations `dead` | — | Moyen | Rapports identiques en ligne/hors-ligne ; indicateur honnête (jamais « synchronisé » si la file n'est pas vide) |

**Total : 9 lots.** Les lots L0–L1 sont invisibles pour l'utilisateur ; c'est volontaire : le socle et le moteur se testent **avant** qu'une feature en dépende.

---

## 9. Matrice de tests (exigée à chaque lot concerné)

Unitaires, `NativeDatabase.memory()` + remote factice injecté + horloge contrôlée (`fake_async`) :

1. **Lecture offline** : DB peuplée, remote indisponible ⇒ `watch()` émet immédiatement, aucun spinner bloquant.
2. **Écriture offline** : création ⇒ ligne locale + opération `pending` en **une transaction** (test d'atomicité : panne injectée entre les deux ⇒ aucun état partiel).
3. **Reprise réseau, ordre chronologique** : 3 dépenses hors-ligne ⇒ rejeu dans l'ordre `id`, jamais réordonné.
4. **Backoff** : 5xx répété ⇒ `nextAttemptAt` croît exponentiellement, jitter borné, cap `maxAttempts` → `dead`.
5. **4xx définitif** : 400/422 ⇒ `dead` immédiat, **aucun** retry.
6. **401 puis refresh** : premier appel 401, refresh OK ⇒ replay unique réussi ; refresh KO ⇒ file `blocked`, données locales **intactes**.
7. **402** : file pause, UI notifiée, aucune perte.
8. **409 vente** : commande locale rejetée par arbitrage serveur ⇒ `conflict`, stock serveur restauré, aucune vente fantôme.
9. **Dédoublonnage** : réponse perdue puis rejeu avec même `Idempotency-Key` ⇒ une seule ressource distante.
10. **Pull server-wins** : ressource distante plus récente ⇒ écrase le local ; ligne avec opération en attente ⇒ **préservée**.
11. **Dépendances** : catégorie créée hors-ligne (en ligne only ⇒ N/A) ; vente avec `order` non poussé ⇒ contenus `blocked`, jamais envoyés avec un id nul.
12. **Timezone** : vente à 23 h 30 locale stockée UTC, reste dans le rapport du bon jour local.
13. **Stock dérivé** : 2 ventes en file ⇒ disponible décrémenté ; rejet 409 ⇒ remontée automatique.
14. **Widgets** : bannière « hors-ligne » / « N en attente » sur les états vide / erreur / en attente.

Commandes attendues après chaque lot (à lancer de votre côté, cf. §10) :
```bash
flutter analyze
flutter test
dart run build_runner build --delete-conflicting-outputs
```

---

## 10. Limite d'exécution (transparence, inchangée depuis l'audit)

Ce bac à sable n'a **ni SDK Flutter/Dart ni accès à `pub.dev`** : je ne peux exécuter ni `flutter analyze`, ni `flutter test`, ni `build_runner`. En particulier, le fichier généré `app_database.g.dart` **ne peut pas être produit ici** — il devra l'être par votre `build_runner` (commande ci-dessus), et je ne committerai jamais un `.g.dart` écrit à la main (ce serait un hack, exactement ce que vous refusez).

Je compenserai par : relecture stricte de chaque fichier, typage explicite, absence de dépendance à des API dont je ne peux pas vérifier la signature au-delà de la documentation publique, et livraison des commandes de vérification avec chaque lot.

---

## 11. Ce que je considère comme acquis — dites-moi si je me trompe

1. **Drift** plutôt qu'Isar/Hive (justification §2).
2. **`ChangeNotifier` conservé** : aucun ajout de Riverpod/Bloc/Provider, conformément aux conventions du dépôt ; la DI passe par un `InheritedWidget`.
3. **Pas de `workmanager`** en v1 (sync au retour au premier plan + timer).
4. **Soft-delete généralisé** ; aucune suppression physique côté client.
5. **`stocks` non muté localement**, stock disponible dérivé (§6.3).
6. **Les `lib/shared/services/*` disparaissent** au terme de la migration, remplacés par les Remote Data Sources.
7. **Code mort supprimé** (`dio`, `utils/exception_handler.dart`) — vérifié : 0 référence ailleurs que dans son propre fichier, et il importe `main.dart`.

Dites-moi « go » (éventuellement en corrigeant un point ci-dessus) et j'attaque le **lot L0**, sans toucher à un seul écran.
