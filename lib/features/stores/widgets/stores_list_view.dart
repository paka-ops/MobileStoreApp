import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/widgets/common/primitives.dart';
import 'package:mobile_store_app/features/stores/widgets/store_item.dart';
import 'package:mobile_store_app/shared/models/Store.dart';

/// ============================================================================
/// STORES LIST VIEW — liste adaptative des boutiques.
///
///   • en-tête de section `SectionHeader` (« Choisir une boutique » +
///     aide à l'appui), sur le modèle de la section « Inventaire » du
///     détail de boutique — l'aide « Appui long pour gérer », autrefois
///     répétée dans chaque carte, n'apparaît plus qu'une seule fois ici
///   • largeur > 600 px → grille `maxCrossAxisExtent: 400`, espaces 16,
///     ratio 1.4 (padding 16‑0‑16‑110, bas dégagé pour le FAB)
///   • sinon            → liste verticale, chaque carte espacée de 12 px
///     (même padding, marges horizontales alignées sur les cartes du détail)
///
/// La suppression est déléguée au contrôleur via l'index affiché, comme le
/// faisait le `setState(() => stores.removeAt(index))` d'origine.
/// ============================================================================
class StoresListView extends StatelessWidget {
  final List<Store> stores;
  final void Function(int index) onDeleteAt;

  const StoresListView({
    super.key,
    required this.stores,
    required this.onDeleteAt,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth > 600;

        final Widget list = isWide
            ? GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 400,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 1.4,
                ),
                itemCount: stores.length,
                itemBuilder: (context, index) => StoreItem(
                  store: stores[index],
                  otherStores: stores,
                  isDeleted: (value) {
                    if (value) onDeleteAt(index);
                  },
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                itemCount: stores.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: StoreItem(
                    store: stores[index],
                    otherStores: stores,
                    isDeleted: (value) {
                      if (value) onDeleteAt(index);
                    },
                  ),
                ),
              );

        return Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: SectionHeader(
                title: "Choisir une boutique",
                subtitle: "Appuyez pour ouvrir • Appui long pour gérer",
              ),
            ),
            Expanded(child: list),
          ],
        );
      },
    );
  }
}
