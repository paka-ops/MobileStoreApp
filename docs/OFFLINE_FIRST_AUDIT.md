# Audit Offline-First — MobileStoreApp (BouTiKa)

> **Étape 1 / 4 — Audit & diagnostic.** Aucune ligne de code applicatif n'a été modifiée.
> Référence de conception : [Flutter — Offline-first support](https://docs.flutter.dev/app-architecture/design-patterns/offline-first) (consultée).
> Base auditée : `bbd23c8`, branche `arena/d79a3155-mobilestoreapp`.

---

## 1. Verdict en une phrase

L'application est une **application en ligne à affichage immédiat** : chaque écran rejoue un appel HTTP bloquant à l'ouverture, la donnée vit dans des `List` en mémoire, et **la session elle-même n'est pas persistée**. Il n'existe aujourd'hui **aucune** brique de persistance, donc aucun point d'ancrage : l'offline-first demande d'introduire le socle (DB + repositories + file de synchronisation) *sous* l'UI existante, pas de le brancher sur une base déjà là.

---

## 2. Stack actuelle (constatée dans `pubspec.yaml` et le code)

| Axe | Réalité du dépôt | Commentaire |
|---|---|---|
| SDK / lints | `sdk: ^3.8.1`, `flutter_lints: ^5.0.0` | Sain, null-safe, `analysis_options` = recommandé Flutter, aucun `exclude` sur `lib/` |
| State management | **Aucun package.** 11 `ChangeNotifier` pilotés par `AnimatedBuilder` (`stores`, `expenses`, `withdrawals`, `restock`, `low_stock`, `product_stats`, `category_products`, `login`, `signup`, `history`, `subscription`), + `setState` brut dans les gros écrans | Convention claire et cohérente à conserver |
| Client HTTP | **`package:http` appelé directement** dans les 9 services (`lib/shared/services/*`) | `dio` est déclaré mais **inutilisé**, `ApiClient` (`lib/core/services/api_client.dart`) est du **code mort** (0 référence) |
| DI | **Aucun conteneur.** Défauts `service ?? XService()` dans les contrôleurs ; instanciation directe dans les widgets | Testabilité nulle sur le transport |
| Sérialisation | `fromJson`/`toJson` **manuels**, parsés « à la main », formes de réponse hétérogènes | Pas de codegen (pas de `build_runner`) |
| Base locale | **Aucune.** Pas de `sqflite`/`drift`/`hive`/`isar` | — |
| Persistance de session | **Aucune.** `UserService.token` = `static String?` en mémoire (`user_service.dart:12`) | Redémarrage de l'app ⇒ déconnexion |
| Connectivité | Aucune (`connectivity_plus` absent) | Erreurs réseau traitées par `catch` générique |
| Temps réel / push | Aucun (pas de WebSocket, pas de FCM) | Atout : complexité réduite |
| Upload média | Aucun (images = assets embarqués) | Atout : complexité réduite |
| Pagination | **Aucune** — toutes les listes sont ramenées en entier | Atout offline (snapshot complet), risque de volume à borner |
| Tests | 2 fichiers (`test/widget_test.dart`, `test/withdrawal_form_test.dart`, 86 l.), **0 test unitaire**, aucun mock | Le smoke test dit lui-même : *« les écrans métier dépendent de services réseau : ils ne peuvent pas être testés sans mock »* |
| Code mort | `api_client.dart`, `utils/exception_handler.dart` (non importé, et il importe `main.dart` → cycle), `dio` | À retirer ou à réhabiliter |
| Volumétrie | 172 fichiers Dart, **30 239 lignes** dans `lib/` ; `store_detail_screen.dart` = **2 290 l.**, `order_story_screen.dart` = **1 491 l.** | Les deux écrans qui concentrent les appels réseau directs |

**Aucun fichier sensible** (`.env`, clés, certificats) n'est présent ni modifié. Note : l'URL d'API est **codée en dur** en deux endroits divergents — `AppConfig.apiBaseUrl = http://127.0.0.1:8080/api` vs `UserService.baseUrl = https://mobilestore-2bd0.onrender.com/api`. La source de vérité réelle est `UserService.baseUrl`.

---

## 3. Cartographie des features et de leurs appels réseau

| Fiche feature | Écran(s) / contrôleur | Endpoints appelés | Nature |
|---|---|---|---|
| **Auth** | `login_screen` + `login_controller`, `signup_screen` + `signup_controller` | `POST /login` (form-urlencoded), `POST /v1/employers` | Écriture sensible, aucune persistance |
| **Boutiques** | `stores_screen` + `stores_controller`, `store_actions_controller` | `GET /v1/stores`, `POST /v1/stores`, `PATCH /v1/stores/{id}`, `DELETE /v1/stores/{id}`, `GET /v1/stores/{id}` | CRUD complet |
| **Détail boutique** | `store_detail_screen` (**2 290 l.**, **9 instanciations directes** de services) | `GET /v1/employee?storeId`, `GET /v1/categories?storeId`, `GET /v1/products?storeId`, `POST /v1/employee`, `DELETE /v1/employee/{id}`, `POST /v1/orders?storeId`, `POST /v1/orderContents?orderId`, `PATCH /v1/orders/status/{id}`, `POST /v1/spending` | **Le point chaud** : lecture + vente + embauche + dépense |
| **Catégories / Produits** | `category_detail_screen` + `category_products_controller`, dialogues produit | `GET/POST /v1/categories?storeId`, `PATCH/DELETE /v1/categories/{id}`, `GET /v1/products?categoryId`, `POST /v1/products?categoryId`, `PATCH/DELETE /v1/products/{id}`, `PATCH /v1/products/{id}?quantity` | CRUD complet |
| **Ventes / Commandes** | `order_story_screen` (**1 491 l.**) | `GET /v1/orders?storeId&startDate&endDate`, `DELETE /v1/orders/{id}`, `GET /v1/orderContents?orderId`, `POST /v1/orderContents?orderIds`, `PATCH /v1/orders/status/{id}` | **Transaction multi-étapes** |
| **Stock / Réassort** | `low_stock_screen` + `low_stock_controller`, `stock_history_screen` + `restock_history_controller` | `GET /v1/products/low-stock?storeId`, `PATCH /v1/products/{id}?quantity`, `POST /v1/stocks?startDate&endDate` | Écriture + lecture par période |
| **Dépenses** | `spending_screen` + `expenses_controller` | `POST /v1/spending`, `PATCH /v1/spending/{id}`, `DELETE /v1/spending/{id}`, `GET /v1/spending?storeId&startDate&endDate` | CRUD + **filtrage local des dates** |
| **Retraits** | `withdrawal_screen` + `withdrawals_controller` + `withdrawal_form_controller` | `GET /withdrawal?storeId&startDate&endDate`, `POST /withdrawal?storeId`, `PUT /withdrawal/{id}`, `DELETE /withdrawal/{id}` | **Chemin d'API différent** (`$baseUrl/withdrawal`, sans `/v1`) |
| **Rapports** | `general_report_screen`, `category_report_screen`, `unpaid_orders_screen` | Agrégation des commandes / dépenses / retraits via les services ci-dessus | **Calculs déjà purs** (`*_calculator.dart`) — excellente nouvelle |
| **Abonnement** | `subscription_screen` + `subscription_status_calculator` | Aucun appel direct (donnée portée par `Store.subscription`) | Client-only |
| **Dashboard** | `dashboard_screen` (628 l.) | Aucun appel réseau direct (consomme les modèles) | Client-only |

Constats transverses :

- **401 et 402 sont confondus.** `ApiResponse.isSubscriptionExpired` traite `401 || 402` ; plusieurs services (`withdrawal`, `spending`) affichent « Abonnement expiré » sur un simple **401 = token expiré/invalide**. Un refresh de token est aujourd'hui impossible à déclencher de façon fiable.
- **Les erreurs sont soit avalées, soit relancées** — `SpendingServcie`/`WithdrawalService` retournent `false`/`null` en cas d'exception ; `StoreService`/`ProductService` font `throw Exception(e)`. Aucune distinction **transitoire** (timeout, 5xx, coupure) / **définitive** (400/404/409) : c'est précisément l'information dont un moteur de retry a besoin.
- **La couche données affiche des snackbars** (`showExceptionMessage(context)` dans les 9 services) : la donnée dépend de l'UI, donc de `BuildContext`, donc du cycle de vie d'un widget. C'est le verrou n°1 de la testabilité.

---

## 4. Points critiques pour le hors-ligne (analyse par axe)

### 4.1 Authentification — 🔴 bloquant

- `UserService.token` / `userType` / `username` = champs **statiques en mémoire**. Aucune persistance ⇒ au redémarrage : retour à l'écran de login, **même hors-ligne avec un cache de données valide** (on ne peut pas ouvrir l'app sans réseau si la session ne survit pas).
- `UserService.logout()` n'efface **que** `userType`, pas le token (`user_service.dart:57-64`).
- Aucun mécanisme de refresh token ; le contrat backend (`/{login}` → `jwtToken`, `userType`, `username`) ne renvoie pas de refresh token.
- `LoginController.submit()` enchaîne `login` **puis** `getStoresByUser` : hors-ligne, la connexion échouerait même avec des identifiants valides et un cache de boutiques.

