/// ============================================================================
/// SYNC ENUMS — vocabulaire partagé du socle offline-first.
///
/// ⚠️ RÈGLE DE STABILITÉ DES VALEURS
/// [SyncStatus] est persisté par Drift via `intEnum`, c'est-à-dire par
/// **index de déclaration**. Une réorganisation de l'énumération corromprait
/// silencieusement les bases installées : on ne fait donc qu'**ajouter** des
/// valeurs, à la fin, et jamais en insérer au milieu.
/// (Les tests `app_database_test.dart` verrouillent ces index.)
///
/// [SyncEntityType] et [SyncOperationKind] sont en revanche persistés par
/// **nom** (`textEnum`) : plus verbeux dans le fichier SQLite, mais lisible en
/// cas d'incident et insensible à l'ordre de déclaration.
/// ============================================================================
library;

// ---------------------------------------------------------------------------
// État de synchronisation d'une ligne locale
// ---------------------------------------------------------------------------

/// État de synchronisation d'une entité locale.
///
/// Invariant : `synced` est le seul état pour lequel la ligne est garantie
/// identique au serveur. Tant qu'une opération est en file, l'entité porte un
/// état `pending*` et le pull **ne doit pas** écraser ses colonnes métier.
enum SyncStatus {
  /// Ligne connue du serveur et identique à lui.
  synced,

  /// Créée localement, jamais poussée (`remoteId == null`).
  pendingCreate,

  /// Modifiée localement, version serveur pas encore mise à jour.
  pendingUpdate,

  /// Supprimée localement (soft-delete), suppression serveur pas encore propagée.
  pendingDelete,

  /// Dernier envoi refusé définitivement : la file a arbitré contre nous.
  failed,

  /// Le serveur a arbitré (ex. 409 rupture de stock) : la version locale est
  /// rejetée et doit être alignée sur la version serveur.
  conflict,
}

/// `true` si la ligne porte une mutation non encore confirmée par le serveur.
bool isPendingSyncStatus(SyncStatus status) =>
    status != SyncStatus.synced &&
    status != SyncStatus.conflict;

// ---------------------------------------------------------------------------
// File de synchronisation (outbox)
// ---------------------------------------------------------------------------

/// Nature de la mutation enregistrée dans la file.
enum SyncOperationKind {
  create,
  update,
  delete,
}

/// Cycle de vie d'une opération de la file.
///
/// Les transitions légitimes sont documentées dans `docs/OFFLINE_FIRST_BLUEPRINT.md` §5.1.
enum OperationState {
  /// Due : sera sélectionnée au prochain passage du moteur.
  pending,

  /// En cours d'envoi (marqueur anti-double-envoi après un crash).
  inflight,

  /// Échec transitoire : réessai planifié par le backoff.
  failed,

  /// Échec définitif (4xx) : arbitrage rendu contre nous, action utilisateur requise.
  dead,

  /// Suspendue : dépendance non satisfaite, jeton à rafraîchir, abonnement expiré.
  blocked,

  /// Le serveur a tranché une divergence (ex. 409) : la ligne locale est à aligner.
  conflict,
}

/// `true` si l'opération est encore rejouable automatiquement.
bool isRetryableOperationState(OperationState state) =>
    state == OperationState.pending || state == OperationState.failed;

// ---------------------------------------------------------------------------
// Entités synchronisables
// ---------------------------------------------------------------------------

/// Entités disposant d'une représentation locale ET distante.
///
/// L'ordre de déclaration suit l'ordre de dépendance logique
/// (parent → enfant) : le moteur s'en sert comme ordre de départage à
/// horodatage égal, jamais comme substitut de la séquence réelle de la file.
enum SyncEntityType {
  store,
  subscription,
  category,
  product,
  stock,
  employee,
  order,
  orderContent,
  spending,
  withdrawal,
}

/// Entités dont l'**écriture** est autorisée hors-ligne (périmètre « noyau
/// métier » validé à l'étape 2).
///
/// Les autres restent lisibles hors-ligne mais exigent le réseau pour être
/// modifiées : c'est un choix produit, pas une limite technique.
const Set<SyncEntityType> offlineWritableEntityTypes = <SyncEntityType>{
  SyncEntityType.order,
  SyncEntityType.orderContent,
  SyncEntityType.spending,
  SyncEntityType.withdrawal,
  SyncEntityType.stock,
};

/// `true` si les mutations de [type] peuvent être mises en file hors-ligne.
bool isOfflineWritable(SyncEntityType type) =>
    offlineWritableEntityTypes.contains(type);
