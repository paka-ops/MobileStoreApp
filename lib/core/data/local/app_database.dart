import 'package:drift/drift.dart';

import 'tables/app_tables.dart';

part 'app_database.g.dart';

/// ============================================================================
/// APP DATABASE — base locale SQLite (Drift), Single Source of Truth de l'UI.
///
/// Cette classe ne contient **aucune requête métier** : elle déclare le schéma
/// et les migrations. Les requêtes vivent dans les DAOs (`lib/data/*/…_dao.dart`,
/// lots suivants), les règles de coordination dans les repositories.
///
/// OUVERTURE
///   • Production : `openAppDatabase()` dans `app_database_io.dart`
///     (fichier sur disque, isolate de fond). Ce fichier-ci reste volontairement
///     indépendant de `dart:io` pour rester testable et portable.
///   • Tests : `AppDatabase(NativeDatabase.memory())` (cf. `test/support/`).
///
/// MIGRATIONS
///   `schemaVersion == 1`. Toute évolution future **incrémente** cette version
///   et ajoute un `from1To2` etc. dans `onUpgrade`; une migration ne se réécrit
///   jamais rétroactivement, sinon les appareils déjà migrés divergent.
/// ============================================================================
@DriftDatabase(
  tables: <Type>[
    Stores,
    Subscriptions,
    Categories,
    Products,
    Stocks,
    Employees,
    Orders,
    OrderContents,
    Spendings,
    Withdrawals,
    SyncOperations,
    SyncCursors,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Construit la base sur l'exécuteur fourni (fichier en production,
  /// mémoire en test).
  AppDatabase(super.e);

  /// Version du schéma local. À incrémenter à chaque évolution de `tables/`.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          for (final String statement in _indexStatements) {
            await customStatement(statement);
          }
        },
        // Aucune migration `onUpgrade` à ce jour : la base n'a que la version 1.
        // Les migrations futures s'ajouteront ici, jamais en modifiant `onCreate`.
        beforeOpen: (OpeningDetails details) async {
          // WAL : lectures concurrentes (streams de l'UI) pendant une écriture
          // de synchronisation. Sur une base mémoire, SQLite ignore ce réglage.
          await customStatement('PRAGMA journal_mode = WAL');
          // Clés étrangères non déclarées au niveau SQL (cf. en-tête de
          // `tables/app_tables.dart`) : on fige explicitement le comportement
          // plutôt que de dépendre du défaut de la plateforme.
          await customStatement('PRAGMA foreign_keys = OFF');
        },
      );

  // ---------------------------------------------------------------------------
  // INDEX
  // ---------------------------------------------------------------------------
  //
  // Créés explicitement (et non par annotation) pour rester auditable et
  // pilotables en cas de besoin de `EXPLAIN QUERY PLAN`.
  //
  // Les index `_remote_id` sont UNIQUE et PARTIELS (`WHERE remote_id IS NOT
  // NULL`) : deux lignes locales distinctes peuvent coexister sans `remoteId`
  // (deux créations hors-ligne), mais jamais deux fois le même id serveur.
  static const List<String> _indexStatements = <String>[
    // Identités serveur
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_stores_remote_id ON stores (remote_id) WHERE remote_id IS NOT NULL',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_categories_remote_id ON categories (remote_id) WHERE remote_id IS NOT NULL',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_products_remote_id ON products (remote_id) WHERE remote_id IS NOT NULL',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_employees_remote_id ON employees (remote_id) WHERE remote_id IS NOT NULL',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_orders_remote_id ON orders (remote_id) WHERE remote_id IS NOT NULL',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_order_contents_remote_id ON order_contents (remote_id) WHERE remote_id IS NOT NULL',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_spendings_remote_id ON spendings (remote_id) WHERE remote_id IS NOT NULL',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_withdrawals_remote_id ON withdrawals (remote_id) WHERE remote_id IS NOT NULL',

    // Idempotence des ventes : un UUID client ne peut désigner qu'une commande.
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_orders_client_id ON orders (client_id)',

    // Clés de liaison (cf. §4 « clés étrangères logiques » de l'en-tête des tables)
    'CREATE INDEX IF NOT EXISTS idx_categories_store ON categories (store_local_id)',
    'CREATE INDEX IF NOT EXISTS idx_products_store ON products (store_local_id)',
    'CREATE INDEX IF NOT EXISTS idx_products_category ON products (category_local_id)',
    'CREATE INDEX IF NOT EXISTS idx_stocks_product ON stocks (product_local_id)',
    'CREATE INDEX IF NOT EXISTS idx_employees_store ON employees (store_local_id)',
    'CREATE INDEX IF NOT EXISTS idx_order_contents_order ON order_contents (order_local_id)',
    'CREATE INDEX IF NOT EXISTS idx_order_contents_product ON order_contents (product_local_id)',

    // Requêtes par période (écrans Dépenses / Retraits / Commandes)
    'CREATE INDEX IF NOT EXISTS idx_orders_store_created ON orders (store_local_id, created_at_ms)',
    'CREATE INDEX IF NOT EXISTS idx_spendings_store_created ON spendings (store_local_id, created_at_ms)',
    'CREATE INDEX IF NOT EXISTS idx_withdrawals_store_date ON withdrawals (store_local_id, date_ms)',

    // File de synchronisation : sélection des opérations dues, diagnostic
    'CREATE INDEX IF NOT EXISTS idx_sync_ops_due ON sync_operations (state, next_attempt_at_ms)',
    'CREATE INDEX IF NOT EXISTS idx_sync_ops_entity ON sync_operations (entity_type, entity_local_id)',
  ];
}
