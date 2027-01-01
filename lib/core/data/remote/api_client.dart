import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:mobile_store_app/core/config/app_config.dart';
import 'package:mobile_store_app/core/data/remote/api_response.dart';
import 'package:mobile_store_app/core/data/remote/api_result.dart';

/// Fournit le jeton d'authentification courant, ou `null` s'il n'y en a pas.
///
/// Fonction plutôt que valeur : le jeton peut changer (rafraîchissement,
/// déconnexion) entre deux appels, y compris pendant l'exécution d'une file.
typedef TokenProvider = Future<String?> Function();

/// ============================================================================
/// API CLIENT — transport HTTP unique de l'application (réhabilité au lot L0).
///
/// Ce composant existait déjà mais n'était branché nulle part : les 9 services
/// appelaient `http.get/post/…` en direct. Il devient désormais le **seul**
/// point de sortie réseau, avec trois garanties qui conditionnent tout le
/// reste de la migration :
///
///   1. **Transport injecté** (`http.Client`) : testable avec `MockClient`,
///      sans réseau ni mock de plateforme.
///   2. **Aucune dépendance à `BuildContext`** : la couche données ne connaît
///      plus l'UI, donc les services peuvent être testés en isolation.
///   3. **Issue typée** ([ApiResult]) au lieu d'un `statusCode` à interpréter
///      et d'exceptions avalées : le moteur de synchronisation sait s'il doit
///      réessayer, rafraîchir le jeton ou s'arrêter.
///
/// CE QU'IL NE FAIT **PAS** (délibérément) :
///   • pas de retry ni de backoff → c'est le rôle du moteur (lot L1) ;
///   • pas de rafraîchissement de jeton → idem ;
///   • pas de cache → la base locale est la seule source de vérité ;
///   • pas de message utilisateur → aucune dépendance à l'UI.
/// ============================================================================
class ApiClient {
  ApiClient({
    required http.Client httpClient,
    this.baseUrl = AppConfig.apiBaseUrl,
    TokenProvider? tokenProvider,
    this.defaultTimeout = AppConfig.timeoutStandard,
    this.logRequests = false,
  })  : _httpClient = httpClient,
        _tokenProvider = tokenProvider;

  /// Client HTTP injecté (jamais instancié ici : son cycle de vie appartient
  /// à l'appelant, qui doit pouvoir le fermer).
  final http.Client _httpClient;

  /// Racine des endpoints, **sans slash final** (ex. `https://host/api`).
  final String baseUrl;

  /// Source du jeton d'authentification.
  final TokenProvider? _tokenProvider;

  /// Délai appliqué lorsqu'un appel n'en précise pas un.
  final Duration defaultTimeout;

  /// Journalise méthode + chemin (jamais les en-têtes ni le corps : le jeton
  /// ne doit pas fuiter dans les logs).
  final bool logRequests;

  // ---------------------------------------------------------------------------
  // URL
  // ---------------------------------------------------------------------------

  /// Construit l'URI d'un chemin relatif avec une éventuelle chaîne de requête.
  ///
  /// Les valeurs sont **encodées** par `Uri.replace`, ce qui corrige un défaut
  /// historique : les services concaténaient `toIso8601String()` (contenant
  /// `:` et `+`) directement dans l'URL. Les entrées dont la valeur est `null`
  /// sont omises, ce qui produit des endpoints propres (`?storeId=x` et non
  /// `?storeId=x&startDate=null`).
  Uri uri(String path, {Map<String, String?>? query}) {
    final Uri base = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return base;

    final Map<String, String> merged = <String, String>{
      ...base.queryParameters,
      for (final MapEntry<String, String?> entry in query.entries)
        if (entry.value != null) entry.key: entry.value!,
    };
    return base.replace(queryParameters: merged);
  }

  // ---------------------------------------------------------------------------
  // En-têtes
  // ---------------------------------------------------------------------------

  /// En-tête d'authentification, omis lorsque le jeton est absent
  /// (comportement historique conservé : jamais de `Bearer null`).
  static Map<String, String> authHeaders(String? token) => <String, String>{
        if (token != null && token.isNotEmpty)
          AppConfig.authorizationHeader: '${AppConfig.bearerPrefix} $token',
      };

  /// En-tête d'authentification + corps JSON.
  static Map<String, String> jsonHeaders(String? token) => <String, String>{
        ...authHeaders(token),
        'content-type': 'application/json',
      };