### 4.2 Lecture — 🟠 refonte structurelle

Aucun cache : chaque `load()` repart de zéro, `_isLoading = true`, et **l'écran vide clignote** hors-ligne. Le pattern cible (`Stream` local d'abord, puis rafraîchissement réseau en tâche de fond, cf. doc § *Using a Stream*) s'applique bien aux contrôleurs existants car ils sont déjà des `ChangeNotifier` avec des getters purs (`expenses`, `totalAmount`, `periodLabel`…) : l'UI n'aura **pas** à changer de forme.

### 4.3 Écriture — 🔴 le vrai sujet

Trois familles d'écritures, de difficulté croissante :

| Famille | Exemples | Difficulté offline |
|---|---|---|
| **Simple, idempotente par nature** | dépense, retrait, boutique, catégorie, employé | Moyenne : création locale + rejeu |
| **Mise à jour / suppression** | `PATCH`/`DELETE` sur les entités ci-dessus | Moyenne : besoin de l'`id` serveur, soft-delete |
| **Transaction serveur multi-étapes** | **la vente** | **Élevée — voir ci-dessous** |

**La vente est le point dur.** Séquence actuelle (`store_detail_screen.dart:1183-1216` puis `1695`) :

1. `POST /v1/orders?storeId=` → renvoie l'`Order` **avec son `orderId` serveur** ;
2. `POST /v1/orderContents?orderId=` avec les produits → **exige l'`orderId` de l'étape 1** ;
3. si crédit, `PATCH /v1/orders/status/{id}` (le docstring du service précise qu'un échec de l'étape 3 **laisse la vente enregistrée**) ;
4. le stock est **calculé côté serveur** (`Stock.baseStock` / `totalSell`), et une vente sur produit épuisé renvoie **409**.

