import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';

const constantColors = <String, Color>{
  'emerald': Color(0xff008b68),
  'blue': Color(0xff2463a8),
  'amber': Color(0xff9b6500),
  'red': Color(0xffb13b3b),
};
const constantIcons = <String, IconData>{
  'book': Icons.menu_book,
  'heart': Icons.favorite_outline,
  'fitness': Icons.fitness_center,
  'water': Icons.water_drop_outlined,
  'star': Icons.star_outline,
};

String _colorName(String key, AppLocalizations labels) => switch (key) {
  'emerald' => labels.colorEmerald,
  'blue' => labels.colorBlue,
  'amber' => labels.colorAmber,
  _ => labels.colorRed,
};

String _iconName(String key, AppLocalizations labels) => switch (key) {
  'book' => labels.iconBook,
  'heart' => labels.iconHeart,
  'fitness' => labels.iconFitness,
  'water' => labels.iconWater,
  _ => labels.iconStar,
};

final class ConstantIcon extends StatelessWidget {
  const ConstantIcon({super.key, this.iconKey, this.colorKey});
  final String? iconKey;
  final String? colorKey;

  @override
  Widget build(BuildContext context) => Icon(
    constantIcons[iconKey] ?? Icons.circle_outlined,
    color: constantColors[colorKey],
  );
}

final class ConstantAppearanceFields extends StatelessWidget {
  const ConstantAppearanceFields({
    super.key,
    required this.colorKey,
    required this.iconKey,
    required this.labels,
    required this.onColorChanged,
    required this.onIconChanged,
  });

  final String colorKey;
  final String iconKey;
  final AppLocalizations labels;
  final ValueChanged<String> onColorChanged;
  final ValueChanged<String> onIconChanged;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: colorKey,
        decoration: InputDecoration(labelText: labels.constantColor),
        items: [
          DropdownMenuItem(value: '', child: Text(labels.constantDefault)),
          if (colorKey.isNotEmpty && !constantColors.containsKey(colorKey))
            DropdownMenuItem(value: colorKey, child: Text(colorKey)),
          for (final entry in constantColors.entries)
            DropdownMenuItem(
              value: entry.key,
              child: Row(
                children: [
                  Icon(Icons.circle, color: entry.value),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_colorName(entry.key, labels))),
                ],
              ),
            ),
        ],
        onChanged: (value) => onColorChanged(value ?? ''),
      ),
      DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: iconKey,
        decoration: InputDecoration(labelText: labels.constantIcon),
        items: [
          DropdownMenuItem(value: '', child: Text(labels.constantDefault)),
          if (iconKey.isNotEmpty && !constantIcons.containsKey(iconKey))
            DropdownMenuItem(value: iconKey, child: Text(iconKey)),
          for (final entry in constantIcons.entries)
            DropdownMenuItem(
              value: entry.key,
              child: Row(
                children: [
                  Icon(entry.value),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_iconName(entry.key, labels))),
                ],
              ),
            ),
        ],
        onChanged: (value) => onIconChanged(value ?? ''),
      ),
    ],
  );
}
