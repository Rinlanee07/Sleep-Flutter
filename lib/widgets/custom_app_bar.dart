import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Custom app bar widget for the sleep tracking application
/// Implements Therapeutic Minimalism design with clean, calming interface
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double elevation;
  final bool centerTitle;
  final PreferredSizeWidget? bottom;

  const CustomAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.showBackButton = true,
    this.onBackPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0,
    this.centerTitle = true,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AppBar(
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: foregroundColor ?? theme.appBarTheme.foregroundColor,
        ),
      ),
      leading: leading ??
          (showBackButton && Navigator.canPop(context)
              ? IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_rounded,
                    color: foregroundColor ?? theme.appBarTheme.foregroundColor,
                  ),
                  onPressed: onBackPressed ?? () => Navigator.pop(context),
                  tooltip: 'Back',
                )
              : null),
      actions: actions,
      backgroundColor: backgroundColor ?? theme.appBarTheme.backgroundColor,
      foregroundColor: foregroundColor ?? theme.appBarTheme.foregroundColor,
      elevation: elevation,
      shadowColor: theme.colorScheme.shadow.withValues(alpha: 0.2),
      surfaceTintColor: Colors.transparent,
      centerTitle: centerTitle,
      bottom: bottom,
      automaticallyImplyLeading: false,
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0.0),
      );
}

/// Specialized app bar for the sleep dashboard with quick actions
class CustomSleepDashboardAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String greeting;
  final VoidCallback? onProfileTap;
  final VoidCallback? onSettingsTap;

  const CustomSleepDashboardAppBar({
    super.key,
    required this.greeting,
    this.onProfileTap,
    this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            greeting,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            'Sleep Dashboard',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.person_outline_rounded,
            color: theme.colorScheme.onSurface,
          ),
          onPressed: onProfileTap ??
              () => Navigator.pushNamed(context, '/sleep-goals'),
          tooltip: 'Profile',
        ),
        IconButton(
          icon: Icon(
            Icons.settings_outlined,
            color: theme.colorScheme.onSurface,
          ),
          onPressed: onSettingsTap ??
              () => Navigator.pushNamed(context, '/sleep-goals'),
          tooltip: 'Settings',
        ),
        const SizedBox(width: 8),
      ],
      backgroundColor: theme.appBarTheme.backgroundColor,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

/// Specialized app bar for sleep tracking with session controls
class CustomSleepTrackingAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final bool isTracking;
  final VoidCallback? onStopTracking;
  final VoidCallback? onPauseTracking;

  const CustomSleepTrackingAppBar({
    super.key,
    required this.isTracking,
    this.onStopTracking,
    this.onPauseTracking,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      title: Text(
        isTracking ? 'Sleep Tracking Active' : 'Sleep Tracking',
        style: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
        ),
      ),
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_ios_rounded,
          color: theme.colorScheme.onSurface,
        ),
        onPressed: () => Navigator.pop(context),
        tooltip: 'Back',
      ),
      actions: isTracking
          ? [
              IconButton(
                icon: Icon(
                  Icons.pause_rounded,
                  color: theme.colorScheme.primary,
                ),
                onPressed: onPauseTracking,
                tooltip: 'Pause Tracking',
              ),
              IconButton(
                icon: Icon(
                  Icons.stop_rounded,
                  color: theme.colorScheme.error,
                ),
                onPressed: onStopTracking,
                tooltip: 'Stop Tracking',
              ),
              const SizedBox(width: 8),
            ]
          : null,
      backgroundColor: theme.appBarTheme.backgroundColor,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
