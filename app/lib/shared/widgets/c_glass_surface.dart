import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/preferences/display_preferences.dart';
import '../../core/theme/glass_theme.dart';

final class _GlassBackdropScope extends InheritedWidget {
  const _GlassBackdropScope({required super.child});

  @override
  bool updateShouldNotify(covariant _GlassBackdropScope oldWidget) => false;
}

/// Emerald backdrop behind glass surfaces; flat surface in Solid mode.
final class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});
  final Widget child;

  static bool hasAncestor(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GlassBackdropScope>() != null;

  @override
  Widget build(BuildContext context) {
    if (hasAncestor(context)) return child;
    final glass = GlassTheme.of(context);
    final decoration = glass.level == GlassLevel.solid
        ? BoxDecoration(color: glass.backdropColors.first)
        : BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: glass.backdropColors,
            ),
          );
    return _GlassBackdropScope(
      child: DecoratedBox(decoration: decoration, child: child),
    );
  }
}

/// Core adaptive Liquid Glass surface (omits BackdropFilter in Solid mode).
final class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final glass = GlassTheme.of(context);
    final radius = borderRadius ?? glass.borderRadius;
    final decoration = glass.level == GlassLevel.solid
        ? BoxDecoration(
            color: glass.surfaceColor,
            borderRadius: radius,
            border: Border.all(color: glass.borderColor),
          )
        : BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                Color.alphaBlend(glass.highlightColor, glass.surfaceColor),
                glass.surfaceColor,
              ],
            ),
            borderRadius: radius,
            border: Border.all(color: glass.borderColor),
          );
    final surface = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: padding,
      decoration: decoration,
      child: child,
    );
    final clipped = ClipRRect(
      borderRadius: radius,
      child: glass.usesBlur
          ? BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: glass.blurSigma,
                sigmaY: glass.blurSigma,
              ),
              child: surface,
            )
          : surface,
    );
    return margin == null ? clipped : Padding(padding: margin!, child: clipped);
  }
}

/// Rounded glass card preserving Material ink behavior for child tiles.
final class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin = const EdgeInsets.symmetric(vertical: 4),
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: padding,
    margin: margin,
    child: Material(type: MaterialType.transparency, child: child),
  );
}

/// Rounded glass AppBar wrapper honoring preferredSize and text scaling.
final class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.toolbarHeight,
  });

  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final double? toolbarHeight;

  @override
  Size get preferredSize => Size.fromHeight(
    (toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0),
  );

  @override
  Widget build(BuildContext context) => GlassSurface(
    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
    child: AppBar(
      title: title,
      actions: actions,
      bottom: bottom,
      toolbarHeight: toolbarHeight,
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
  );
}

/// Floating rounded glass navigation bar built on Material 3 NavigationBar.
final class GlassNavigationBar extends StatelessWidget {
  const GlassNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    this.height,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavigationDestination> destinations;
  final double? height;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: GlassSurface(
      margin: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 12),
      borderRadius: BorderRadius.circular(24),
      child: NavigationBar(
        height: height,
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        destinations: destinations,
      ),
    ),
  );
}

/// Shared glass-level selector menu for synthetic previews.
final class GlassLevelMenu extends StatelessWidget {
  const GlassLevelMenu({
    super.key,
    required this.value,
    required this.onSelected,
  });

  final GlassLevel value;
  final ValueChanged<GlassLevel> onSelected;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    return PopupMenuButton<GlassLevel>(
      initialValue: value,
      tooltip: labels.glassLevel,
      onSelected: onSelected,
      icon: Icon(switch (value) {
        GlassLevel.full => Icons.blur_on,
        GlassLevel.reduced => Icons.blur_linear,
        GlassLevel.solid => Icons.layers_outlined,
      }),
      itemBuilder: (context) => [
        PopupMenuItem(value: GlassLevel.full, child: Text(labels.glassFull)),
        PopupMenuItem(
          value: GlassLevel.reduced,
          child: Text(labels.glassReduced),
        ),
        PopupMenuItem(value: GlassLevel.solid, child: Text(labels.glassSolid)),
      ],
    );
  }
}