  /// En-tête de formulaire encodé (route de connexion).
  static Map<String, String> formHeaders({String? token}) => <String, String>{
        ...authHeaders(token),
        'content-type': 'application/x-www-form-urlencoded',
      };

  // ---------------------------------------------------------------------------
  // Verbes
  // ---------------------------------------------------------------------------

  /// `GET path`
  Future<ApiResult<ApiResponse>> get(
    String path, {
    Map<String, String?>? query,
    Map<String, String>? headers,
    Duration? timeout,
    bool authenticated = true,
  }) =>
      _send(
        method: 'GET',
        path: path,
        query: query,
        headers: headers,
        timeout: timeout,
        authenticated: authenticated,
      );

  /// `POST path` avec un corps JSON (ou déjà encodé).
  Future<ApiResult<ApiResponse>> post(
    String path, {
    Object? body,
    Map<String, String?>? query,
    Map<String, String>? headers,
    Duration? timeout,
    bool authenticated = true,
  }) =>
      _send(
        method: 'POST',
        path: path,
        body: body,
        query: query,
        headers: headers,
        timeout: timeout,
        authenticated: authenticated,
      );

  /// `PATCH path` avec un corps JSON.
  Future<ApiResult<ApiResponse>> patch(
    String path, {
    Object? body,
    Map<String, String?>? query,
    Map<String, String>? headers,
    Duration? timeout,
    bool authenticated = true,
  }) =>
      _send(
        method: 'PATCH',
        path: path,
        body: body,
        query: query,
        headers: headers,
        timeout: timeout,
        authenticated: authenticated,
      );

  /// `PUT path` avec un corps JSON.
  Future<ApiResult<ApiResponse>> put(
    String path, {
    Object? body,
    Map<String, String?>? query,
    Map<String, String>? headers,
    Duration? timeout,
    bool authenticated = true,
  }) =>
      _send(
        method: 'PUT',
        path: path,
        body: body,
        query: query,
        headers: headers,
        timeout: timeout,
        authenticated: authenticated,
      );

  /// `DELETE path`.
  Future<ApiResult<ApiResponse>> delete(
    String path, {
    Object? body,
    Map<String, String?>? query,
    Map<String, String>? headers,
    Duration? timeout,
    bool authenticated = true,
  }) =>
      _send(
        method: 'DELETE',
        path: path,
        body: body,
        query: query,
        headers: headers,
        timeout: timeout,
        authenticated: authenticated,
      );

  /// Ferme le transport sous-jacent. À appeler à la fin du cycle de vie.
  void close() => _httpClient.close();

  // ---------------------------------------------------------------------------
  // Cœur
  // ---------------------------------------------------------------------------

  Future<ApiResult<ApiResponse>> _send({
    required String method,
    required String path,
    Object? body,
    Map<String, String?>? query,
    Map<String, String>? headers,
    Duration? timeout,
    required bool authenticated,
  }) async {
    final Uri target = uri(path, query: query);
    final Duration effectiveTimeout = timeout ?? defaultTimeout;

    // Encodage hors du `try` : une erreur de sérialisation est un bug de
    // programmation, pas une panne réseau. Elle ne doit pas être maquillée en
    // « échec transitoire » et déclencher des réessais inutiles.
    final String? encodedBody = _encodeBody(body);

    final String? token = authenticated ? await _readToken() : null;
    final Map<String, String> requestHeaders = <String, String>{
      ...?headers,
      if (encodedBody != null && !(headers?.containsKey('content-type') ?? false))
        'content-type': 'application/json',
      ...authHeaders(token),
    };

    if (logRequests) {
      // Chemin + méthode uniquement : jamais le jeton, jamais le corps.
      // ignore: avoid_print
      print('[ApiClient] $method ${target.path}');
    }

    try {
      final http.Response response = await _dispatch(
        method: method,
        target: target,
        headers: requestHeaders,
        body: encodedBody,
      ).timeout(effectiveTimeout);

      return _interpret(response);
    } on TimeoutException catch (error) {
      return ApiFailure<ApiResponse>(
        kind: ApiErrorKind.transient,
        message: 'Délai dépassé (${effectiveTimeout.inSeconds}s) sur $method $path',
        cause: error,
      );
    } on http.ClientException catch (error) {
      // Coupure réseau, DNS, connexion refusée : par définition rejouable.
      return ApiFailure<ApiResponse>(
        kind: ApiErrorKind.transient,
        message: 'Connexion impossible sur $method $path : ${error.message}',
        cause: error,
      );
    } catch (error) {
      // Tout autre incident de transport est traité comme transitoire : il vaut
      // mieux réessayer une fois de trop que perdre une vente saisie hors-ligne.
      return ApiFailure<ApiResponse>(
        kind: ApiErrorKind.transient,
        message: 'Échec du transport sur $method $path',
        cause: error,
      );
    }
  }

