import 'package:flutter/material.dart';

import 'app_demo_screen.dart';
import 'app_theme.dart';
import 'contact_mdoc_screen.dart';
import 'notification_overlay.dart';
import 'voice_input_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medic Mike',
      debugShowCheckedModeBanner: false,
      navigatorKey: appNotificationNavigatorKey,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: MedicMikeColors.background,
        colorScheme: ColorScheme.fromSeed(seedColor: MedicMikeColors.blue)
            .copyWith(
              primary: MedicMikeColors.blue,
              secondary: MedicMikeColors.gold,
              surface: Colors.white,
              onPrimary: Colors.white,
              onSecondary: MedicMikeColors.deepBlue,
              onSurface: MedicMikeColors.ink,
            ),
        appBarTheme: const AppBarTheme(
          backgroundColor: MedicMikeColors.blue,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: MedicMikeColors.blue,
            foregroundColor: Colors.white,
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        fontFamily: 'Roboto',
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final tiles = <_HomeTileData>[
      _HomeTileData(
        Icons.record_voice_over_outlined,
        'Voice Input',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const VoiceInputScreen()),
        ),
      ),
      _HomeTileData(
        Icons.health_and_safety_outlined,
        'Scene Assessment',
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AppDemoScreen())),
      ),
      const _HomeTileData(Icons.medical_services_outlined, 'Procedure\nManual'),
      _HomeTileData(
        Icons.medical_services_outlined,
        'Contact M-DOC',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ContactMdocScreen()),
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Medic Mike',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
            color: MedicMikeColors.gold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: Container(height: 4, color: MedicMikeColors.gold),
        ),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final horizontalPadding = width < 420 ? 20.0 : 32.0;
            final spacing = 14.0;
            final tileWidth = (width - horizontalPadding * 2 - spacing) / 2;
            final tileHeight = (tileWidth * 0.9).clamp(142.0, 190.0);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                22,
                horizontalPadding,
                24,
              ),
              child: Column(
                children: [
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: tiles.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: spacing,
                      mainAxisSpacing: spacing,
                      mainAxisExtent: tileHeight,
                    ),
                    itemBuilder: (context, index) =>
                        _HomeTile(data: tiles[index]),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HomeTileData {
  const _HomeTileData(this.icon, this.label, {this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
}

class _HomeTile extends StatelessWidget {
  const _HomeTile({required this.data});

  final _HomeTileData data;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: data.onTap == null ? 2 : 5,
      shadowColor: MedicMikeColors.blue.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: data.onTap == null
              ? MedicMikeColors.border
              : MedicMikeColors.gold,
          width: data.onTap == null ? 1 : 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: data.onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: data.onTap == null
                    ? const Color(0xFFEAF0F9)
                    : const Color(0xFFFFF2D3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                data.icon,
                size: 42,
                color: data.onTap == null
                    ? MedicMikeColors.blue
                    : MedicMikeColors.deepBlue,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              data.label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: MedicMikeColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
