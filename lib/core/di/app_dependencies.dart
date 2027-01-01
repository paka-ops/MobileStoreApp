import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import 'package:mobile_store_app/core/data/local/app_database.dart';
import 'package:mobile_store_app/core/data/local/app_database_io.dart';
import 'package:mobile_store_app/core/data/remote/api_client.dart';
import 'package:mobile_store_app/core/data/session/session_store.dart';

/// ============================================================================
/// APP DEPENDENCIES — conteneur d'injection du socle offline-first.
///
/// L'audit relevait l'absence totale de DI : les contrôleurs faisaient
/// `service ?? XService()` et les gros écrans instanciaient les services
/// directement (9 fois dans `store_detail_screen.dart`). Impossible, dans ces
/// conditions, de substituer une base mémoire ou un serveur factice en test.
///
/// Choix assumé : **aucun package de DI** (ni `get_it`, ni `provider`, ni
/// `riverpod`). Le dépôt n'en utilise aucun et sa convention est
/// `ChangeNotifier` + constructeur explicite. Un [InheritedWidget] suffit et
/// reste idiomatique.
///
/// PORTÉE : ce conteneur expose le **socle** (base, transport, session). Les
/// repositories et le moteur de synchronisation s'y ajouteront aux lots L1–L2,
/// et seront exposés aux écrans via ce même scope.
/// ============================================================================
class AppDependencies {
  AppDependencies({
    required this.database,
    required this.sessionStore,
    required this.apiClient,
    required this.httpClient,
  });

  /// Construit le socle applicatif.
  ///
  /// **Ne touche ni au disque ni au réseau** : la base est paresseuse
  /// (`LazyDatabase`) et le coffre sécurisé n'est lu qu'au premier accès. Cet
  /// appel est donc sûr au démarrage, et ne peut pas retarder le premier
  /// écran — exigence de fluidité reprise de la documentation officielle.
  ///
  /// Les paramètres optionnels existent pour les tests d'intégration et pour
  /// les futurs points d'entrée (widget preview).
  factory AppDependencies.create({
    http.Client? httpClient,
    AppDatabase? database,
    SessionStore? sessionStore,
  }) {
    final SessionStore sessions = sessionStore ??
        SessionStore(store: FlutterSecureKeyValueStore());
    final http.Client client = httpClient ?? http.Client();

    return AppDependencies(
      database: database ?? openAppDatabase(),
      sessionStore: sessions,
      httpClient: client,
      apiClient: ApiClient(
        httpClient: client,
        // Le jeton est relu à chaque requête : un rafraîchissement en cours de
        // file est donc pris en compte sans reconstruire le client.
        tokenProvider: sessions.readToken,
      ),
    );
  }

  /// Base locale, source de vérité de l'interface.
  final AppDatabase database;

  /// Session persistée (jeton + profil).
  final SessionStore sessionStore;

  /// Transport HTTP unique.
  final ApiClient apiClient;

  /// Transport possédé par ce conteneur (fermé par [dispose]).
  final http.Client httpClient;

  /// Libère les ressources détenues. À appeler uniquement à l'arrêt de
  /// l'application ou à la fin d'un test.
  Future<void> dispose() async {
    apiClient.close();
    await database.close();
  }

  // ---------------------------------------------------------------------------
  // Accès depuis l'arbre de widgets
  // ---------------------------------------------------------------------------

  /// Dépendances du scope le plus proche.
  ///
  /// Lève une erreur explicite si l'application n'est pas enveloppée dans un
  /// [AppScope] : un `null` silencieux produirait un échec bien plus obscur.
  static AppDependencies of(BuildContext context) {
    final AppScope? scope = maybeOf(context);
    if (scope == null) {
      throw StateError(
        'AppDependencies.of() appelé hors de tout AppScope. '
        'Enveloppez l\'application dans AppScope(dependencies: ...) '
        '(cf. lib/main.dart).',
      );
    }
    return scope.dependencies;
  }

  /// Variante non lançante, pour les widgets susceptibles de vivre hors scope
  /// (widget preview, tests de composant isolés).
  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();
}

/// Expose [AppDependencies] à l'arbre de widgets.
///
/// `updateShouldNotify` renvoie `false` : le conteneur est immuable pour la
/// durée de vie de l'application, reconstruire les dépendants de l'`InheritedWidget`
/// serait du travail inutile.
class AppScope extends InheritedWidget {
  const AppScope({
    required this.dependencies,
    required super.child,
    super.key,
  });

  /// Socle exposé aux widgets.
  final AppDependencies dependencies;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      oldWidget.dependencies != dependencies;
}
