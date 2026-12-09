import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  final AppState state;

  const ProfileScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final name = state.userName ?? 'Sprite Trainer';
    final email = state.userEmail ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        InkCard(
          color: AppColors.butter,
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.coral,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.ink, width: 2),
                ),
                child: Center(
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'S',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Stats Row
        Row(
          children: [
            Expanded(
              child: _statTile('Companions', '${state.allPets.length}', '🐾'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statTile('Total Levels', '${state.totalLevels == 0 ? 1 : state.totalLevels}', '⭐'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statTile('Snacks Fed', '${state.totalFeeds}', '🍪'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Settings Card
        InkCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.coral,
                title: const Text(
                  'Voice Talking (TTS)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                subtitle: const Text(
                  'Pets speak their lines aloud on your phone',
                  style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                ),
                value: state.voiceEnabled,
                onChanged: (v) => state.setVoiceEnabled(v),
              ),
              const Divider(color: AppColors.border, height: 1),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.coral,
                title: const Text(
                  'Haptic Feedback',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                subtitle: const Text(
                  'Tactile bounce vibration on taps and tricks',
                  style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                ),
                value: state.hapticsEnabled,
                onChanged: (v) => state.setHapticsEnabled(v),
              ),
              const Divider(color: AppColors.border, height: 1),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.coral,
                title: const Text(
                  'Free Roam Mode',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                subtitle: const Text(
                  'Off = stays right where you drag & drop it',
                  style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                ),
                value: state.roamEnabled,
                onChanged: (_) => state.toggleRoam(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        InkCard(
          color: AppColors.surfaceTint,
          child: const Row(
            children: [
              Text('✨', style: TextStyle(fontSize: 20)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'SpriteLab Mobile v1.0 · All pets, levels, and custom PNG companions are stored locally on your device.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        CoralButton(
          label: 'Sign Out',
          background: AppColors.roseSoft,
          foreground: AppColors.rose,
          onPressed: () => state.signOut(),
        ),
      ],
    );
  }

  Widget _statTile(String label, String value, String emoji) {
    return InkCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      radius: 14,
      shadowOffset: 2,
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