  Future<http.Response> _dispatch({
    required String method,
    required Uri target,
    required Map<String, String> headers,
    String? body,
  }) {
    switch (method) {
      case 'GET':
        return _httpClient.get(target, headers: headers);
      case 'POST':
        return _httpClient.post(target, headers: headers, body: body);
      case 'PATCH':
        return _httpClient.patch(target, headers: headers, body: body);
      case 'PUT':
        return _httpClient.put(target, headers: headers, body: body);
      case 'DELETE':
        return _httpClient.delete(target, headers: headers, body: body);
      default:
        throw ArgumentError.value(method, 'method', 'Verbe HTTP non supporté');
    }
  }

  /// Traduit une réponse HTTP en [ApiResult], en appliquant la classification
  /// des erreurs (cf. en-tête de `api_result.dart`).
  ApiResult<ApiResponse> _interpret(http.Response response) {
    final ApiResponse apiResponse = ApiResponse(
      statusCode: response.statusCode,
      body: response.body,
      headers: response.headers,
    );
    final int status = response.statusCode;

    if (status >= 200 && status < 300) {
      return ApiSuccess<ApiResponse>(
        data: apiResponse,
        statusCode: status,
      );
    }

    // 401 : jeton absent/invalide/expiré → rafraîchir, jamais « abonnement expiré ».
    if (status == AppConfig.statusUnauthorized) {
      return ApiFailure<ApiResponse>(
        kind: ApiErrorKind.unauthorized,
        message: 'Session invalide ou expirée',
        statusCode: status,
      );
    }

    if (status == AppConfig.statusSubscriptionExpired) {
      return ApiFailure<ApiResponse>(
        kind: ApiErrorKind.subscriptionExpired,
        message: 'Abonnement expiré',
        statusCode: status,
      );
    }

    if (status == AppConfig.statusConflict) {
      return ApiFailure<ApiResponse>(
        kind: ApiErrorKind.conflict,
        message: 'Conflit métier signalé par le serveur',
        statusCode: status,
      );
    }

    // 408 (délai serveur) et 429 (trop de requêtes) : rejouables.
    if (status == 408 || status == 429 || status >= 500) {
      return ApiFailure<ApiResponse>(
        kind: ApiErrorKind.transient,
        message: 'Erreur serveur temporaire ($status)',
        statusCode: status,
        retryAfter: _parseRetryAfter(
          response.headers['retry-after'],
        ),
      );
    }

    // Tout le reste (400, 403, 404, 422, 3xx inattendu) : définitif.
    return ApiFailure<ApiResponse>(
      kind: ApiErrorKind.definitive,
      message: 'Requête refusée par le serveur ($status)',
      statusCode: status,
    );
  }

  /// Sérialise [body] en JSON si nécessaire.
  ///
  /// Une `String` est considérée comme déjà encodée (compatibilité avec le
  /// corps form-urlencoded de la route de connexion).
  String? _encodeBody(Object? body) {
    if (body == null) return null;
    if (body is String) return body;
    return jsonEncode(body);
  }

  /// Lit l'en-tête `Retry-After` (forme « secondes » uniquement).
  ///
  /// La forme « HTTP-date » n'est volontairement pas interprétée : elle
  /// dépendrait de l'horloge de l'appareil, qui peut être fausse — un backoff
  /// exponentiel borné est plus sûr qu'une date absolue non fiable.
  /// Une valeur absente, non numérique ou négative est ignorée.
  static Duration? _parseRetryAfter(String? rawValue) {
    if (rawValue == null) return null;
    final int? seconds = int.tryParse(rawValue.trim());
    if (seconds == null || seconds <= 0) return null;
    return Duration(seconds: seconds);
  }

  Future<String?> _readToken() async {
    final TokenProvider? provider = _tokenProvider;
    if (provider == null) return null;
    return provider();
  }
}
