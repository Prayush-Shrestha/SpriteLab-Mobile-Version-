import 'package:flutter/material.dart';
import 'screens/auth_screen.dart';
import 'screens/gallery_screen.dart';
import 'screens/pet_stage_screen.dart';
import 'screens/profile_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SpriteLabMobileApp());
}

class SpriteLabMobileApp extends StatefulWidget {
  const SpriteLabMobileApp({super.key});

  @override
  State<SpriteLabMobileApp> createState() => _SpriteLabMobileAppState();
}

class _SpriteLabMobileAppState extends State<SpriteLabMobileApp> {
  final AppState _state = AppState();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _state.init();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpriteLab Mobile',
      debugShowCheckedModeBanner: false,
      theme: buildSpriteLabTheme(),
      home: AnimatedBuilder(
        animation: _state,
        builder: (context, _) {
          if (!_state.initialized) {
            return const Scaffold(
              backgroundColor: AppColors.cream,
              body: Center(
                child: CircularProgressIndicator(color: AppColors.coral),
              ),
            );
          }

          if (!_state.isLoggedIn) {
            return AuthScreen(state: _state);
          }

          return Scaffold(
            backgroundColor: AppColors.cream,
            appBar: AppBar(
              title: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.ink, width: 1.8),
                    ),
                    child: Image.asset('assets/icon.png', fit: BoxFit.contain),
                  ),
                  const SizedBox(width: 9),
                  const Text('spritelab'),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.coralSoft,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: AppColors.coral, width: 1.2),
                    ),
                    child: const Text(
                      'MOBILE',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: AppColors.coral,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            body: IndexedStack(
              index: _tab,
              children: [
                PetStageScreen(state: _state),
                GalleryScreen(
                  state: _state,
                  onPetSelected: () => setState(() => _tab = 0),
                ),
                ProfileScreen(state: _state),
              ],
            ),
            bottomNavigationBar: Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.ink, width: 2)),
              ),
              child: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                backgroundColor: AppColors.surface,
                indicatorColor: AppColors.butter,
                height: 64,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.pets_outlined),
                    selectedIcon: Icon(Icons.pets_rounded),
                    label: 'Playground',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view_rounded),
                    label: 'Studio',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
