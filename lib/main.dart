import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';

import '../core/app_export.dart';
import '../widgets/custom_error_widget.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_bar.dart';
import '../widgets/custom_tab_bar.dart';
import 'widgets/app_background.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool _hasShownError = false;

  ErrorWidget.builder = (FlutterErrorDetails details) {
    if (!_hasShownError) {
      _hasShownError = true;

      // Reset flag after 3 seconds to allow error widget on new screens
      Future.delayed(Duration(seconds: 5), () {
        _hasShownError = false;
      });

      return CustomErrorWidget(
        errorDetails: details,
      );
    }
    return SizedBox.shrink();
  };

  // 🚨 CRITICAL: Device orientation lock - DO NOT REMOVE
  Future.wait([
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])
  ]).then((value) {
    runApp(MyApp());
  });
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Sizer(builder: (context, orientation, screenType) {
      return MaterialApp(
        title: 'sleeptracker',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        // 🚨 CRITICAL: NEVER REMOVE OR MODIFY
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(1.0),
            ),
            child: child!,
          );
        },
        // END CRITICAL SECTION
        debugShowCheckedModeBanner: false,
        home: const WidgetGallery(),
      );
    });
  }
}

class WidgetGallery extends StatelessWidget {
  const WidgetGallery({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'Widgets Gallery', showBackButton: false),
      body: AppBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _GalleryTile(
              title: 'CustomAppBar',
              subtitle: 'App bars variants',
              icon: Icons.title,
              builder: (ctx) => const AppBarDemoPage(),
            ),
            _GalleryTile(
              title: 'CustomBottomBar',
              subtitle: 'Bottom navigation variants',
              icon: Icons.space_dashboard,
              builder: (ctx) => const BottomBarDemoPage(),
            ),
            _GalleryTile(
              title: 'CustomTabBar',
              subtitle: 'Tabs and segmented controls',
              icon: Icons.tab,
              builder: (ctx) => const TabBarDemoPage(),
            ),
            _GalleryTile(
              title: 'CustomImageWidget',
              subtitle: 'Network image with cache + fallback',
              icon: Icons.image,
              builder: (ctx) => const ImageWidgetDemoPage(),
            ),
            _GalleryTile(
              title: 'CustomIconWidget',
              subtitle: 'Material icon by string name',
              icon: Icons.widgets,
              builder: (ctx) => const IconWidgetDemoPage(),
            ),
            _GalleryTile(
              title: 'CustomErrorWidget',
              subtitle: 'Flutter ErrorWidget override demo',
              icon: Icons.error_outline,
              builder: (ctx) => const ErrorWidgetDemoPage(),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final WidgetBuilder builder;

  const _GalleryTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: builder),
        ),
      ),
    );
  }
}

class AppBarDemoPage extends StatelessWidget {
  const AppBarDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: CustomAppBar(
          title: 'Custom App Bars',
          bottom: const TabBar(tabs: [
            Tab(text: 'Base'),
            Tab(text: 'Dashboard'),
            Tab(text: 'Tracking'),
          ]),
        ),
        body: TabBarView(
          children: [
            Center(child: Text('Base AppBar')),
            Scaffold(
              appBar: CustomSleepDashboardAppBar(greeting: 'Good evening'),
              body: const Center(child: Text('Dashboard AppBar')),
            ),
            Scaffold(
              appBar: const CustomSleepTrackingAppBar(isTracking: true),
              body: const Center(child: Text('Tracking AppBar')),
            ),
          ],
        ),
      ),
    );
  }
}

class BottomBarDemoPage extends StatefulWidget {
  const BottomBarDemoPage({super.key});

  @override
  State<BottomBarDemoPage> createState() => _BottomBarDemoPageState();
}

