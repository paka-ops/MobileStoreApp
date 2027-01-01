import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import 'app_database.dart';

/// ============================================================================
/// APP DATABASE (I/O) — ouverture de la base sur disque.
///
/// Fichier séparé volontairement : il est le **seul** endroit du socle qui
/// touche `dart:io` et `path_provider`. `app_database.dart` reste ainsi
/// indépendant de la plateforme, ce qui permet aux tests d'ouvrir une base
/// mémoire sans jamais charger ce fichier.
/// ============================================================================

/// Nom du fichier SQLite dans le répertoire de documents de l'application.
const String defaultDatabaseFileName = 'boutika.sqlite';

/// Retourne l'exécuteur de requêtes, ouvert paresseusement.
///
/// [LazyDatabase] est essentiel au démarrage : il ne touche pas le disque
/// avant la première requête. Construire [AppDatabase] au lancement de
/// l'application ne peut donc pas échouer ni bloquer le premier écran.
///
/// L'ouverture réelle s'exécute dans un **isolate de fond**
/// (`NativeDatabase.createInBackground`) : les requêtes SQLite ne bloquent
/// jamais le thread d'interface, même pendant un pull volumineux.
QueryExecutor openDatabaseConnection({String? overridePath}) {
  return LazyDatabase(() async {
    final String path;
    if (overridePath != null) {
      path = overridePath;
    } else {
      final Directory directory = await getApplicationDocumentsDirectory();
      path = '${directory.path}/$defaultDatabaseFileName';
    }
    return NativeDatabase.createInBackground(File(path));
  });
}

/// Ouvre la base applicative (production).
///
/// [overridePath] n'est prévu que pour les tests d'intégration sur fichier
/// temporaire ; la production laisse le défaut.
AppDatabase openAppDatabase({String? overridePath}) =>
    AppDatabase(openDatabaseConnection(overridePath: overridePath));
