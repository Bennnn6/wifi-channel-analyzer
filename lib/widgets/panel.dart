import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Permukaan dasar untuk mengelompokkan konten, dengan judul opsional.
class Panel extends StatelessWidget {
  const Panel({
    required this.child,
    this.title,
    this.subtitle,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    super.key,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final subtitle = this.subtitle;
    return Material(
      color: context.colors.panel,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: TextStyle(color: context.colors.textMuted),
                ),
              if (title != null || subtitle != null) const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
