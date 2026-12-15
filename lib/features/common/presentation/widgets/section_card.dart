import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';

class SectionItem {
  final IconData icon;
  final String title;
  final Widget child;
  final String? shortcut;
  final Widget? titleWidget;

  /// Rendered next to this item in the same row, each taking half the width.
  final SectionItem? beside;

  const SectionItem({
    required this.icon,
    required this.title,
    required this.child,
    this.shortcut,
    this.titleWidget,
    this.beside,
  });
}

class SectionCard extends StatelessWidget {
  final List<SectionItem> items;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  const SectionCard({
    required this.items,
    super.key,
    this.padding = const EdgeInsets.all(12),
    this.margin,
  });

  factory SectionCard.single({
    required IconData icon,
    required String title,
    required Widget child,
    Key? key,
    String? shortcut,

    EdgeInsetsGeometry padding = const EdgeInsets.all(12),
  }) {
    return SectionCard(
      key: key,
      items: [
        SectionItem(icon: icon, title: title, child: child, shortcut: shortcut),
      ],
      padding: padding,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isLast = index == items.length - 1;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.beside case final beside?)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _SectionItemView(item)),
                    const SizedBox(width: 12),
                    Expanded(child: _SectionItemView(beside)),
                  ],
                )
              else
                _SectionItemView(item),
              if (!isLast)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1),
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _SectionItemView extends StatelessWidget {
  final SectionItem item;

  const _SectionItemView(this.item);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              item.icon,
              size: 14,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            item.titleWidget ??
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            if (item.shortcut != null) ...[
              const SizedBox(width: 8),
              ShortcutHintBadge(label: item.shortcut!),
            ],
          ],
        ),
        const SizedBox(height: 8),
        item.child,
      ],
    );
  }
}