Conséquences : hors-ligne, il faut (a) générer l'identité de la commande côté client, (b) rejouer les 3 étapes dans l'ordre chronologique, (c) **sans réappliquer deux fois** la vente si la réponse réseau se perd, et (d) présenter un stock local décrémenté qui devra être **réconcilié** (le serveur reste autoritaire sur `totalSell`, et peut répondre 409).

### 4.4 Génération d'identifiants — 🟠

Tous les identifiants viennent du serveur (`json['id']`), aucun UUID côté client. Toute création hors-ligne impose donc : `localId` (UUID v4 généré sur l'appareil), `remoteId` nullable, et une **table de correspondance** pour réécrire les références dans les payloads en attente (ex. une catégorie créée hors-ligne puis un produit dans cette catégorie).

### 4.5 Pagination / temps réel / médias — 🟢

Pas de pagination (listes complètes : parfait pour un snapshot local), pas de WebSocket, pas de push, pas d'upload. Ces trois axes, habituellement les plus coûteux, sont **hors périmètre** — c'est une chance à saisir : le périmètre restant est « CRUD + une transaction de vente ».

### 4.6 Temps & fuseaux — 🟡

`ExpensesController` filtre avec `createdAt?.toLocal()` ; les requêtes envoient `toIso8601String()` **sans suffixe UTC** ; `Withdrawal.date` accepte `num` **ou** `String`. Pour une file de synchronisation ordonnée chronologiquement et des rapports par période, il faudra **normaliser en UTC au stockage** et convertir à l'affichage — sinon des ventes « d'hier soir » atterrissent dans le mauvais rapport après un changement de fuseau.

---

## 5. Synthèse des risques, par gravité

| # | Constat | Gravité |
|---|---|---|
| 1 | Session non persistée (`static` en mémoire) | 🔴 bloquant offline |
| 2 | Aucune base locale, aucun repository | 🔴 bloquant |
| 3 | Couche données couplée à `BuildContext` + snackbars dans les services | 🔴 bloquant (testabilité) |
| 4 | Transport HTTP non injectable (`http.get` global) | 🔴 bloquant (tests) |
| 5 | Vente = transaction multi-étapes dépendante d'un `orderId` serveur | 🔴 bloquant (intégrité) |
| 6 | 401/402 confondus, pas de refresh token | 🟠 élevé |
| 7 | Erreurs avalées ou relancées sans typage transitoire/définitif | 🟠 élevé |
| 8 | Enveloppes de réponse hétérogènes (`.values.first`, `ArrayList`, `Order`, `Product`, `withdrawals`) | 🟠 élevé |
| 9 | IDs serveur uniquement | 🟠 élevé |
| 10 | Écrans géants avec appels directs (2 290 l. / 1 491 l.) | 🟠 élevé |
| 11 | Timeouts 10–30 s sans retry ni backoff | 🟡 moyen |
| 12 | Duplication d'URL de base, code mort (`ApiClient`, `dio`, `exception_handler`), `logout()` incomplet | 🟡 moyen |
| 13 | Timezone implicite dans les filtres de période | 🟡 moyen |

**Bonne nouvelle** : les *calculateurs* métier (`general_report_calculator`, `category_sales_calculator`, `product_stats_calculator`, `stock_level`, `subscription_status_calculator`) sont **déjà des fonctions pures sans I/O** — ils survivront intacts à toute la migration et se prêtent immédiatement aux tests unitaires.

---

## 6. Contrainte d'exécution à connaître (transparence)

Ce bac à sable **ne dispose d'aucun SDK Flutter/Dart** et l'accès réseau y est restreint (`pub.dev` et `storage.googleapis.com` sont injoignables) : je ne peux donc **pas exécuter** `flutter analyze`, `flutter test`, `build_runner` ni `pub get` ici. Je livrerai le code et les tests **avec les commandes exactes** à lancer de votre côté, et je relirai chaque fichier produit ligne à ligne pour compenser l'absence de compilateur. Toute étape dont la validation dépend d'un `flutter analyze` vert devra être confirmée par vous avant que je m'appuie dessus.

---

## 7. Questions bloquantes avant l'étape 2 (blueprint)

1. **Le backend est-il modifiable ?** (clé d'idempotence sur les écritures, champ `updatedAt`, endpoint de sync par `?since=`, séparation nette 401/402, refresh token). Sinon je conçois un moteur qui compense côté client.
2. **Quelles écritures doivent fonctionner hors-ligne ?** Tout le CRUD, ou un noyau (ventes + dépenses + retraits) avec les opérations de gestion (boutiques, employés, catégories) réservées au mode en ligne ?
3. **Stratégie de conflit ?** Le serveur gagne, le client gagne, ou last-write-wins horodaté ?
4. **La vente hors-ligne est-elle autorisée**, et si oui, acceptez-vous un `orderId` généré côté client (UUID) que le serveur adopterait ?

Les réponses à ces quatre points déterminent le schéma des tables locales et le contrat du moteur de synchronisation : je ne les suppose pas.
