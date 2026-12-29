import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Pastille flottante : noire quand elle est active, blanche et ombrée sinon.
class MapChip extends StatelessWidget {
  const MapChip({
    super.key,
    required this.isSelected,
    required this.child,
    this.onTap,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 13,
    vertical: 8,
  );

  static const BoxShadow _shadow = BoxShadow(
    color: Color.fromRGBO(14, 18, 17, .3),
    offset: Offset(0, 4),
    blurRadius: 12,
    spreadRadius: -6,
  );

  final bool isSelected;
  final Widget child;

  /// Absent quand un parent capte déjà le tap, comme le menu des carburants.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = isSelected
        ? context.colors.onSelected
        : context.colors.onSurfaceSubtle;
    final BorderRadius borderRadius = BorderRadius.circular(999);

    final Widget content = Padding(
      padding: _padding,
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: DefaultTextStyle.merge(
          maxLines: 1,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: foreground,
          ),
          child: child,
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: isSelected ? null : const [_shadow],
        ),
        child: Material(
          color: isSelected ? context.colors.selected : context.colors.surface,
          borderRadius: borderRadius,
          child: onTap == null
              ? content
              : InkWell(
                  onTap: onTap,
                  borderRadius: borderRadius,
                  child: content,
                ),
        ),
      ),
    );
  }
}
