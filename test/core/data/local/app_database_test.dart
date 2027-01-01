import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_store_app/core/data/local/app_database.dart';
import 'package:mobile_store_app/core/data/local/sync_enums.dart';

import '../../../support/test_support.dart';

/// ============================================================================
/// TESTS DU SCHÉMA LOCAL (lot L0).
///
/// Ce que l'on protège ici :
///   • la **stabilité des index d'énumération** persistés (`intEnum`) : une
///     réorganisation corromprait silencieusement les bases installées ;
///   • les **contraintes d'unicité** qui rendent l'idempotence possible
///     (`orders.client_id`) et évitent les doublons après pull
///     (`remote_id` unique et partiel) ;
///   • les **valeurs par défaut** (soft-delete) et la réactivité des streams.
/// ============================================================================
void main() {
  late AppDatabase db;

  setUp(() {
    db = createTestDatabase();
  });

  tearDown(() async {
    await db.close();
  });

  /// Insère une boutique minimale valide.
  Future<void> insertStore({required String localId, String? remoteId}) {
    return db.into(db.stores).insert(
          StoresCompanion.insert(
            localId: localId,
            remoteId: Value<String?>(remoteId),
            name: 'Boutique $localId',
            updatedAtMs: 1,
            syncStatus: SyncStatus.synced,
          ),
        );
  }

  /// Insère une commande minimale valide.
  Future<void> insertOrder({
    required String localId,
    required String clientId,
    String? remoteId,
  }) {
    return db.into(db.orders).insert(
          OrdersCompanion.insert(
            localId: localId,
            remoteId: Value<String?>(remoteId),
            storeLocalId: 'store-1',
            clientId: clientId,
            status: 'CREATED',
            createdAtMs: 1,
            updatedAtMs: 1,
            syncStatus: SyncStatus.pendingCreate,
          ),
        );
  }

  group('version de schéma', () {
    test('la base est en version 1', () {
      expect(db.schemaVersion, 1);
    });

    test('toutes les tables sont créées', () async {
      final List<QueryRow> rows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
          )
          .get();
      final Set<String> tableNames =
          rows.map((QueryRow row) => row.read<String>('name')).toSet();

      expect(
        tableNames,
        containsAll(<String>[
          'stores',
          'subscriptions',
          'categories',
          'products',
          'stocks',
          'employees',
          'orders',
          'order_contents',
          'spendings',
          'withdrawals',
          'sync_operations',
          'sync_cursors',
        ]),
      );
    });

    test('les index critiques existent', () async {
      final List<QueryRow> rows =
          await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get();
      final Set<String> indexNames =
          rows.map((QueryRow row) => row.read<String>('name')).toSet();

      expect(indexNames, contains('idx_orders_client_id'));
      expect(indexNames, contains('idx_stores_remote_id'));
      expect(indexNames, contains('idx_sync_ops_due'));
      expect(indexNames, contains('idx_spendings_store_created'));
    });
  });

  group('stabilité des énumérations persistées par index', () {
    test('SyncStatus conserve ses index de stockage', () {
      // ⚠️ Ces valeurs sont écrites dans les bases installées : elles ne
      // doivent JAMAIS changer. On n'ajoute qu'à la fin.
      expect(SyncStatus.synced.index, 0);
      expect(SyncStatus.pendingCreate.index, 1);
      expect(SyncStatus.pendingUpdate.index, 2);
      expect(SyncStatus.pendingDelete.index, 3);
      expect(SyncStatus.failed.index, 4);
      expect(SyncStatus.conflict.index, 5);
    });

    test('OperationState conserve ses index de stockage', () {
      expect(OperationState.pending.index, 0);
      expect(OperationState.inflight.index, 1);
      expect(OperationState.failed.index, 2);
      expect(OperationState.dead.index, 3);
      expect(OperationState.blocked.index, 4);
      expect(OperationState.conflict.index, 5);
    });
  });

  group('valeurs par défaut et lecture', () {
    test('isDeleted vaut false par défaut et syncStatus est relu correctement',
        () async {
      await insertStore(localId: 'local-a');

      final StoreRow row = await db.stores.select().getSingle();

      expect(row.isDeleted, isFalse);
      expect(row.syncStatus, SyncStatus.synced);
      expect(row.remoteId, isNull);
      expect(row.updatedAtMs, 1);
    });

    test('les dates sont stockées en entiers UTC (aucune colonne DateTime)',
        () async {
      final int nowMs = DateTime.utc(2027, 1, 1, 9, 30).millisecondsSinceEpoch;
      await insertOrder(localId: 'o1', clientId: 'c1');
      await db.into(db.spendings).insert(
            SpendingsCompanion.insert(
              localId: 's1',
              storeLocalId: 'store-1',
              price: const Value<double>(2500),
              createdAtMs: nowMs,
              updatedAtMs: nowMs,
              syncStatus: SyncStatus.pendingCreate,
            ),
          );

      final SpendingRow spending = await db.spendings.select().getSingle();
      expect(spending.createdAtMs, nowMs);
    });
  });

  group('contraintes d\'unicité (idempotence)', () {
    test('deux commandes ne peuvent pas partager le même clientId', () async {
      await insertOrder(localId: 'o1', clientId: 'client-uuid');

      await expectLater(
        insertOrder(localId: 'o2', clientId: 'client-uuid'),
        throwsA(
          predicate<Object>(
            (Object error) => error.toString().toUpperCase().contains('UNIQUE'),
            'une erreur UNIQUE',
          ),
        ),
      );
    });

    test('plusieurs lignes sans remoteId coexistent (créations hors-ligne)',
        () async {
      await insertStore(localId: 'a');
      await insertStore(localId: 'b');

      expect((await db.stores.select().get()).length, 2);
    });

    test('un même remoteId ne peut pas être présent deux fois (doublon de pull)',
        () async {
      await insertStore(localId: 'a', remoteId: 'remote-1');

      await expectLater(
        insertStore(localId: 'b', remoteId: 'remote-1'),
        throwsA(
          predicate<Object>(
            (Object error) => error.toString().toUpperCase().contains('UNIQUE'),
            'une erreur UNIQUE',
          ),
        ),
      );
    });
  });

  group('réactivité (SSOT)', () {
    test('le stream des boutiques émet après une écriture locale', () async {
      final Completer<List<StoreRow>> afterInsert = Completer<List<StoreRow>>();

      // `watch()` émet l'état courant à l'abonnement : on ignore cette première
      // émission pour ne tester que la suivante, déclenchée par l'écriture.
      final StreamSubscription<List<StoreRow>> subscription = db
          .stores
          .select()
          .watch()
          .skip(1)
          .listen((List<StoreRow> rows) {
        if (!afterInsert.isCompleted) afterInsert.complete(rows);
      });

      // État initial : vide.
      expect(await db.stores.select().get(), isEmpty);

      await insertStore(localId: 'local-a');

      final List<StoreRow> rows =
          await afterInsert.future.timeout(const Duration(seconds: 5));
      expect(rows.length, 1);
      expect(rows.single.localId, 'local-a');

      await subscription.cancel();
    });
  });

  group('file de synchronisation', () {
    test('l\'identifiant auto-incrémenté donne l\'ordre chronologique',
        () async {
      for (int i = 0; i < 3; i++) {
        await db.into(db.syncOperations).insert(
              SyncOperationsCompanion.insert(
                entityType: SyncEntityType.spending,
                entityLocalId: 'spending-$i',
                operation: SyncOperationKind.create,
                payload: '{}',
                idempotencyKey: 'key-$i',
                state: OperationState.pending,
                nextAttemptAtMs: 0,
                createdAtMs: i,
              ),
            );
      }

      // Requête SQL explicite : c'est exactement la sélection ordonnée que le
      // moteur utilisera (`ORDER BY id ASC`), on la teste donc telle quelle.
      final List<QueryRow> rows = await db
          .customSelect('SELECT id, entity_local_id FROM sync_operations ORDER BY id ASC')
          .get();

      expect(
        rows.map((QueryRow row) => row.read<String>('entity_local_id')).toList(),
        <String>['spending-0', 'spending-1', 'spending-2'],
      );
      // Les identifiants sont strictement croissants.
      final List<int> ids =
          rows.map((QueryRow row) => row.read<int>('id')).toList();
      for (int i = 1; i < ids.length; i++) {
        expect(ids[i], greaterThan(ids[i - 1]));
      }
    });

    test('l\'état et le type d\'entité sont relus à l\'identique', () async {
      await db.into(db.syncOperations).insert(
            SyncOperationsCompanion.insert(
              entityType: SyncEntityType.order,
              entityLocalId: 'order-1',
              operation: SyncOperationKind.delete,
              payload: '{"a":1}',
              idempotencyKey: 'key',
              state: OperationState.blocked,
              nextAttemptAtMs: 12345,
              createdAtMs: 1,
            ),
          );

      final SyncOperationRow row = await db.syncOperations.select().getSingle();

      expect(row.entityType, SyncEntityType.order);
      expect(row.operation, SyncOperationKind.delete);
      expect(row.state, OperationState.blocked);
      expect(row.attemptCount, 0);
      expect(row.nextAttemptAtMs, 12345);
      expect(row.dependsOnId, isNull);
    });
  });

  group('prédicats du vocabulaire de synchronisation', () {
    test('isPendingSyncStatus identifie les mutations non confirmées', () {
      expect(isPendingSyncStatus(SyncStatus.pendingCreate), isTrue);
      expect(isPendingSyncStatus(SyncStatus.pendingUpdate), isTrue);
      expect(isPendingSyncStatus(SyncStatus.pendingDelete), isTrue);
      expect(isPendingSyncStatus(SyncStatus.synced), isFalse);
      expect(isPendingSyncStatus(SyncStatus.conflict), isFalse);
    });

    test('seules les entités du noyau métier sont écrivables hors-ligne', () {
      expect(isOfflineWritable(SyncEntityType.order), isTrue);
      expect(isOfflineWritable(SyncEntityType.spending), isTrue);
      expect(isOfflineWritable(SyncEntityType.withdrawal), isTrue);
      expect(isOfflineWritable(SyncEntityType.stock), isTrue);
      expect(isOfflineWritable(SyncEntityType.store), isFalse);
      expect(isOfflineWritable(SyncEntityType.employee), isFalse);
    });
  });
}
