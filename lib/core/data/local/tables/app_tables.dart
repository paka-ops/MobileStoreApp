import 'package:drift/drift.dart';

import '../sync_enums.dart';

/// ============================================================================
/// SCHÉMA LOCAL — tables Drift de BouTiKa (version de schéma 1).
///
/// CONVENTIONS APPLIQUÉES À TOUTES LES TABLES
///
/// 1. **Clé primaire = `localId`** (UUID v4 généré par l'appareil). Le serveur
///    ne fournit que `remoteId`, nullable tant que l'entité n'a pas été poussée.
///    Cette dualité est ce qui permet de créer une entité hors-ligne sans
///    attendre une réponse réseau.
///
/// 2. **Dates = entiers UTC en millisecondes** (`*Ms`). Aucune colonne
///    `DateTime` : la sémantique de stockage reste sous notre contrôle
///    (cf. `epoch_time.dart`).
///
/// 3. **Soft-delete** via `isDeleted` : aucune ligne n'est jamais physiquement
///    supprimée côté client, sinon les rapports historiques (« ventes de
///    janvier ») se mettraient à mentir rétroactivement.
///
/// 4. **Clés étrangères : logiques, non déclarées.** Les colonnes de liaison
///    sont nommées `*LocalId` et indexées, mais aucun `references()` n'est
///    posé. Raison : en synchronisation partielle, un enfant peut
///    légitimement arriver avant son parent (pull non ordonné), et SQLite
///    refuserait alors l'insertion. L'intégrité référentielle est garantie par
///    les repositories, pas par le moteur SQL.
///
/// 5. **Aucun index déclaré par annotation** : les index sont créés dans la
///    migration (`app_database.dart`) pour rester explicites et auditables.
/// ============================================================================

// ---------------------------------------------------------------------------
// Colonnes communes
// ---------------------------------------------------------------------------

/// Colonnes de synchronisation partagées par toute entité répliquée.
///
/// Utilisé comme mixin de table Drift : `class Stores extends Table with SyncColumns`.
mixin SyncColumns on Table {
  /// Identifiant local stable, UUID v4 généré sur l'appareil. Clé primaire.
  TextColumn get localId => text()();

  /// Identifiant serveur. `null` tant que l'entité n'a jamais été poussée.
  TextColumn get remoteId => text().nullable()();

  /// Dernière modification **locale**, en ms UTC. Sert d'horloge d'arbitrage
  /// et d'ordre d'affichage ; ne remplace pas l'ordre de la file.
  IntColumn get updatedAtMs => integer()();

  /// `updatedAt` du serveur, en ms UTC. Renseigné à chaque pull : c'est la
  /// référence du « le serveur gagne » (descente).
  IntColumn get serverUpdatedAtMs => integer().nullable()();

  /// Dernier instant où cette ligne a été confirmée par le serveur, en ms UTC.
  IntColumn get syncedAtMs => integer().nullable()();

  /// État de synchronisation (persisté par index — cf. `sync_enums.dart`).
  IntColumn get syncStatus => intEnum<SyncStatus>()();

  /// Suppression logique : la ligne reste pour l'historique.
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
}

// ---------------------------------------------------------------------------
// Boutiques
// ---------------------------------------------------------------------------

/// Boutique de l'utilisateur connecté.
@DataClassName('StoreRow')
class Stores extends Table with SyncColumns {
  TextColumn get name => text()();

  TextColumn get location => text().nullable()();

  /// Employeur propriétaire (id serveur) — conservé pour les règles d'accès.
  TextColumn get employerRemoteId => text().nullable()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Abonnement d'une boutique (relation 1-1, table séparée pour éviter de
/// dupliquer les colonnes d'abonnement sur `stores`).
@DataClassName('SubscriptionRow')
class Subscriptions extends Table {
  /// Boutique concernée (`stores.localId`).
  TextColumn get storeLocalId => text()();

  TextColumn get plan => text().nullable()();

  TextColumn get duration => text().nullable()();

  /// Début d'abonnement, ms UTC.
  IntColumn get startDateMs => integer().nullable()();

  /// Fin d'abonnement, ms UTC — pilote l'état « abonnement expiré » côté client.
  IntColumn get expirationDateMs => integer().nullable()();

