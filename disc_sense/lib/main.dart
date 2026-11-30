import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'game_model.dart';
import 'stats_page.dart';
import 'video_page.dart';
import 'settings_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPaintSizeEnabled = false; // Enable visual debugging of layout issues
  final gameModel = await GameModel.create();
  runApp(DiscSenseApp(gameModel: gameModel));
}

class DiscSenseApp extends StatelessWidget {
  const DiscSenseApp({super.key, this.gameModel});

  final GameModel? gameModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Disc Sense',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B5B),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7FAF8),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: AppShell(gameModel: gameModel),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.gameModel});

  final GameModel? gameModel;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final pages = <Widget>[
      HomePage(
        onOpenStats: () => setState(() => _selectedIndex = 1),
        onOpenVideo: () => setState(() => _selectedIndex = 2),
        onOpenSettings: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
        },
      ),
      StatsPage(gameModel: widget.gameModel),
      const VideoPage(),
    ];

    return Scaffold(
      body: Row(
        children: [
          Expanded(
            child: IndexedStack(index: _selectedIndex, children: pages),
          ),
          if (isLandscape)
            SafeArea(
              child: NavigationRail(
                selectedIndex: _selectedIndex,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: (index) {
                  setState(() => _selectedIndex = index);
                },
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: Text('Home'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.sports_outlined),
                    selectedIcon: Icon(Icons.sports),
                    label: Text('Stats'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.videocam_outlined),
                    selectedIcon: Icon(Icons.videocam),
                    label: Text('Record'),
                  ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: isLandscape
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.sports_outlined),
                  selectedIcon: Icon(Icons.sports),
                  label: 'Stats',
                ),
                NavigationDestination(
                  icon: Icon(Icons.videocam_outlined),
                  selectedIcon: Icon(Icons.videocam),
                  label: 'Record',
                ),
              ],
            ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onOpenStats,
    required this.onOpenVideo,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenStats;
  final VoidCallback onOpenVideo;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Disc Sense'),
        actions: [
          IconButton(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Game day, simplified.',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Track the game and capture every important moment.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          _HomeActionCard(
            icon: Icons.sports,
            title: 'Record game stats',
            subtitle: 'Track points, assists, blocks, and more.',
            color: Theme.of(context).colorScheme.primaryContainer,
            onPressed: onOpenStats,
          ),
          const SizedBox(height: 12),
          _HomeActionCard(
            icon: Icons.videocam,
            title: 'Record video',
            subtitle: 'Capture the action for review later.',
            color: Theme.of(context).colorScheme.secondaryContainer,
            onPressed: onOpenVideo,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(
                    Icons.insights,
                    size: 32,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'Your recent games and recordings will appear here.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeActionCard extends StatelessWidget {
  const _HomeActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, size: 36),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
