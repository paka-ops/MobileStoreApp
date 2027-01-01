import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_store_app/core/data/remote/response_envelope.dart';

/// ============================================================================
/// TESTS DU NORMALISATEUR D'ENVELOPPES (lot L0).
///
/// Chaque cas reproduit une forme **réellement observée** dans les services
/// historiques. Si ce fichier reste vert, la migration des services vers
/// l'`ApiClient` ne peut pas changer le contrat de données perçu par l'UI.
/// ============================================================================
void main() {
  group('ResponseEnvelope.list — formes observées', () {
    test('liste brute', () {
      final dynamic decoded = <dynamic>[
        <String, dynamic>{'id': '1'},
      ];
      expect(ResponseEnvelope.list(decoded), hasLength(1));
    });

    test('enveloppe à clé unique quelconque (values.first historique)', () {
      // Forme utilisée par StoreService.getStoresByUser, ProductService, etc.
      final dynamic decoded = <String, dynamic>{
        'Stores': <dynamic>[
          <String, dynamic>{'id': '1'},
          <String, dynamic>{'id': '2'},
        ],
      };
      expect(ResponseEnvelope.list(decoded), hasLength(2));
    });

    test('enveloppe ArrayList (dépenses, stocks)', () {
      final dynamic decoded = <String, dynamic>{
        'ArrayList': <dynamic>[
          <String, dynamic>{'id': '1'},
        ],
      };
      expect(ResponseEnvelope.list(decoded), hasLength(1));
    });

    test('enveloppe withdrawals (WithdrawalService)', () {
      final dynamic decoded = <String, dynamic>{
        'withdrawals': <dynamic>[
          <String, dynamic>{'id': 'w1'},
        ],
      };
      expect(ResponseEnvelope.list(decoded), hasLength(1));
    });

    test('enveloppe data (contrat cible du backend)', () {
      final dynamic decoded = <String, dynamic>{
        'data': <dynamic>[
          <String, dynamic>{'id': '1'},
        ],
      };
      expect(ResponseEnvelope.list(decoded), hasLength(1));
    });

    test('data est prioritaire sur une autre clé de liste', () {
      final dynamic decoded = <String, dynamic>{
        'ArrayList': <dynamic>[
          <String, dynamic>{'id': 'ancien'},
        ],
        'data': <dynamic>[
          <String, dynamic>{'id': 'nouveau'},
        ],
      };

      final List<dynamic> result =
          ResponseEnvelope.list(decoded, preferredKeys: const <String>[]);
      expect(result, hasLength(1));
      expect((result.first as Map<String, dynamic>)['id'], 'nouveau');
    });

    test('preferredKeys de l\'appelant sont prioritaires', () {
      final dynamic decoded = <String, dynamic>{
        'data': <dynamic>[],
        'items': <dynamic>[
          <String, dynamic>{'id': '1'},
        ],
      };

      expect(
        ResponseEnvelope.list(decoded, preferredKeys: const <String>['items']),
        hasLength(1),
      );
    });
  });

  group('ResponseEnvelope.list — cas dégénérés', () {
    test('null renvoie une liste vide (jamais null)', () {
      expect(ResponseEnvelope.list(null), isEmpty);
    });

    test('map sans clé connue renvoie une liste vide', () {
      expect(
        ResponseEnvelope.list(<String, dynamic>{'message': 'ok'}),
        isEmpty,
      );
    });

    test('map à deux clés dont une liste non reconnue renvoie vide', () {
      expect(
        ResponseEnvelope.list(<String, dynamic>{
          'foo': <dynamic>[],
          'bar': 'baz',
        }),
        isEmpty,
      );
    });

    test('scalaire renvoie une liste vide', () {
      expect(ResponseEnvelope.list('texte'), isEmpty);
      expect(ResponseEnvelope.list(42), isEmpty);
    });

    test('listOfObjects filtre les éléments non-objet', () {
      final dynamic decoded = <dynamic>[
        <String, dynamic>{'id': '1'},
        'bruit',
        42,
        <String, dynamic>{'id': '2'},
      ];

      final List<Map<String, dynamic>> objects =
          ResponseEnvelope.listOfObjects(decoded);

      expect(objects, hasLength(2));
      expect(objects.map((Map<String, dynamic> o) => o['id']).toList(),
          <String>['1', '2']);
    });
  });

  group('ResponseEnvelope.object — formes observées', () {
    test('clé Order (OrderService.createOrder)', () {
      final dynamic decoded = <String, dynamic>{
        'Order': <String, dynamic>{'id': 'o1'},
      };
      expect(ResponseEnvelope.object(decoded)?['id'], 'o1');
    });

    test('clé Product (ProductService.update)', () {
      final dynamic decoded = <String, dynamic>{
        'Product': <String, dynamic>{'id': 'p1'},
      };
      expect(ResponseEnvelope.object(decoded)?['id'], 'p1');
    });

    test('enveloppe à clé unique inconnue (values.first historique)', () {
      final dynamic decoded = <String, dynamic>{
        'NimporteQuoi': <String, dynamic>{'id': 'x1'},
      };
      expect(ResponseEnvelope.object(decoded)?['id'], 'x1');
    });

    test('map qui est elle-même l\'entité', () {
      final dynamic decoded = <String, dynamic>{'id': 'direct', 'name': 'B'};
      expect(ResponseEnvelope.object(decoded)?['name'], 'B');
    });

    test('data prioritaire', () {
      final dynamic decoded = <String, dynamic>{
        'Order': <String, dynamic>{'id': 'ancien'},
        'data': <String, dynamic>{'id': 'nouveau'},
      };
      expect(ResponseEnvelope.object(decoded)?['id'], 'nouveau');
    });

    test('liste d\'un seul élément : premier objet extrait', () {
      final dynamic decoded = <dynamic>[
        <String, dynamic>{'id': 'seul'},
      ];
      expect(ResponseEnvelope.object(decoded)?['id'], 'seul');
    });
  });

  group('ResponseEnvelope.object — cas dégénérés', () {
    test('null renvoie null', () {
      expect(ResponseEnvelope.object(null), isNull);
    });

    test('map vide renvoie null', () {
      expect(ResponseEnvelope.object(<String, dynamic>{}), isNull);
    });

    test('map de métadonnées sans entité renvoie null', () {
      expect(
        ResponseEnvelope.object(<String, dynamic>{'message': 'erreur'}),
        isNull,
      );
    });

    test('liste vide renvoie null', () {
      expect(ResponseEnvelope.object(<dynamic>[]), isNull);
    });
  });
}
