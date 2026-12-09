import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/pets.dart';

class PetProgress {
  int level;
  int xp;
  int happiness;
  int feeds;

  PetProgress({
    this.level = 1,
    this.xp = 0,
    this.happiness = 90,
    this.feeds = 0,
  });

  int get xpMax => 100 + (level - 1) * 40;

  Map<String, dynamic> toJson() => {
        'level': level,
        'xp': xp,
        'happiness': happiness,
        'feeds': feeds,
      };

  static PetProgress fromJson(Map<String, dynamic> json) => PetProgress(
        level: (json['level'] as int?) ?? 1,
        xp: (json['xp'] as int?) ?? 0,
        happiness: (json['happiness'] as int?) ?? 90,
        feeds: (json['feeds'] as int?) ?? 0,
      );
}

class AppState extends ChangeNotifier {
  final FlutterTts _tts = FlutterTts();
  SharedPreferences? _prefs;

  bool initialized = false;
  String? userName;
  String? userEmail;

  String activePetId = 'dragon';
  List<PetModel> customPets = [];
  final Map<String, PetProgress> _progress = {};

  bool voiceEnabled = true;
  bool hapticsEnabled = true;
  bool sleeping = false;
  bool roamEnabled = false; // Default false: stays right where you drop it!
  String petSize = 'medium'; // 'small', 'medium', 'large'

  // Study Buddy Focus Timer
  Timer? _focusTimer;
  int focusRemainingSec = 0;
  String focusLabel = '';
  VoidCallback? onFocusFinished;

  bool get isLoggedIn => userEmail != null && userEmail!.isNotEmpty;

  List<PetModel> get allPets => [...customPets, ...builtInPets];

  PetModel get activePet =>
      allPets.firstWhere((p) => p.id == activePetId, orElse: () => builtInPets.first);

  PetProgress progressFor(String petId) =>
      _progress.putIfAbsent(petId, () => PetProgress());

  PetProgress get activeProgress => progressFor(activePet.id);

  int get totalLevels =>
      _progress.values.fold(0, (sum, p) => sum + p.level);

  int get totalFeeds =>
      _progress.values.fold(0, (sum, p) => sum + p.feeds);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    userName = _prefs?.getString('sl_user_name');
    userEmail = _prefs?.getString('sl_user_email');
    activePetId = _prefs?.getString('sl_active_pet') ?? 'dragon';
    voiceEnabled = _prefs?.getBool('sl_voice') ?? true;
    hapticsEnabled = _prefs?.getBool('sl_haptics') ?? true;
    petSize = _prefs?.getString('sl_size') ?? 'medium';
    roamEnabled = _prefs?.getBool('sl_roam') ?? false;

