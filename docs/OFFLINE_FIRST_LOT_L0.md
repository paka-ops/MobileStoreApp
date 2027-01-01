# Lot L0 — Socle de persistance, transport et session

> **Étape 3 / 4 — Implémentation, lot 1 sur 9.** Aucun écran n'a été modifié : l'application se comporte exactement comme avant, en ligne.
> Branche `arena/d79a3155-mobilestoreapp`, sur la base de l'audit (`docs/OFFLINE_FIRST_AUDIT.md`) et du blueprint (`docs/OFFLINE_FIRST_BLUEPRINT.md`).

---

## 1. Ce qui est livré

### Fichiers créés (13 sources + 6 de test, ≈ 3 140 lignes)

| Fichier | Lignes | Rôle |
|---|---|---|
| `lib/core/data/local/sync_enums.dart` | 127 | Vocabulaire partagé : `SyncStatus`, `OperationState`, `SyncEntityType`, périmètre écrivable hors-ligne |
| `lib/core/data/local/epoch_time.dart` | 57 | Horodatage canonique **entier UTC en ms** (correctif du risque timezone) |
| `lib/core/data/local/tables/app_tables.dart` | 371 | 12 tables Drift : boutiques, abonnements, catalogue, personnel, ventes, finances, outbox, curseurs |
| `lib/core/data/local/app_database.dart` | 113 | `@DriftDatabase`, schéma v1, migration, **21 index** explicites |
| `lib/core/data/local/app_database_io.dart` | 48 | Seul fichier touchant `dart:io` : ouverture paresseuse + isolate de fond |
| `lib/core/data/remote/api_result.dart` | 112 | `ApiResult` scellé + `ApiErrorKind` (transitoire / définitif / 401 / 402 / 409) |
| `lib/core/data/remote/api_response.dart` | 75 | `ApiResponse` repris à l'identique + en-têtes (pour `Retry-After`) |
| `lib/core/data/remote/response_envelope.dart` | 182 | Normalise les 5 formes d'enveloppes observées dans l'API |
| `lib/core/data/remote/api_client.dart` | 391 | Transport unique : `http.Client` injecté, zéro `BuildContext`, issue typée |
| `lib/core/data/session/session.dart` | 116 | Modèle de session persistable (jeton + refresh + profil) |
| `lib/core/data/session/session_store.dart` | 126 | Persistance sécurisée, **une seule valeur JSON** (atomicité), jamais d'exception |
| `lib/core/di/app_dependencies.dart` | 128 | Conteneur DI + `AppScope` (InheritedWidget), aucun package ajouté |
| `test/support/test_support.dart` | 58 | Base mémoire + faux coffre sécurisé |

Tests : `app_database_test.dart` (314), `api_client_test.dart` (405), `response_envelope_test.dart` (197), `session_store_test.dart` (206), `epoch_time_test.dart` (114).

### Fichiers modifiés

| Fichier | Changement |
|---|---|
| `pubspec.yaml` | + `drift`, `sqlite3_flutter_libs`, `path_provider`, `flutter_secure_storage`, `connectivity_plus`, `uuid`, `build_runner`, `drift_dev` — **− `dio`** |
| `lib/main.dart` | Enveloppe `AppScope` autour de `MyApp` ; `main()` typé `Future<void>`. `create()` ne fait aucune I/O : il ne peut pas retarder ni faire échouer le démarrage |
| `lib/core/config/app_config.dart` | `apiBaseUrl` aligné sur l'URL réellement utilisée (Render) — fin de la double source de vérité |
| `lib/shared/services/user_service.dart` | `baseUrl` référence `AppConfig.apiBaseUrl` (valeur identique, une seule vérité) |
| `android/app/build.gradle.kts` | Commentaire sur l'exigence `minSdk` de `flutter_secure_storage` |

### Fichiers supprimés (code mort vérifié)

- `lib/core/services/api_client.dart` — 0 référence, remplacé par `lib/core/data/remote/`.
- `lib/utils/exception_handler.dart` — non importé, et il importait `main.dart` (cycle).
- dépendance `dio` — n'était utilisée que par le fichier ci-dessus.

---

## 2. Décisions prises pendant L0 (écarts assumés au blueprint)