  /// Dernier rafraîchissement depuis le serveur, ms UTC.
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {storeLocalId};
}

// ---------------------------------------------------------------------------
// Catalogue
// ---------------------------------------------------------------------------

/// Catégorie de produits d'une boutique.
@DataClassName('CategoryRow')
class Categories extends Table with SyncColumns {
  /// Boutique propriétaire (`stores.localId`).
  TextColumn get storeLocalId => text()();

  TextColumn get name => text()();

  TextColumn get description => text().nullable()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Produit d'une catégorie.
@DataClassName('ProductRow')
class Products extends Table with SyncColumns {
  /// Boutique propriétaire — dénormalisé depuis la catégorie pour permettre
  /// les requêtes « tous les produits de la boutique » sans jointure.
  TextColumn get storeLocalId => text()();

  /// Catégorie parente (`categories.localId`). Nullable : un produit peut
  /// exister avant que sa catégorie n'ait été récupérée.
  TextColumn get categoryLocalId => text().nullable()();

  TextColumn get name => text()();

  RealColumn get buyingPrice => real().nullable()();

  RealColumn get sellingPrice => real().nullable()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// État de stock d'un produit (relation 1-1).
///
/// ⚠️ Les quantités de cette table sont **exclusivement serveur** : elles sont
/// écrasées à chaque pull et jamais décrémentées localement. Le stock
/// disponible affiché est **dérivé** (baseStock − totalSell − ventes en file),
/// ce qui rend la réconciliation gratuite après un rejet serveur.
@DataClassName('StockRow')
class Stocks extends Table {
  /// Produit concerné (`products.localId`).
  TextColumn get productLocalId => text()();

  /// Stock initial/entré, valeur serveur.
  RealColumn get baseStock => real().withDefault(const Constant(0))();

  /// Quantité déjà vendue selon le serveur.
  RealColumn get totalSell => real().withDefault(const Constant(0))();

  RealColumn get buyingPrice => real().withDefault(const Constant(0))();

  RealColumn get sellingPrice => real().withDefault(const Constant(0))();

  /// Stock de la période précédente (réassort), si fourni.
  RealColumn get previousStock => real().nullable()();

  /// Date du mouvement, ms UTC.
  IntColumn get dateMs => integer().nullable()();

  /// Dernier rafraîchissement depuis le serveur, ms UTC.
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {productLocalId};
}

// ---------------------------------------------------------------------------
// Personnel
// ---------------------------------------------------------------------------

/// Employé rattaché à une boutique.
@DataClassName('EmployeeRow')
class Employees extends Table with SyncColumns {
  TextColumn get storeLocalId => text()();

  TextColumn get firstname => text().withDefault(const Constant(''))();

  TextColumn get lastname => text().withDefault(const Constant(''))();

  TextColumn get email => text().nullable()();

  TextColumn get phone => text().nullable()();

  TextColumn get username => text().nullable()();

  @override
  Set<Column> get primaryKey => {localId};
}

// ---------------------------------------------------------------------------
// Ventes
// ---------------------------------------------------------------------------

/// Commande (vente) d'une boutique.
///
/// `clientId` est le UUID décidé par l'appareil : il sert à la fois
/// d'identifiant local stable et de **clé d'adoption** côté serveur
/// (`Idempotency-Key` + `clientId`), ce qui rend le rejeu sûr.
@DataClassName('OrderRow')
class Orders extends Table with SyncColumns {
  TextColumn get storeLocalId => text()();

  /// UUID envoyé au serveur comme identité de la commande (idempotence).
  TextColumn get clientId => text()();

  /// Statut métier (`VALIDATED`, `CREDIT`, `CREATED`, …) tel que `OrderStatus.name`.
  TextColumn get status => text()();

  /// Date de création, ms UTC (heure de saisie, pas de réception serveur).
  IntColumn get createdAtMs => integer()();

  /// Auteur de la vente (id serveur), si connu.
  TextColumn get makerRemoteId => text().nullable()();

  /// Vente à crédit (marchandise sortie, non payée).
  BoolColumn get isCredit => boolean().withDefault(const Constant(false))();

  /// Motif du dernier arbitrage serveur (ex. 409 rupture de stock).
  TextColumn get conflictReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Ligne de commande (produit + quantité).
@DataClassName('OrderContentRow')
class OrderContents extends Table with SyncColumns {
  /// Commande parente (`orders.localId`).
  TextColumn get orderLocalId => text()();

