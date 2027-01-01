import 'dart:convert';

import 'package:mobile_store_app/core/config/app_config.dart';

/// ============================================================================
/// API RESPONSE — réponse HTTP brute, décodée à la demande.
///
/// Reprise **à l'identique** de l'ancienne classe `ApiResponse`
/// (`lib/core/services/api_client.dart`, désormais supprimé), enrichie des
/// en-têtes de réponse : le moteur de synchronisation en aura besoin pour
/// respecter un en-tête `Retry-After` (lot L1).
///
/// Aucune règle métier ici : uniquement la lecture du contrat HTTP.
/// ============================================================================
class ApiResponse {
  const ApiResponse({
    required this.statusCode,
    required this.body,
    this.headers = const <String, String>{},
  });

  /// Code HTTP.
  final int statusCode;

  /// Corps brut (texte).
  final String body;

  /// En-têtes de réponse (clés normalisées en minuscules par `package:http`).
  final Map<String, String> headers;

  /// `true` pour un succès de lecture (200).
  bool get isOk => statusCode == AppConfig.statusOk;

  /// `true` pour une création (201).
  bool get isCreated => statusCode == AppConfig.statusCreated;

  /// `true` pour une suppression sans contenu (204).
  bool get isNoContent => statusCode == AppConfig.statusNoContent;

  /// `true` pour un abonnement expiré au sens strict (402).
  ///
  /// ⚠️ Correctif d'audit : l'ancienne implémentation confondait 401 (jeton
  /// invalide) et 402 (abonnement expiré), ce qui rendait tout rafraîchissement
  /// de jeton impossible à déclencher de façon fiable. La distinction est
  /// désormais faite dans [ApiClient] via `ApiErrorKind`.
  bool get isSubscriptionExpired =>
      statusCode == AppConfig.statusSubscriptionExpired;

  /// `true` en cas de conflit métier (rupture de stock).
  bool get isConflict => statusCode == AppConfig.statusConflict;

  /// Corps décodé (`null` si le corps est vide).
  ///
  /// Peut lever si le corps n'est pas du JSON : l'appelant décide (même
  /// comportement que les services historiques).
  dynamic get json => body.isEmpty ? null : jsonDecode(body);

  /// Corps décodé sous forme de map, ou `null`.
  Map<String, dynamic>? get jsonMap {
    final dynamic decoded = json;
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  /// Corps décodé sous forme de liste, ou `null`.
  List<dynamic>? get jsonList {
    final dynamic decoded = json;
    return decoded is List<dynamic> ? decoded : null;
  }

  /// Valeur d'un en-tête (insensible à la casse), ou `null`.
  String? header(String name) => headers[name.toLowerCase()];

  @override
  String toString() => 'ApiResponse(status: $statusCode, bytes: ${body.length})';
}
