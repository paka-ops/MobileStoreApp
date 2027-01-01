import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:mobile_store_app/core/data/local/epoch_time.dart';
import 'package:mobile_store_app/core/data/session/session.dart';

/// ============================================================================
/// STOCKAGE CLÉ/VALEUR SÉCURISÉ — abstraction du coffre natif.
///
/// Passer par une interface (plutôt qu'appeler `FlutterSecureStorage` partout)
/// répond à deux exigences :
///   1. **testabilité** : un faux en mémoire suffit à couvrir la logique de
///      session sans plugin ni canal de plateforme ;
///   2. **substitution** : le jour où le stockage change (Keystore, Keychain,
///      coffre d'entreprise), seul ce fichier bouge.
/// ============================================================================
abstract interface class SecureKeyValueStore {
  /// Lit [key], ou `null` si absente.
  Future<String?> read(String key);

  /// Écrit [value] sous [key] (écrasement silencieux).
  Future<void> write(String key, String value);

  /// Supprime [key] si elle existe.
  Future<void> delete(String key);
}

/// Implémentation réelle : coffre natif de la plateforme.
///
/// `FlutterSecureStorage` s'appuie sur le Keychain iOS et le Keystore Android.
/// Le jeton n'est donc jamais en clair dans les préférences partagées.
class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// ============================================================================
/// SESSION STORE — persistance de la session authentifiée.
///
/// Toute la session est écrite en **une seule valeur JSON** sous une clé unique.
/// Ce choix garantit l'atomicité : impossible d'obtenir un état intermédiaire
/// « nouveau jeton / ancien profil » après une coupure d'alimentation.
///
/// Aucune méthode ne lève : un coffre indisponible (émulateur sans Keystore,
/// appareil verrouillé) doit dégrader vers « pas de session », jamais empêcher
/// le démarrage de l'application.
/// ============================================================================
class SessionStore {
  SessionStore({required SecureKeyValueStore store}) : _store = store;

  /// Clé unique du bloc de session.
  static const String storageKey = 'boutika.session.v1';

  final SecureKeyValueStore _store;

  /// Lit la session persistée, ou `null` si absente/illisible.
  Future<Session?> read() async {
    try {
      return Session.decode(await _store.read(storageKey));
    } catch (_) {
      return null;
    }
  }

  /// Jeton d'accès courant, ou `null`. Raccourci utilisé comme `TokenProvider`
  /// par l'`ApiClient`.
  Future<String?> readToken() async => (await read())?.token;

  /// Jeton de rafraîchissement courant, ou `null`.
  Future<String?> readRefreshToken() async => (await read())?.refreshToken;

  /// `true` si une session exploitable est persistée.
  Future<bool> hasSession() async => (await read())?.isValid ?? false;

  /// Persiste [session] en remplaçant intégralement la précédente.
  Future<void> save(Session session) async {
    try {
      await _store.write(storageKey, session.encode());
    } catch (_) {
      // Volontairement silencieux : l'application reste utilisable en mémoire
      // pour la session courante ; seule la reprise au prochain démarrage est
      // perdue. Un échec d'écriture ne doit pas interrompre la connexion.
    }
  }

  /// Met à jour les seuls jetons après un rafraîchissement, en conservant le
  /// profil. Ne fait rien si aucune session n'existe.
  Future<Session?> replaceTokens({
    required String token,
    String? refreshToken,
  }) async {
    final Session? current = await read();
    if (current == null) return null;

    final Session updated = current.withTokens(
      token: token,
      refreshToken: refreshToken,
      savedAtMs: EpochTime.nowMs(),
    );
    await save(updated);
    return updated;
  }

  /// Efface la session (déconnexion).
  ///
  /// Correctif d'audit : `UserService.logout()` n'effaçait que `userType` et
  /// laissait le jeton en place.
  Future<void> clear() async {
    try {
      await _store.delete(storageKey);
    } catch (_) {
      // Idem : ne jamais faire échouer une déconnexion.
    }
  }
}
