import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'editor_controller.dart';
import 'palette.dart';

/// A single editor dock for portrait, landscape and immersive layouts.
/// On a bounded side rail, tools remain pinned while the palette scrolls
/// independently. In portrait the palette wraps instead of hiding colors
/// in a horizontally scrolling strip.
class EditorToolPanel extends StatefulWidget {
  const EditorToolPanel({
    super.key,
    required this.controller,
    required this.vertical,
    this.starterPalette = false,
    this.compact = false,
    this.paletteExpanded = false,
    this.onExpandPalette,
  });

  final EditorController controller;
  final bool vertical;
  final bool starterPalette;
  final bool compact;
  final bool paletteExpanded;
  final VoidCallback? onExpandPalette;

  @override
  State<EditorToolPanel> createState() => _EditorToolPanelState();
}

class _EditorToolPanelState extends State<EditorToolPanel> {
  bool _expanded = false;

  EditorController get controller => widget.controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaled = MediaQuery.textScalerOf(context).scale(16) > 23;
        final dense = widget.compact || constraints.maxWidth < 240 || scaled;
        return ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final tools = Row(
              children: [
                for (final (i, tool, label, icon) in [
                  (
                    0,
                    EditorTool.fill,
                    l.toolFill,
                    Icons.format_color_fill_rounded,
                  ),
                  (1, EditorTool.brush, l.toolBrush, Icons.brush_rounded),
                  (2, EditorTool.eraser, l.toolEraser, null),
                ]) ...[
                  if (i != 0) const SizedBox(width: 4),
                  Expanded(
                    child: _ToolButton(
                      key: ValueKey('tool-${tool.name}'),
                      label: label,
                      icon: icon,
                      selected: controller.tool == tool,
                      compact: dense,
                      onTap: () => controller.tool = tool,
                    ),
                  ),
                ],
              ],
            );
            final short =
                widget.starterPalette &&
                !widget.paletteExpanded &&
                !_expanded &&
                kStarterPalette.any((c) => c.rgb == controller.color);
            final swatches = <Widget>[
              for (final c in short ? kStarterPalette : kPalette)
                _Swatch(
                  key: ValueKey('color-${c.rgb.toRadixString(16)}'),
                  rgb: c.rgb,
                  name: c.name(l),
                  selected: controller.color == c.rgb,
                  onTap: () => controller.color = c.rgb,
                ),
              if (short)
                _MoreColors(
                  label: l.moreColors,
                  onTap: () {
                    setState(() => _expanded = true);
                    widget.onExpandPalette?.call();
                  },
                ),
            ];

            final palette = Column(
              key: const ValueKey('editor-palette-grid'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.colors,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tukiText(16, weight: 700),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        paletteName(l, controller.color),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: tukiText(
                          14,
                          weight: 600,
                          color: TukiColors.turquoise,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 0,
                  runSpacing: 0,
                  children: swatches,
                ),
              ],
            );

            final content = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                palette,
                if (controller.tool != EditorTool.fill) ...[
                  const SizedBox(height: 4),
                  _SizeSelector(
                    controller: controller,
                    stacked: widget.vertical && !dense,
                    compact: dense,
                  ),
                ],
              ],
            );

            if (widget.vertical && constraints.hasBoundedHeight) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!dense || constraints.maxHeight >= 280) ...[
                    Text(l.tools, style: tukiText(17, weight: 700)),
                    const SizedBox(height: 4),
                  ],
                  tools,
                  const SizedBox(height: 6),
                  Expanded(
                    child: SingleChildScrollView(
                      key: const ValueKey('editor-palette-scroll'),
                      child: content,
                    ),
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [tools, const SizedBox(height: 4), content],
            );
          },
        );
      },
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : TukiColors.turquoise;
    final glyph = icon != null
        ? Icon(icon, color: foreground, size: 26)
        : SizedBox(
            width: 26,
            height: 26,
            child: CustomPaint(painter: _EraserIcon(foreground)),
          );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Material(
          color: selected ? TukiColors.turquoise : TukiColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected ? TukiColors.ink : TukiColors.divider,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: compact ? 52 : 64,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      glyph,
                      if (!compact)
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tukiText(14, weight: 700, color: foreground),
                          ),
                        ),
                    ],
                  ),
                  if (selected)
                    const Positioned(
                      top: 3,
                      right: 3,
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EraserIcon extends CustomPainter {
  _EraserIcon(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.6);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 0.95,
        height: size.height * 0.5,
      ),
      Radius.circular(size.height * 0.12),
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.09
      ..color = color;
    canvas.save();
    canvas.clipRRect(rect);
    canvas.drawRect(
      Rect.fromLTRB(
        rect.left,
        rect.top,
        rect.left + rect.width * 0.4,
        rect.bottom,
      ),
      Paint()..color = color,
    );
    canvas.restore();
    canvas.drawRRect(rect, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EraserIcon old) => old.color != color;
}

class _SizeSelector extends StatelessWidget {
  const _SizeSelector({
    required this.controller,
    this.stacked = false,
    this.compact = false,
  });

  final EditorController controller;
  final bool stacked;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controls = <Widget>[
      for (final (size, name, dot) in [
        (StrokeSize.small, l.sizeSmall, 8.0),
        (StrokeSize.medium, l.sizeMedium, 16.0),
        (StrokeSize.large, l.sizeLarge, 26.0),
      ])
        Semantics(
          button: true,
          selected: controller.strokeSize == size,
          label: '${l.strokeSize}: $name',
          excludeSemantics: true,
          child: InkResponse(
            key: ValueKey('size-${size.name}'),
            onTap: () => controller.strokeSize = size,
            radius: 28,
            child: Container(
              width: 48,
              height: 48,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: controller.strokeSize == size
                    ? TukiColors.selectedTint
                    : Colors.transparent,
                border: Border.all(
                  color: controller.strokeSize == size
                      ? TukiColors.turquoise
                      : TukiColors.divider,
                  width: controller.strokeSize == size ? 3 : 1,
                ),
              ),
              alignment: Alignment.center,
              child: Container(
                width: dot,
                height: dot,
                decoration: const BoxDecoration(
                  color: TukiColors.ink,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
    ];
    final label = Text(
      l.strokeSize,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: tukiText(16, weight: 600),
    );
    if (compact) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: controls,
      );
    }
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          Row(mainAxisAlignment: MainAxisAlignment.center, children: controls),
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: label),
        const SizedBox(width: 8),
        ...controls,
      ],
    );
  }
}

class _MoreColors extends StatelessWidget {
  const _MoreColors({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkResponse(
          key: const ValueKey('palette-more'),
          onTap: onTap,
          radius: 28,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: TukiColors.surface,
                  border: Border.all(color: TukiColors.turquoise, width: 2),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: TukiColors.turquoise,
                  size: 28,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.rgb,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final int rgb;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(0xFF000000 | rgb);
    final onColor = color.computeLuminance() > 0.179
        ? Colors.black
        : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: selected ? 44 : 38,
              height: selected ? 44 : 38,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                // Selección: anillo oscuro + marca, además del color.
                border: Border.all(
                  color: TukiColors.ink,
                  width: selected ? 4 : 1.5,
                ),
              ),
              child: selected
                  ? Icon(Icons.check_rounded, color: onColor, size: 26)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
