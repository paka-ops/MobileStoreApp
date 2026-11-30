import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// ============================================================================
/// SOUND SERVICE — sons d'interface (assets/sounds/).
///
///   • [playPress]  → `press.mp3`   : tap sur un bouton (feedback tactile).
///   • [playPayment] → `payement.mp3` : vente validée.
///
/// Toutes les erreurs sont avalées (try/catch) : les widget tests Flutter
/// n'ont pas de canaux plate-forme audioplayers — un `MissingPluginException`
/// ne doit jamais faire échouer un test ni casser l'UI.
///
/// [press] enveloppe un callback existant pour jouer le son puis exécuter
/// l'action d'origine (et retourne `null` si le callback est `null`, afin de
/// préserver l'état désactivé des widgets) :
///
///   onTap: SoundService.press(() => doSomething()),
/// ============================================================================
class SoundService {
  SoundService._();

  static AudioPlayer? _pressPlayer;
  static AudioPlayer? _paymentPlayer;

  /// Joue le son « press » — appelé à chaque tap de bouton.
  /// Fire-and-forget : ne lance jamais d'erreur (voir [_play]).
  static void playPress() => _play(isPress: true);

  /// Joue le son « payement » — après une vente validée.
  /// Fire-and-forget : ne lance jamais d'erreur (voir [_play]).
  static void playPayment() => _play(isPress: false);

  /// Enveloppe [onTap] pour jouer le son « press » avant l'action.
  /// Retourne `null` si [onTap] est `null` (bouton désactivé → pas de son).
  static VoidCallback? press(VoidCallback? onTap) {
    if (onTap == null) return null;
    return () {
      playPress();
      onTap();
    };
  }

  /// Vrai quand on tourne sous `flutter test` (binding de test) : aucun son,
  /// aucun canal plate-forme — garantit que les widget tests restent verts.
  static bool get _underTest {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return false;
    }
  }

  static Future<void> _play({required bool isPress}) async {
    if (_underTest) return;
    try {
      if (isPress) {
        if (_pressPlayer == null) {
          _pressPlayer = AudioPlayer();
          await _pressPlayer!.setReleaseMode(ReleaseMode.stop);
        }
        await _pressPlayer!.stop();
        await _pressPlayer!.play(const AssetSource('sounds/press.mp3'));
      } else {
        if (_paymentPlayer == null) {
          _paymentPlayer = AudioPlayer();
          await _paymentPlayer!.setReleaseMode(ReleaseMode.stop);
        }
        await _paymentPlayer!.stop();
        await _paymentPlayer!.play(const AssetSource('sounds/payement.mp3'));
      }
    } catch (_) {
      // Jamais de propagation : tests widget sans canaux plate-forme,
      // plate-forme sans support audio, etc.
    }
  }
}
