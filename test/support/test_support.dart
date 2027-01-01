import 'package:drift/native.dart';

import 'package:mobile_store_app/core/data/local/app_database.dart';
import 'package:mobile_store_app/core/data/session/session_store.dart';

/// ============================================================================
/// SUPPORT DE TEST — utilitaires partagés par les tests du socle.
///
/// Aucun de ces utilitaires n'est exporté depuis `lib/` : ils ne font jamais
/// partie du binaire de production.
/// ============================================================================

/// Base Drift en mémoire, isolée par test.
///
/// `NativeDatabase.memory()` n'ouvre aucun fichier : le test est hermétique,
/// parallélisable, et ne laisse aucun résidu sur la machine.
AppDatabase createTestDatabase() => AppDatabase(NativeDatabase.memory());

/// Faux coffre sécurisé, en mémoire.
///
/// Permet de tester toute la logique de [SessionStore] sans plugin natif, donc
/// sans `TestWidgetsFlutterBinding` ni canal de plateforme.
class InMemoryKeyValueStore implements SecureKeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? initial])
      : values = <String, String>{...?initial};

  /// Contenu courant, exposé pour les assertions.
  final Map<String, String> values;

  /// Nombre d'écritures effectuées (vérifie l'atomicité « une seule écriture »).
  int writeCount = 0;

  /// Nombre de suppressions effectuées.
  int deleteCount = 0;

  /// Si `true`, toute opération lève : simule un Keystore indisponible.
  bool failOnAccess = false;

  @override
  Future<String?> read(String key) async {
    if (failOnAccess) throw StateError('coffre indisponible');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failOnAccess) throw StateError('coffre indisponible');
    writeCount++;
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failOnAccess) throw StateError('coffre indisponible');
    deleteCount++;
    values.remove(key);
  }
}
