import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tab item data model for custom tab bars
class TabItem {
  final String label;
  final IconData? icon;
  final Widget? customIcon;

  const TabItem({
    required this.label,
    this.icon,
    this.customIcon,
  });
}

/// Custom tab bar widget for the sleep tracking application
/// Implements clean, accessible tab navigation with smooth transitions
class CustomTabBar extends StatelessWidget implements PreferredSizeWidget {
  final List<TabItem> tabs;
  final TabController? controller;
  final ValueChanged<int>? onTap;
  final Color? backgroundColor;
  final Color? selectedColor;
  final Color? unselectedColor;
  final Color? indicatorColor;
  final bool isScrollable;
  final EdgeInsetsGeometry? padding;
  final TabBarIndicatorSize indicatorSize;

  const CustomTabBar({
    super.key,
    required this.tabs,
    this.controller,
    this.onTap,
    this.backgroundColor,
    this.selectedColor,
    this.unselectedColor,
    this.indicatorColor,
    this.isScrollable = false,
    this.padding,
    this.indicatorSize = TabBarIndicatorSize.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tabBarTheme = theme.tabBarTheme;

    return Container(
      color: backgroundColor ?? theme.colorScheme.surface,
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 16),
      child: TabBar(
        controller: controller,
        onTap: onTap,
        tabs: tabs.map((tab) => _buildTab(context, tab)).toList(),
        labelColor: selectedColor ?? tabBarTheme.labelColor,
        unselectedLabelColor:
            unselectedColor ?? tabBarTheme.unselectedLabelColor,
        indicatorColor: indicatorColor ?? tabBarTheme.indicatorColor,
        indicatorSize: indicatorSize,
        indicatorWeight: 3.0,
        indicatorPadding: const EdgeInsets.symmetric(horizontal: 8),
        labelStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
        isScrollable: isScrollable,
        tabAlignment: isScrollable ? TabAlignment.start : TabAlignment.fill,
        dividerColor: Colors.transparent,
      ),
    );
  }

  Widget _buildTab(BuildContext context, TabItem tab) {
    if (tab.icon != null || tab.customIcon != null) {
      return Tab(
        icon: tab.customIcon ?? Icon(tab.icon, size: 24),
        text: tab.label,
        iconMargin: const EdgeInsets.only(bottom: 4),
      );
    }

    return Tab(
      text: tab.label,
      height: 48,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(48);
}

/// Segmented tab bar for sleep analysis periods (daily, weekly, monthly)
class CustomSegmentedTabBar extends StatelessWidget {
  final List<String> segments;
  final int selectedIndex;
  final ValueChanged<int>? onSelectionChanged;
  final Color? backgroundColor;
  final Color? selectedColor;
  final Color? unselectedColor;

  const CustomSegmentedTabBar({
    super.key,
    required this.segments,
    required this.selectedIndex,
    this.onSelectionChanged,
    this.backgroundColor,
    this.selectedColor,
    this.unselectedColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: segments.asMap().entries.map((entry) {
          final index = entry.key;
          final segment = entry.value;
          final isSelected = index == selectedIndex;
          final isFirst = index == 0;
          final isLast = index == segments.length - 1;

          return Expanded(
            child: GestureDetector(
              onTap: () => onSelectionChanged?.call(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? selectedColor ?? theme.colorScheme.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.horizontal(
                    left: isFirst ? const Radius.circular(12) : Radius.zero,
                    right: isLast ? const Radius.circular(12) : Radius.zero,
                  ),
                ),
                child: Text(
                  segment,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                    color: isSelected
                        ? Colors.white
                        : unselectedColor ?? theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Pill-shaped tab bar for sleep quality metrics
class CustomPillTabBar extends StatelessWidget {
  final List<TabItem> tabs;
  final int selectedIndex;
  final ValueChanged<int>? onSelectionChanged;
  final Color? backgroundColor;
  final Color? selectedColor;
  final Color? unselectedColor;
  final EdgeInsetsGeometry? margin;

  const CustomPillTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    this.onSelectionChanged,
    this.backgroundColor,
    this.selectedColor,
    this.unselectedColor,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: tabs.asMap().entries.map((entry) {
            final index = entry.key;
            final tab = entry.value;
            final isSelected = index == selectedIndex;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => onSelectionChanged?.call(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? selectedColor ?? theme.colorScheme.primary
                        : backgroundColor ?? theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? Colors.transparent
                          : theme.colorScheme.outline.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (tab.icon != null || tab.customIcon != null) ...[
                        tab.customIcon ??
                            Icon(
                              tab.icon,
                              size: 16,
                              color: isSelected
                                  ? Colors.white
                                  : unselectedColor ??
                                      theme.colorScheme.onSurfaceVariant,
                            ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        tab.label,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight:
                              isSelected ? FontWeight.w500 : FontWeight.w400,
                          color: isSelected
                              ? Colors.white
                              : unselectedColor ??
                                  theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

/// Minimal tab bar for sleep tracking modes
class CustomMinimalTabBar extends StatelessWidget
    implements PreferredSizeWidget {
  final List<String> tabs;
  final TabController? controller;
  final ValueChanged<int>? onTap;

  const CustomMinimalTabBar({
    super.key,
    required this.tabs,
    this.controller,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.1),
            width: 0.5,
          ),
        ),
      ),
      child: TabBar(
        controller: controller,
        onTap: onTap,
        tabs: tabs
            .map((tab) => Tab(
                  text: tab,
                  height: 40,
                ))
            .toList(),
        labelColor: theme.colorScheme.primary,
        unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
        indicatorColor: theme.colorScheme.primary,
        indicatorWeight: 2.0,
        labelStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        dividerColor: Colors.transparent,
        tabAlignment: TabAlignment.fill,
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(40);
}
