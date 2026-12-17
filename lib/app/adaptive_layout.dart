import 'package:flutter/material.dart';

/// Medidas compartidas por Inicio, la biblioteca y Mis dibujos.
abstract final class TukiLayout {
  static const contentWidth = 1160.0;
  static const gutter = 16.0;
  static const smallGutter = 10.0;
  static const cardGap = 14.0;
  static const cardRadius = 28.0;

  static bool split(BuildContext context, BoxConstraints space) {
    // El ancho de lectura está acotado incluso en una tablet grande.
    final width = space.maxWidth >= contentWidth
        ? MediaQuery.sizeOf(context).width
        : space.maxWidth;
    return space.maxWidth >= 520 && width > space.maxHeight;
  }

  static int columns(BuildContext context, double width) {
    final scale = MediaQuery.textScalerOf(context).scale(18) / 18;
    final minWidth = 278.0 + 94 * (scale - 1).clamp(0.0, 1.5);
    return ((width + cardGap) / (minWidth + cardGap)).floor().clamp(1, 4);
  }
}

/// Una fila se construye solo al acercarse a la ventana. El texto determina
/// la altura y los huecos de la última fila mantienen el ancho de las fichas.
class TukiCardRows extends StatelessWidget {
  const TukiCardRows({
    super.key,
    required this.count,
    required this.columns,
    required this.itemBuilder,
  });

  final int count;
  final int columns;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: (count / columns).ceil(),
      itemBuilder: (context, row) => Padding(
        padding: const EdgeInsets.only(bottom: TukiLayout.cardGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var col = 0; col < columns; col++) ...[
              if (col > 0) const SizedBox(width: TukiLayout.cardGap),
              Expanded(
                child: row * columns + col < count
                    ? itemBuilder(context, row * columns + col)
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
