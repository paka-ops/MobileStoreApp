import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mobile_store_app/core/data/remote/api_client.dart';
import 'package:mobile_store_app/core/data/remote/api_response.dart';
import 'package:mobile_store_app/core/data/remote/api_result.dart';

/// ============================================================================
/// TESTS DU TRANSPORT HTTP (lot L0).
///
/// Le point le plus important de ce fichier est la **classification des
/// erreurs** : c'est elle qui décidera, au lot L1, si une opération de la file
/// est réessayée (transitoire), abandonnée (`dead`), suspendue (401/402) ou
/// arbitrée par le serveur (409).
///
/// Aucun réseau réel n'est utilisé : `MockClient` intercepte tout.
/// ============================================================================
void main() {
  /// Construit un client de test sur un gestionnaire donné.
  ApiClient clientWith(
    Future<http.Response> Function(http.Request request) handler, {
    TokenProvider? tokenProvider,
    Duration timeout = const Duration(milliseconds: 300),
  }) {
    return ApiClient(
      httpClient: MockClient(handler),
      baseUrl: 'https://api.test',
      tokenProvider: tokenProvider,
      defaultTimeout: timeout,
    );
  }

  /// Client renvoyant toujours [status] avec [body].
  ApiClient clientReturning(
    int status, {
    String body = '{}',
    Map<String, String> headers = const <String, String>{},
    TokenProvider? tokenProvider,
  }) {
    return clientWith(
      (http.Request request) async =>
          http.Response(body, status, headers: headers),
      tokenProvider: tokenProvider,
    );
  }

  // ---------------------------------------------------------------------------
  // URL
  // ---------------------------------------------------------------------------

  group('construction d\'URL', () {
    test('concatène le chemin à la base', () {
      final ApiClient client = clientReturning(200);
      expect(
        client.uri('/v1/stores').toString(),
        'https://api.test/v1/stores',
      );
    });

    test('encode les valeurs de requête et omet les null', () {
      final ApiClient client = clientReturning(200);

      final Uri uri = client.uri(
        '/v1/spending',
        query: <String, String?>{
          'storeId': 'store 1',
          'startDate': '2027-01-01T00:00:00.000Z',
          'endDate': null,
        },
      );

      expect(uri.queryParameters['storeId'], 'store 1');
      expect(uri.queryParameters['startDate'], '2027-01-01T00:00:00.000Z');
      // Les `:` du format ISO sont encodés, la requête reste valide.
      expect(uri.toString(), isNot(contains('endDate')));
      expect(uri.path, '/v1/spending');
    });

    test('conserve une requête déjà présente dans la base', () {
      final ApiClient client = ApiClient(
        httpClient: MockClient((http.Request r) async => http.Response('{}', 200)),
        baseUrl: 'https://api.test',
      );

      final Uri uri = client.uri('/v1/x?storeId=a', query: <String, String?>{
        'startDate': 'd',
      });

      expect(uri.queryParameters['storeId'], 'a');
      expect(uri.queryParameters['startDate'], 'd');
    });
  });

  // ---------------------------------------------------------------------------
  // En-têtes
  // ---------------------------------------------------------------------------

  group('authentification', () {
    test('envoie le jeton fourni par le TokenProvider', () async {
      String? seen;
      final ApiClient client = clientWith(
        (http.Request request) async {
          seen = request.headers['Authorization'] ??
              request.headers['authorization'];
          return http.Response('{"ok":true}', 200);
        },
        tokenProvider: () async => 'jeton-123',
      );

      final ApiResult<ApiResponse> result = await client.get('/v1/stores');

      expect(result.isSuccess, isTrue);
      expect(seen, 'Bearer jeton-123');
    });

    test('n\'envoie aucun en-tête sans jeton (jamais « Bearer null »)', () async {
      Map<String, String>? headers;
      final ApiClient client = clientWith(
        (http.Request request) async {
          headers = request.headers;
          return http.Response('{}', 200);
        },
        tokenProvider: () async => null,
      );

      await client.get('/v1/stores');

      expect(headers, isNotNull);
      expect(
        headers!.keys
            .map((String key) => key.toLowerCase())
            .contains('authorization'),
        isFalse,
      );
    });

    test('authenticated: false n\'envoie pas le jeton (route publique)', () async {
      bool hasAuthHeader = true;
      final ApiClient client = clientWith(
        (http.Request request) async {
          hasAuthHeader = request.headers.keys
              .map((String key) => key.toLowerCase())
              .contains('authorization');
          return http.Response('{"jwtToken":"t"}', 200);
        },
        tokenProvider: () async => 'jeton-123',
      );

      await client.post('/login', body: 'username=a&password=b',
          authenticated: false);

      expect(hasAuthHeader, isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  // Corps
  // ---------------------------------------------------------------------------

  group('corps de requête', () {
    test('sérialise une map en JSON avec content-type', () async {
      String? body;
      String? contentType;
      final ApiClient client = clientWith((http.Request request) async {
        body = request.body;
        contentType = request.headers['content-type'] ??
            request.headers['Content-Type'];
        return http.Response('{"ok":true}', 201);
      });

      await client.post('/v1/spending', body: <String, dynamic>{'price': 10});

      expect(jsonDecode(body!), <String, dynamic>{'price': 10});
      expect(contentType, 'application/json');
    });

    test('transmet une String déjà encodée telle quelle (form-urlencoded)',
        () async {
      String? body;
      final ApiClient client = clientWith((http.Request request) async {
        body = request.body;
        return http.Response('{}', 200);
      });

      await client.post(
        '/login',
        body: 'username=admin&password=secret',
        headers: ApiClient.formHeaders(),
      );

      expect(body, 'username=admin&password=secret');
    });

    test('un corps non sérialisable est un bug de programmation, pas une panne',
        () async {
      final ApiClient client = clientReturning(200);

      // `jsonEncode` refuse NaN : l'erreur doit remonter, elle ne doit pas être
      // convertie en « échec transitoire » (qui déclencherait 8 réessais).
      await expectLater(
        client.post('/v1/x', body: <String, dynamic>{'price': double.nan}),
        throwsA(isA<JsonUnsupportedObjectError>()),
      );
    });

    test('DELETE transmet un corps (usage historique de l\'API)', () async {
      String? body;
      final ApiClient client = clientWith((http.Request request) async {
        body = request.body;
        return http.Response('', 204);
      });

      final ApiResult<ApiResponse> result =
          await client.delete('/v1/x', body: <String, dynamic>{'id': '1'});

      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull!.statusCode, 204);
      expect(jsonDecode(body!), <String, dynamic>{'id': '1'});
    });
  });

  // ---------------------------------------------------------------------------
  // Classification des réponses
  // ---------------------------------------------------------------------------

  group('succès', () {
    test('200 renvoie ApiSuccess et un corps décodable', () async {
      final ApiClient client =
          clientReturning(200, body: '{"Stores":[{"id":"1"}]}');

      final ApiResult<ApiResponse> result = await client.get('/v1/stores');

      expect(result, isA<ApiSuccess<ApiResponse>>());
      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull!.statusCode, 200);
      expect(result.dataOrNull!.jsonMap, isNotNull);
      expect(result.failureOrNull, isNull);
    });

    test('204 sans corps est un succès', () async {
      final ApiClient client = clientReturning(204, body: '');

      final ApiResult<ApiResponse> result = await client.delete('/v1/stores/1');

      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull!.body, isEmpty);
      expect(result.dataOrNull!.isNoContent, isTrue);
    });

    test('201 création', () async {
      final ApiClient client = clientReturning(201, body: '{"id":"1"}');
      final ApiResult<ApiResponse> result = await client.post('/v1/stores');

      expect(result.dataOrNull!.isCreated, isTrue);
    });
  });

  group('classification des échecs', () {
    test('401 → unauthorized (jamais « abonnement expiré »)', () async {
      final ApiResult<ApiResponse> result =
          await clientReturning(401).get('/v1/stores');

      final ApiFailure<ApiResponse> failure = result.failureOrNull!;
      expect(failure.kind, ApiErrorKind.unauthorized);
      expect(failure.isRetryable, isFalse);
      expect(failure.statusCode, 401);
    });

    test('402 → subscriptionExpired (file en pause, pas d\'abandon)', () async {
      final ApiResult<ApiResponse> result =
          await clientReturning(402).get('/v1/orders');

      final ApiFailure<ApiResponse> failure = result.failureOrNull!;
      expect(failure.kind, ApiErrorKind.subscriptionExpired);
      expect(failure.isRetryable, isFalse);
    });

    test('409 → conflict (le serveur arbitre)', () async {
      final ApiResult<ApiResponse> result = await clientReturning(409, body: '{}')
          .post('/v1/orderContents');

      final ApiFailure<ApiResponse> failure = result.failureOrNull!;
      expect(failure.kind, ApiErrorKind.conflict);
      expect(failure.isRetryable, isFalse);
    });

    test('400 et 422 → definitive', () async {
      for (final int status in <int>[400, 403, 404, 422]) {
        final ApiResult<ApiResponse> result =
            await clientReturning(status).post('/v1/x');
        expect(
          result.failureOrNull!.kind,
          ApiErrorKind.definitive,
          reason: 'statut $status',
        );
        expect(result.failureOrNull!.isRetryable, isFalse);
      }
    });

    test('500, 502, 503, 408 et 429 → transitoire (donc réessayable)', () async {
      for (final int status in <int>[408, 429, 500, 502, 503]) {
        final ApiResult<ApiResponse> result =
            await clientReturning(status).post('/v1/x');
        expect(
          result.failureOrNull!.kind,
          ApiErrorKind.transient,
          reason: 'statut $status',
        );
        expect(result.failureOrNull!.isRetryable, isTrue);
      }
    });

    test('Retry-After est restitué sur un échec transitoire', () async {
      final ApiClient client = clientReturning(
        503,
        headers: <String, String>{'retry-after': '30'},
      );

      final ApiResult<ApiResponse> result = await client.get('/v1/x');
      final ApiFailure<ApiResponse> failure = result.failureOrNull!;

      expect(result.dataOrNull, isNull);
      expect(failure.statusCode, 503);
      expect(failure.retryAfter, const Duration(seconds: 30));
    });

    test('Retry-After absent ou invalide est ignoré, jamais deviné', () async {
      final ApiResult<ApiResponse> withoutHeader =
          await clientReturning(503).get('/v1/x');
      expect(withoutHeader.failureOrNull!.retryAfter, isNull);

      final ApiResult<ApiResponse> malformed = await clientReturning(
        429,
        headers: <String, String>{'retry-after': 'Wed, 21 Oct 2027 07:28:00 GMT'},
      ).get('/v1/x');
      // Forme HTTP-date non fiable (horloge de l'appareil) : ignorée.
      expect(malformed.failureOrNull!.retryAfter, isNull);
      expect(malformed.failureOrNull!.kind, ApiErrorKind.transient);
    });
  });

  group('pannes de transport', () {
    test('timeout → transitoire, sans code HTTP', () async {
      final ApiClient client = clientWith(
        (http.Request request) async {
          await Future<void>.delayed(const Duration(seconds: 2));
          return http.Response('{}', 200);
        },
        timeout: const Duration(milliseconds: 50),
      );

      final ApiResult<ApiResponse> result = await client.get('/v1/stores');

      final ApiFailure<ApiResponse> failure = result.failureOrNull!;
      expect(failure.kind, ApiErrorKind.transient);
      expect(failure.statusCode, isNull);
      expect(failure.message, contains('Délai dépassé'));
    });

    test('coupure réseau (ClientException) → transitoire', () async {
      final ApiClient client = clientWith(
        (http.Request request) async =>
            throw http.ClientException('Connexion refusée'),
      );

      final ApiResult<ApiResponse> result = await client.get('/v1/stores');

      final ApiFailure<ApiResponse> failure = result.failureOrNull!;
      expect(failure.kind, ApiErrorKind.transient);
      expect(failure.message, contains('Connexion impossible'));
    });

    test('exception inattendue → transitoire (ne jamais perdre une saisie)',
        () async {
      final ApiClient client = clientWith(
        (http.Request request) async => throw StateError('inattendu'),
      );

      final ApiResult<ApiResponse> result = await client.get('/v1/stores');

      expect(result.failureOrNull!.kind, ApiErrorKind.transient);
    });
  });

  group('helpers d\'en-têtes statiques', () {
    test('authHeaders omet le jeton absent ou vide', () {
      expect(ApiClient.authHeaders(null), isEmpty);
      expect(ApiClient.authHeaders(''), isEmpty);
      expect(ApiClient.authHeaders('t')['Authorization'], 'Bearer t');
    });

    test('jsonHeaders combine jeton et content-type', () {
      final Map<String, String> headers = ApiClient.jsonHeaders('t');
      expect(headers['Authorization'], 'Bearer t');
      expect(headers['content-type'], 'application/json');
    });

    test('formHeaders n\'inclut pas de jeton par défaut', () {
      expect(ApiClient.formHeaders().containsKey('Authorization'), isFalse);
    });
  });
}