1. **`drift_flutter` écarté** au profit de `drift/native` + `path_provider`. Raison : `NativeDatabase.createInBackground(File)` est une API stable et documentée, alors que `driftDatabase(name:)` encapsule la résolution de chemin et l'isolation avec une signature susceptible de bouger. Moins de surface d'API non vérifiable = moins de risque de casse, ici où je ne peux pas compiler.
2. **Aucune clé étrangère SQL déclarée** (décision documentée dans l'en-tête des tables). En synchronisation partielle, un enfant peut arriver avant son parent : une contrainte SQL rendrait le pull fragile. L'intégrité référentielle est portée par les repositories, les colonnes de liaison sont indexées.
3. **`ApiFailure.retryAfter` ajouté** (non prévu au blueprint) : sans lui, l'en-tête `Retry-After` d'un 429/503 serait perdu, et le moteur L1 insisterait sur un client déjà throttlé. La forme « HTTP-date » est volontairement ignorée (fiable seulement si l'horloge de l'appareil l'est).
4. **Pas de table de session** : le profil est stocké avec le jeton dans le coffre sécurisé. Une table aurait ajouté une seconde source de vérité pour une donnée lue une seule fois au démarrage.
5. **`apiBaseUrl` corrigée** : l'ancienne valeur (`http://127.0.0.1:8080/api`) n'était appelée nulle part et divergeait de la valeur réellement utilisée par les 9 services. C'était le risque n°12 de l'audit ; le corriger maintenant évite que le futur `ApiClient` pointe vers une adresse morte.

---

## 3. Ce que les tests verrouillent

| Fichier | Cas couverts |
|---|---|
| `app_database_test.dart` | Schéma v1, présence des 12 tables et des 4 index critiques, **stabilité des index d'énumération persistés**, `isDeleted` par défaut, unicité `orders.client_id` (idempotence), coexistence de plusieurs `remoteId` nuls, unicité du `remoteId` (anti-doublon de pull), réactivité `watch()`, ordre chronologique de la file |
| `api_client_test.dart` | Construction d'URL (encodage, `null` omis), jeton envoyé/omis, route publique, corps JSON vs form-urlencoded, corps non sérialisable **non maquillé en panne réseau**, 401/402/409/400/403/404/422/408/429/5xx → catégorie attendue, `Retry-After` exploité puis ignoré si invalide, timeout et coupure réseau → transitoire |
| `response_envelope_test.dart` | Les 5 formes d'enveloppes réelles + cas dégénérés (`null`, map vide, scalaire) + priorité de `data` |
| `session_store_test.dart` | Persistance/relecture, **écriture atomique unique**, `replaceTokens` préservant le profil, `clear()`, JSON corrompu → session absente, coffre indisponible → dégradation sans plantage, `toString` masquant le jeton |
| `epoch_time_test.dart` | Conversion UTC, bornes de journée **fermées** (23:59:59.999 inclus), vente de fin de soirée dans le bon jour local, `toIsoUtc` |

---

## 4. Commandes à exécuter de votre côté

Je n'ai **ni SDK Flutter/Dart ni accès à `pub.dev`** dans cet environnement : ces commandes sont donc à lancer chez vous, dans cet ordre.

```bash
# 1. Résolution des dépendances
flutter pub get

# 2. Génération du code Drift — INDISPENSABLE avant toute analyse
#    (app_database.g.dart n'existe pas encore : `flutter analyze` échouera
#     sur le `part` tant que cette commande n'a pas tourné)
dart run build_runner build --delete-conflicting-outputs

# 3. Analyse statique
flutter analyze

# 4. Tests du socle
flutter test test/core
```

```bash
# 5. Build Android (vérifie l'exigence minSdk de flutter_secure_storage)
flutter build apk --debug
```

**Si l'étape 5 échoue** sur un `minSdk` insuffisant : passer `minSdk = 23` dans `android/app/build.gradle.kts` (le commentaire est déjà en place à cet endroit).

### Reconstruction de l'application : à valider visuellement

- L'écran d'accueil pré-login puis la connexion doivent fonctionner **exactement** comme avant (aucun service n'a été rebranché).
- `test/widget_test.dart` et `test/withdrawal_form_test.dart` doivent rester verts : `MyApp` est inchangé, seul son parent (`AppScope`) a été ajouté dans `runApp`.

---

## 5. Points de vigilance

1. **`app_database.g.dart` doit être généré puis commité.** `.gitignore` n'ignore pas `*.g.dart` : la convention du dépôt est de versionner le code généré. Je n'ai volontairement **pas** écrit ce fichier à la main — ce serait un hack, et il serait faux.
2. **`ApiClient` n'est encore branché sur aucun service.** C'est voulu : L0 livre le socle inerte, L1 le moteur, et c'est au lot L1 que les services basculeront, avec des tests.
3. **`connectivity_plus` est installé mais pas encore utilisé** (L1). Il restera un simple signal d'opportunité : la vérité d'un échec est le résultat de la requête, jamais l'état déclaré du réseau.
4. **Aucune écriture hors-ligne n'est encore possible.** Le schéma et l'outbox existent, mais rien n'y écrit avant L3 (dépenses).

---

## 6. Reste à migrer

| Lot | Contenu | État |
|---|---|---|
| L0 | Socle persistance + transport + session + DI | ✅ **livré** |
| L1 | `SyncQueue`, `SyncEngine`, backoff, classification, `SyncStatus` observable | à venir |
| L2 | Session persistée branchée (démarrage hors-ligne, `logout` complet) | à venir |
| L3 | Dépenses hors-ligne (create/update/delete) | à venir |
| L4 | Retraits hors-ligne | à venir |
| L5 | Boutiques / catégories / employés : lecture offline, écriture en ligne | à venir |
| L6 | Catalogue + stock + réassort hors-ligne | à venir |
| L7 | Ventes hors-ligne (UUID client, chaînage, arbitrage 409) | à venir |
| L8 | Rapports sur base locale + UI d'état de synchronisation | à venir |
