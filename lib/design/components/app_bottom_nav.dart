import 'package:flutter/material.dart';

import '../tokens.dart';

class AppNavItem {
  const AppNavItem(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    required this.onAdd,
    this.addButtonBuilder,
  });

  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  /// + butonunu sarmak için (ör. ipucu baloncuğu).
  final Widget Function(Widget addButton)? addButtonBuilder;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(child: _tab(items[i], i == currentIndex, i)),
              const SizedBox(width: AppSpacing.xs),
              _wrapAdd(
                Tooltip(
                  message: 'Deneme ekle',
                  child: Material(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.control + 2),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(
                        AppRadius.control + 2,
                      ),
                      onTap: onAdd,
                      child: const SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(
                          Icons.add_rounded,
                          size: 30,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wrapAdd(Widget button) =>
      addButtonBuilder == null ? button : addButtonBuilder!(button);

  Widget _tab(AppNavItem item, bool selected, int index) {
    final color = selected ? AppColors.ink : AppColors.inkMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: () => onSelect(index),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? item.selectedIcon : item.icon, color: color),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