class _BottomBarDemoPageState extends State<BottomBarDemoPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: const CustomAppBar(
          title: 'Custom Bottom Bars',
          bottom: TabBar(tabs: [
            Tab(text: 'Standard'),
            Tab(text: 'Floating'),
            Tab(text: 'Minimal'),
          ]),
        ),
        body: TabBarView(
          children: [
            _BottomHost(
              bottom: CustomBottomBar(
                currentIndex: _index,
                onTap: (i) => setState(() => _index = i),
              ),
              index: _index,
            ),
            _BottomHost(
              bottom: CustomFloatingBottomBar(
                currentIndex: _index,
                onTap: (i) => setState(() => _index = i),
              ),
              index: _index,
            ),
            _BottomHost(
              bottom: CustomMinimalBottomBar(
                currentIndex: _index,
                onTap: (i) => setState(() => _index = i),
              ),
              index: _index.clamp(0, 1),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomHost extends StatelessWidget {
  final Widget bottom;
  final int index;

  const _BottomHost({required this.bottom, required this.index});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text('Current index: $index')),
      bottomNavigationBar: bottom,
    );
  }
}

class TabBarDemoPage extends StatefulWidget {
  const TabBarDemoPage({super.key});

  @override
  State<TabBarDemoPage> createState() => _TabBarDemoPageState();
}

class _TabBarDemoPageState extends State<TabBarDemoPage>
    with SingleTickerProviderStateMixin {
  late TabController controller;
  int pillIndex = 0;

  @override
  void initState() {
    super.initState();
    controller = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Custom Tab Bars',
        bottom: CustomTabBar(
          tabs: const [
            TabItem(label: 'Overview', icon: Icons.dashboard_outlined),
            TabItem(label: 'Trends', icon: Icons.show_chart),
            TabItem(label: 'Profile', icon: Icons.person_outline),
          ],
          controller: controller,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          CustomSegmentedTabBar(
            segments: const ['Daily', 'Weekly', 'Monthly'],
            selectedIndex: 1,
            onSelectionChanged: (_) {},
          ),
          const SizedBox(height: 8),
          CustomPillTabBar(
            tabs: const [
              TabItem(label: 'Sleep'),
              TabItem(label: 'Quality'),
              TabItem(label: 'Heart'),
              TabItem(label: 'Snore'),
            ],
            selectedIndex: pillIndex,
            onSelectionChanged: (i) => setState(() => pillIndex = i),
          ),
          const SizedBox(height: 16),
          Center(child: Text('Selected pill index: $pillIndex')),
        ],
      ),
    );
  }
}

class ImageWidgetDemoPage extends StatelessWidget {
  const ImageWidgetDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'CustomImageWidget'),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            CustomImageWidget(
              imageUrl:
                  'https://images.unsplash.com/photo-1519125323398-675f0ddb6308?w=1200',
              width: 180,
              height: 120,
              fit: BoxFit.cover,
            ),
            SizedBox(height: 16),
            CustomImageWidget(
              imageUrl: 'https://invalid.url/404.jpg',
              width: 120,
              height: 120,
              fit: BoxFit.cover,
            ),
          ],
        ),
      ),
    );
  }
}

class IconWidgetDemoPage extends StatelessWidget {
  const IconWidgetDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'CustomIconWidget'),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        children: const [
          CustomIconWidget(iconName: 'sleep', size: 28),
          CustomIconWidget(iconName: 'bedtime', size: 28),
          CustomIconWidget(iconName: 'favorite', size: 28),
          CustomIconWidget(iconName: 'alarm', size: 28),
          CustomIconWidget(iconName: 'heart_broken', size: 28),
          CustomIconWidget(iconName: 'local_fire_department', size: 28),
          CustomIconWidget(iconName: 'settings', size: 28),
          CustomIconWidget(iconName: 'widgets', size: 28),
        ],
      ),
    );
  }
}

class ErrorWidgetDemoPage extends StatelessWidget {
  const ErrorWidgetDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'CustomErrorWidget'),
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            // Intentionally cause an error to show CustomErrorWidget
            // ignore: invalid_use_of_protected_member
            (null as dynamic).call();
          },
          child: const Text('Trigger Flutter Error'),
        ),
      ),
    );
  }
}