    final rawProgress = _prefs?.getString('sl_progress');
    if (rawProgress != null && rawProgress.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProgress) as Map<String, dynamic>;
        decoded.forEach((key, val) {
          if (val is Map<String, dynamic>) {
            _progress[key] = PetProgress.fromJson(val);
          }
        });
      } catch (_) {}
    }

    final rawCustom = _prefs?.getString('sl_custom_pets');
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final list = jsonDecode(rawCustom) as List<dynamic>;
        customPets = list
            .whereType<Map<String, dynamic>>()
            .map(PetModel.fromCustomJson)
            .where((p) => p.customFilePath != null && File(p.customFilePath!).existsSync())
            .toList();
      } catch (_) {}
    }

    try {
      await _tts.setLanguage('en-US');
      await _tts.setVolume(0.95);
    } catch (_) {}

    initialized = true;
    notifyListeners();
  }

  Future<void> signIn({required String name, required String email}) async {
    userName = name.trim().isEmpty ? 'Sprite Trainer' : name.trim();
    userEmail = email.trim().toLowerCase();
    await _prefs?.setString('sl_user_name', userName!);
    await _prefs?.setString('sl_user_email', userEmail!);
    notifyListeners();
  }

  Future<void> signOut() async {
    stopFocusTimer();
    userName = null;
    userEmail = null;
    await _prefs?.remove('sl_user_name');
    await _prefs?.remove('sl_user_email');
    notifyListeners();
  }

  Future<void> selectPet(String id) async {
    activePetId = id;
    sleeping = false;
    await _prefs?.setString('sl_active_pet', id);
    if (hapticsEnabled) HapticFeedback.lightImpact();
    notifyListeners();
  }

  Future<bool> grantXp(int amount, {int happyBoost = 8, bool isFeed = false}) async {
    final p = activeProgress;
    p.xp += amount;
    p.happiness = (p.happiness + happyBoost).clamp(0, 100);
    if (isFeed) p.feeds += 1;
    bool leveledUp = false;
    while (p.xp >= p.xpMax) {
      p.xp -= p.xpMax;
      p.level += 1;
      leveledUp = true;
    }
    await _saveProgress();
    notifyListeners();
    return leveledUp;
  }

  Future<void> _saveProgress() async {
    final map = <String, dynamic>{};
    _progress.forEach((k, v) => map[k] = v.toJson());
    await _prefs?.setString('sl_progress', jsonEncode(map));
  }

  Future<void> setVoiceEnabled(bool value) async {
    voiceEnabled = value;
    await _prefs?.setBool('sl_voice', value);
    if (!value) {
      try {
        await _tts.stop();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool value) async {
    hapticsEnabled = value;
    await _prefs?.setBool('sl_haptics', value);
    notifyListeners();
  }

  Future<void> setPetSize(String size) async {
    petSize = size;
    await _prefs?.setString('sl_size', size);
    if (hapticsEnabled) HapticFeedback.selectionClick();
    notifyListeners();
  }

  Future<void> toggleSleep() async {
    sleeping = !sleeping;
    if (hapticsEnabled) HapticFeedback.selectionClick();
    notifyListeners();
  }

  Future<void> toggleRoam() async {
    roamEnabled = !roamEnabled;
    await _prefs?.setBool('sl_roam', roamEnabled);
    if (hapticsEnabled) HapticFeedback.selectionClick();
    notifyListeners();
  }

  Future<void> speak(String text) async {
    if (!voiceEnabled || text.trim().isEmpty) return;
    final clean = text
        .replaceAll(RegExp(r'[^\w\s.,!?":;-]'), '')
        .trim();
    if (clean.isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setPitch(activePet.voicePitch.clamp(0.7, 1.6));
      await _tts.setSpeechRate(activePet.voiceRate.clamp(0.35, 0.7));
      await _tts.speak(clean);
    } catch (_) {}
  }

  void startFocusTimer(int minutes, String label) {
    _focusTimer?.cancel();
    focusRemainingSec = minutes * 60;
    focusLabel = label;
    sleeping = false;
    notifyListeners();

    _focusTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (focusRemainingSec <= 1) {
        t.cancel();
        focusRemainingSec = 0;
        focusLabel = '';
        notifyListeners();
        onFocusFinished?.call();
      } else {
        focusRemainingSec -= 1;
        notifyListeners();
      }
    });
  }

  void stopFocusTimer() {
    _focusTimer?.cancel();
    _focusTimer = null;
    focusRemainingSec = 0;
    focusLabel = '';
    notifyListeners();
  }

  Future<PetModel> addCustomPet({
    required String name,
    required String movement,
    required String quote,
    required String sourceImagePath,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final customDir = Directory('${dir.path}/custom_pets');
    if (!customDir.existsSync()) customDir.createSync(recursive: true);

    final id = 'custom-${DateTime.now().millisecondsSinceEpoch}';
    final destPath = '${customDir.path}/$id.png';
    await File(sourceImagePath).copy(destPath);

    final pet = PetModel.fromCustomJson({
      'id': id,
      'name': name.trim().isEmpty ? 'My Pet' : name.trim(),
      'movement': movement,
      'quote': quote.trim().isEmpty ? 'Hello from your phone!' : quote.trim(),
      'customFilePath': destPath,
    });

    customPets = [pet, ...customPets];
    activePetId = pet.id;
    await _prefs?.setString('sl_active_pet', pet.id);
    await _prefs?.setString(
      'sl_custom_pets',
      jsonEncode(customPets.map((e) => e.toCustomJson()).toList()),
    );
    notifyListeners();
    return pet;
  }

  Future<void> deleteCustomPet(String id) async {
    final idx = customPets.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    final pet = customPets[idx];
    if (pet.customFilePath != null) {
      try {
        final f = File(pet.customFilePath!);
        if (f.existsSync()) await f.delete();
      } catch (_) {}
    }
    customPets = [...customPets]..removeAt(idx);
    if (activePetId == id) {
      activePetId = builtInPets.first.id;
      await _prefs?.setString('sl_active_pet', activePetId);
    }
    await _prefs?.setString(
      'sl_custom_pets',
      jsonEncode(customPets.map((e) => e.toCustomJson()).toList()),
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    _tts.stop();
    super.dispose();
  }
}