  /// Produit vendu (`products.localId`).
  TextColumn get productLocalId => text()();

  /// Quantité vendue.
  RealColumn get qty => real()();

  /// Prix unitaire **figé au moment de la vente** : une hausse de tarif
  /// ultérieure ne doit pas réécrire l'historique.
  RealColumn get unitPrice => real().withDefault(const Constant(0))();

  /// Nom du produit au moment de la vente : garantit un affichage correct
  /// même si le produit est supprimé (soft-delete) ensuite.
  TextColumn get productNameSnapshot =>
      text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {localId};
}

// ---------------------------------------------------------------------------
// Finances
// ---------------------------------------------------------------------------

/// Dépense d'une boutique.
@DataClassName('SpendingRow')
class Spendings extends Table with SyncColumns {
  TextColumn get storeLocalId => text()();

  TextColumn get description => text().withDefault(const Constant(''))();

  RealColumn get price => real().withDefault(const Constant(0))();

  /// Date de la dépense, ms UTC.
  IntColumn get createdAtMs => integer()();

  /// Auteur (id serveur).
  TextColumn get personRemoteId => text().nullable()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Retrait de caisse.
@DataClassName('WithdrawalRow')
class Withdrawals extends Table with SyncColumns {
  TextColumn get storeLocalId => text()();

  RealColumn get amount => real().withDefault(const Constant(0))();

  TextColumn get message => text().withDefault(const Constant(''))();

  /// Date du retrait, ms UTC.
  IntColumn get dateMs => integer()();

  @override
  Set<Column> get primaryKey => {localId};
}

// ---------------------------------------------------------------------------
// Moteur de synchronisation
// ---------------------------------------------------------------------------

/// File d'attente des mutations (outbox).
///
/// L'ordre de rejeu est porté par `id` (`AUTOINCREMENT` SQLite) : monotone,
/// stable après redémarrage, et strictement égal à l'ordre de saisie.
@DataClassName('SyncOperationRow')
class SyncOperations extends Table {
  /// Séquence de la file. C'est **l'ordre chronologique de synchronisation**.
  IntColumn get id => integer().autoIncrement()();

  /// Entité concernée (persistée par nom).
  TextColumn get entityType => textEnum<SyncEntityType>()();

  /// `localId` de la ligne visée.
  TextColumn get entityLocalId => text()();

  /// Nature de la mutation (persistée par nom).
  TextColumn get operation => textEnum<SyncOperationKind>()();

  /// Snapshot JSON du payload au moment de la mutation. Dénormalisé à dessein :
  /// l'opération doit rester rejouable même si la ligne locale a changé depuis.
  TextColumn get payload => text()();

  /// Clé d'idempotence (UUID) envoyée à l'API : un rejeu ne crée pas de doublon.
  TextColumn get idempotencyKey => text()();

  /// État courant (persisté par index — cf. `sync_enums.dart`).
  IntColumn get state => intEnum<OperationState>()();

  /// Nombre de tentatives déjà effectuées.
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();

  /// Instant (ms UTC) à partir duquel l'opération redevient éligible (backoff).
  IntColumn get nextAttemptAtMs => integer()();

  /// Instant de création (ms UTC).
  IntColumn get createdAtMs => integer()();

  /// Opération parente à confirmer d'abord (ex. `order` avant ses `orderContent`).
  IntColumn get dependsOnId => integer().nullable()();

  /// Dernier code HTTP observé, pour le diagnostic et l'affichage.
  IntColumn get lastStatusCode => integer().nullable()();

  /// Dernière erreur lisible, pour l'affichage de résolution manuelle.
  TextColumn get lastError => text().nullable()();

  /// Nombre de tentatives au-delà duquel l'opération passe en `dead`.
  static const int maxAttempts = 8;
}

/// Curseurs de synchronisation : jusqu'où chaque entité a été rafraîchie.
@DataClassName('SyncCursorRow')
class SyncCursors extends Table {
  /// Entité suivie (clé primaire, persistée par nom).
  TextColumn get entityType => textEnum<SyncEntityType>()();

  /// Dernier `since` utilisé pour un pull réussi (ms UTC).
  IntColumn get lastPulledAtMs => integer().nullable()();

  /// Dernier push réussi pour cette entité (ms UTC).
  IntColumn get lastPushedAtMs => integer().nullable()();

  @override
  Set<Column> get primaryKey => {entityType};
}
