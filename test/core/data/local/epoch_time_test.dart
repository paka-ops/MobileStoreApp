import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_store_app/core/data/local/epoch_time.dart';

/// ============================================================================
/// TESTS DE L'HORODATAGE CANONIQUE (lot L0).
///
/// Objectif : garantir qu'une vente saisie « le 15 janvier à 23 h 30 heure
/// locale » reste comptabilisée le 15 janvier dans les rapports, quel que soit
/// le fuseau de l'appareil — correctif du risque n°13 de l'audit.
/// ============================================================================
void main() {
  group('conversions de base', () {
    test('toMs puis fromMs restitue le même instant, en UTC', () {
      final DateTime source = DateTime.utc(2027, 1, 15, 23, 30, 15, 250);
      final int ms = EpochTime.toMs(source);

      final DateTime restored = EpochTime.fromMs(ms);

      expect(restored.isUtc, isTrue);
      expect(restored, source);
    });

    test('toMs convertit une heure locale en instant universel', () {
      final DateTime local = DateTime(2027, 1, 15, 23, 30);
      final int ms = EpochTime.toMs(local);

      // L'instant universel correspondant est exactement le même que celui
      // calculé par Dart : aucune perte, aucun décalage implicite.
      expect(ms, local.toUtc().millisecondsSinceEpoch);
    });

    test('fromMs renvoie un DateTime UTC, toLocalDateTime un local', () {
      final int ms = DateTime.utc(2027, 6, 1, 12).millisecondsSinceEpoch;

      expect(EpochTime.fromMs(ms).isUtc, isTrue);
      expect(EpochTime.toLocalDateTime(ms).isUtc, isFalse);
      // Même instant, représentations différentes.
      expect(
        EpochTime.toLocalDateTime(ms).millisecondsSinceEpoch,
        EpochTime.fromMs(ms).millisecondsSinceEpoch,
      );
    });

    test('toIsoUtc produit une date ISO exploitable en query string', () {
      final String iso = EpochTime.toIsoUtc(
        DateTime.utc(2027, 1, 1, 9, 30).millisecondsSinceEpoch,
      );

      expect(iso, '2027-01-01T09:30:00.000Z');
    });
  });

  group('bornes de journée locale', () {
    test('startOfLocalDayMs est le premier instant du jour local', () {
      final DateTime reference = DateTime(2027, 1, 15, 23, 30);
      final int start = EpochTime.startOfLocalDayMs(reference);

      expect(start, DateTime(2027, 1, 15).toUtc().millisecondsSinceEpoch);
      expect(EpochTime.toLocalDateTime(start).hour, 0);
      expect(EpochTime.toLocalDateTime(start).day, 15);
    });

    test('endOfLocalDayMs est le dernier instant inclus du jour local', () {
      final DateTime reference = DateTime(2027, 1, 15, 1);
      final int end = EpochTime.endOfLocalDayMs(reference);

      final DateTime endLocal = EpochTime.toLocalDateTime(end);
      expect(endLocal.day, 15);
      expect(endLocal.hour, 23);
      expect(endLocal.minute, 59);
      expect(endLocal.second, 59);
      expect(endLocal.millisecond, 999);
    });

    test('l\'intervalle est fermé : une vente à 23:59:59.999 est couverte', () {
      final DateTime day = DateTime(2027, 1, 15);
      final int start = EpochTime.startOfLocalDayMs(day);
      final int end = EpochTime.endOfLocalDayMs(day);

      expect(EpochTime.isInLocalDay(start, day), isTrue);
      expect(EpochTime.isInLocalDay(end, day), isTrue);
      expect(EpochTime.isInLocalDay(start - 1, day), isFalse);
      expect(EpochTime.isInLocalDay(end + 1, day), isFalse);
    });

    test('une vente de fin de soirée reste dans la bonne journée locale', () {
      final DateTime lateEvening = DateTime(2027, 1, 15, 23, 59, 59, 999);
      final int ms = EpochTime.toMs(lateEvening);

      expect(EpochTime.isInLocalDay(ms, DateTime(2027, 1, 15)), isTrue);
      expect(EpochTime.isInLocalDay(ms, DateTime(2027, 1, 16)), isFalse);
    });

    test('la journée d\'un jour d\'été couvre bien 24 h moins 1 ms', () {
      // On teste un jour sans changement d'heure (15 juin) pour que la
      // propriété soit vraie quel que soit le fuseau du serveur de test.
      final DateTime day = DateTime(2027, 6, 15);
      final int span =
          EpochTime.endOfLocalDayMs(day) - EpochTime.startOfLocalDayMs(day);

      expect(span, const Duration(days: 1).inMilliseconds - 1);
    });

    test('nowMs est proche de l\'horloge système', () {
      final int before = DateTime.now().toUtc().millisecondsSinceEpoch;
      final int now = EpochTime.nowMs();
      final int after = DateTime.now().toUtc().millisecondsSinceEpoch;

      expect(now, greaterThanOrEqualTo(before));
      expect(now, lessThanOrEqualTo(after));
    });
  });
}
