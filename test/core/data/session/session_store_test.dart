import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_store_app/core/data/session/session.dart';
import 'package:mobile_store_app/core/data/session/session_store.dart';

import '../../../support/test_support.dart';

/// ============================================================================
/// TESTS DE LA SESSION PERSISTÉE (lot L0).
///
/// Le blocage n°1 de l'audit était l'absence totale de persistance : le jeton
/// vivait dans un `static String?` en mémoire. Ces tests verrouillent trois
/// propriétés :
///   • une session enregistrée est relue **au démarrage suivant** ;
///   • l'écriture est **atomique** (une seule valeur, donc jamais d'état
///     « nouveau jeton / ancien profil ») ;
///   • un coffre indisponible **dégrade** vers « pas de session » sans jamais
///     faire planter l'application.
/// ============================================================================
void main() {
  late InMemoryKeyValueStore secureStorage;
  late SessionStore store;

  const Session session = Session(
    token: 'jwt-abc',
    refreshToken: 'refresh-abc',
    username: 'paka',
    userType: 'employer',
    userRemoteId: 'user-1',
    savedAtMs: 1000,
  );

  setUp(() {
    secureStorage = InMemoryKeyValueStore();
    store = SessionStore(store: secureStorage);
  });

  group('cycle de vie nominal', () {
    test('aucune session au premier démarrage', () async {
      expect(await store.read(), isNull);
      expect(await store.hasSession(), isFalse);
      expect(await store.readToken(), isNull);
    });

    test('save puis read restitue la session complète', () async {
      await store.save(session);

      final Session? restored = await store.read();

      expect(restored, isNotNull);
      expect(restored!.token, 'jwt-abc');
      expect(restored.refreshToken, 'refresh-abc');
      expect(restored.username, 'paka');
      expect(restored.userType, 'employer');
      expect(restored.userRemoteId, 'user-1');
      expect(restored.savedAtMs, 1000);
      expect(restored.isValid, isTrue);
      expect(restored.canRefresh, isTrue);
    });

    test('l\'écriture est atomique : une seule valeur écrite', () async {
      await store.save(session);

      expect(secureStorage.writeCount, 1);
      expect(secureStorage.values.keys, <String>[SessionStore.storageKey]);
    });

    test('readToken est le raccourci utilisé par l\'ApiClient', () async {
      await store.save(session);
      expect(await store.readToken(), 'jwt-abc');
      expect(await store.readRefreshToken(), 'refresh-abc');
    });

    test('hasSession est vrai dès qu\'un jeton est présent', () async {
      await store.save(session);
      expect(await store.hasSession(), isTrue);
    });

    test('clear efface la session (correctif du logout incomplet)', () async {
      await store.save(session);

      await store.clear();

      expect(await store.read(), isNull);
      expect(await store.hasSession(), isFalse);
      expect(secureStorage.deleteCount, 1);
    });

    test('un second save remplace intégralement le premier', () async {
      await store.save(session);
      await store.save(
        const Session(
          token: 'jwt-2',
          username: 'autre',
          userType: 'employee',
          savedAtMs: 2000,
        ),
      );

      final Session? restored = await store.read();
      expect(restored!.token, 'jwt-2');
      expect(restored.username, 'autre');
      expect(restored.refreshToken, isNull);
      expect(restored.userRemoteId, isNull);
    });
  });

  group('rafraîchissement des jetons', () {
    test('replaceTokens conserve le profil et met à jour l\'horodatage',
        () async {
      await store.save(session);

      final Session? updated = await store.replaceTokens(
        token: 'jwt-nouveau',
        refreshToken: 'refresh-nouveau',
      );

      expect(updated, isNotNull);
      expect(updated!.token, 'jwt-nouveau');
      expect(updated.refreshToken, 'refresh-nouveau');
      expect(updated.username, 'paka');
      expect(updated.userType, 'employer');
      expect(updated.userRemoteId, 'user-1');
      expect(updated.savedAtMs, greaterThan(1000));

      // La relecture confirme la persistance effective.
      expect((await store.read())!.token, 'jwt-nouveau');
    });

    test('replaceTokens sans session existante ne fait rien', () async {
      final Session? updated =
          await store.replaceTokens(token: 'jwt-orphelin');

      expect(updated, isNull);
      expect(await store.read(), isNull);
      expect(secureStorage.writeCount, 0);
    });

    test('replaceTokens sans refreshToken conserve l\'ancien', () async {
      await store.save(session);

      final Session? updated = await store.replaceTokens(token: 'jwt-3');

      expect(updated!.refreshToken, 'refresh-abc');
    });
  });

  group('robustesse (dégradation, jamais de plantage)', () {
    test('un contenu illisible est traité comme une absence de session',
        () async {
      secureStorage.values[SessionStore.storageKey] = 'ceci-n-est-pas-du-json';

      expect(await store.read(), isNull);
      expect(await store.hasSession(), isFalse);
    });

    test('un JSON valide mais sans jeton est rejeté', () async {
      secureStorage.values[SessionStore.storageKey] = '{"username":"paka"}';

      expect(await store.read(), isNull);
    });

    test('un coffre indisponible ne fait pas lever read/save/clear', () async {
      secureStorage.failOnAccess = true;

      expect(await store.read(), isNull);
      expect(await store.hasSession(), isFalse);
      expect(await store.readToken(), isNull);
      // Aucune de ces opérations ne doit propager l'erreur du coffre.
      await store.save(session);
      await store.clear();
    });
  });

  group('sérialisation', () {
    test('encode puis decode restitue la session', () {
      final Session? decoded = Session.decode(session.encode());

      expect(decoded, isNotNull);
      expect(decoded!.token, session.token);
      expect(decoded.username, session.username);
    });

    test('decode gère null, vide et JSON invalide', () {
      expect(Session.decode(null), isNull);
      expect(Session.decode(''), isNull);
      expect(Session.decode('{{{'), isNull);
      expect(Session.decode('[]'), isNull);
    });

    test('les champs absents prennent des valeurs neutres', () {
      final Session? decoded = Session.decode('{"token":"t"}');

      expect(decoded, isNotNull);
      expect(decoded!.username, '');
      expect(decoded.userType, '');
      expect(decoded.savedAtMs, 0);
      expect(decoded.canRefresh, isFalse);
    });

    test('toString masque le jeton', () {
      expect(session.toString(), isNot(contains('jwt-abc')));
      expect(session.toString(), contains('masqué'));
    });
  });
}
