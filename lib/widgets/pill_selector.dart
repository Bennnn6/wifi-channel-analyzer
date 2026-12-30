import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Deretan pil untuk memilih satu dari beberapa pilihan.
class PillSelector<T> extends StatelessWidget {
  const PillSelector({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// Nilai beserta labelnya, urut dari kiri.
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (value, label) in options)
        _Pill(
          label: label,
          isSelected: value == selected,
          onTap: () => onSelected(value),
        ),
    ],
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isSelected,
    child: Material(
      color: isSelected ? context.colors.trace : context.colors.panel,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? context.colors.onTrace : context.colors.text,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    ),
  );
}
