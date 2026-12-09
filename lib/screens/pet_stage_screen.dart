import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_sprite_image.dart';

class _Particle {
  final String symbol;
  final double startX;
  final double startY;
  final double dx;
  final double dy;
  final DateTime createdAt;

  _Particle({
    required this.symbol,
    required this.startX,
    required this.startY,
    required this.dx,
    required this.dy,
    required this.createdAt,
  });
}

class PetStageScreen extends StatefulWidget {
  final AppState state;

  const PetStageScreen({super.key, required this.state});

  @override
  State<PetStageScreen> createState() => _PetStageScreenState();
}

class _PetStageScreenState extends State<PetStageScreen>
    with TickerProviderStateMixin {
  final _sayCtrl = TextEditingController();
  final _rand = math.Random();

  // Playground coordinates (normalized 0..1 within playground bounds)
  double _petX = 0.5;
  double _petY = 0.58;
  int _facing = 1; // 1 = right, -1 = left
  double _roamVx = 0.0045;
  double _roamVy = 0.0022;

  // Bouncy ball physics
  bool _ballActive = false;
  double _ballX = 0.5;
  double _ballY = 0.2;
  double _ballVx = 0.012;
  double _ballVy = 0.0;
  int _ballCatches = 0;

  // Speech bubble & animation states
  String _bubble = '';
  Timer? _bubbleTimer;
  Timer? _blinkTimer;
  Timer? _physicsTimer;
  bool _isBlinking = false;
  bool _walkFrame = false;
  int _tickCount = 0;

  // Expressive trick animations
  late final AnimationController _idleCtrl;
  late final AnimationController _trickCtrl;
  String _trickType = 'none'; // 'jump', 'spin', 'munch'

  final List<_Particle> _particles = [];
  String? _lastPetId;

  @override
  void initState() {
    super.initState();
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _trickCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _trickType = 'none');
        }
      });

    widget.state.onFocusFinished = () async {
      final leveledUp = await widget.state.grantXp(50, happyBoost: 20);
      _triggerTrick('spin');
      _spawnParticles(['🎉', '★', '✦', '⚡'], 12);
      _showBubble(
        leveledUp
            ? '🎉 Focus done! LEVEL ${widget.state.activeProgress.level}!'
            : '⏱ Focus complete! Great job — take a break!',
        durationMs: 4800,
      );
    };

    _scheduleBlink();
    _startPhysicsLoop();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _greetCurrentPet();
    });
  }

  void _greetCurrentPet() {
    final pet = widget.state.activePet;
    _lastPetId = pet.id;
    _petY = pet.isFlying ? 0.42 : 0.62;
    _triggerTrick('jump');
    _spawnParticles(pet.particles, 7);
    _showBubble(pet.phrases.first, durationMs: 3600);
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    final delayMs = 2100 + _rand.nextInt(2500);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      setState(() => _isBlinking = true);
      Timer(const Duration(milliseconds: 170), () {
        if (!mounted) return;
        setState(() => _isBlinking = false);
        _scheduleBlink();
      });
    });
  }

  void _startPhysicsLoop() {
    _physicsTimer?.cancel();
    _physicsTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted) return;
      _tickCount++;
      bool needsSetState = false;

      // Expire particles after 850ms
      final now = DateTime.now();
      final beforeLen = _particles.length;
      _particles.removeWhere((p) => now.difference(p.createdAt).inMilliseconds > 850);
      if (_particles.length != beforeLen || _particles.isNotEmpty) {
        needsSetState = true;
      }

      final pet = widget.state.activePet;
      if (_lastPetId != pet.id) {
        _lastPetId = pet.id;
        _greetCurrentPet();
        return;
      }

      if (!widget.state.sleeping) {
        if (_ballActive) {
          // 60 FPS Bouncy Ball physics
          _ballVy += 0.0014;
          _ballX += _ballVx;
          _ballY += _ballVy;

          if (_ballY >= 0.84) {
            _ballY = 0.84;
            _ballVy = _ballVy.abs() > 0.008 ? -_ballVy * 0.72 : 0;
            _ballVx *= 0.96;
          }
          if (_ballX <= 0.1) {
            _ballX = 0.1;
            _ballVx = _ballVx.abs() * 0.88;
          } else if (_ballX >= 0.9) {
            _ballX = 0.9;
            _ballVx = -_ballVx.abs() * 0.88;
          }

          // Pet chases the ball!
          final dx = _ballX - _petX;
          final dy = _ballY - _petY;
          final dist = math.sqrt(dx * dx + dy * dy);
          if (dist < 0.14) {
            _ballCatches++;
            _ballVy = -0.028;
            _ballVx = (_rand.nextBool() ? 1 : -1) * (0.012 + _rand.nextDouble() * 0.01);
            _onCatchBall();
            if (_ballCatches >= 3) {
              Future.delayed(const Duration(milliseconds: 650), () {
                if (mounted) setState(() => _ballActive = false);
              });
            }
          } else {
            _petX = (_petX + (dx / dist) * 0.014).clamp(0.14, 0.86);
            if (pet.isFlying) {
              _petY = (_petY + (dy / dist) * 0.012).clamp(0.24, 0.78);
            }
            if (dx.abs() > 0.01) _facing = dx >= 0 ? 1 : -1;
            if (_tickCount % 12 == 0) _walkFrame = !_walkFrame;
          }
          needsSetState = true;
        } else if (widget.state.roamEnabled) {
          // Optional Roam mode
          _petX += _roamVx;
          if (_petX <= 0.16) {
            _petX = 0.16;
            _roamVx = _roamVx.abs();
            _facing = 1;
          } else if (_petX >= 0.84) {
            _petX = 0.84;
            _roamVx = -_roamVx.abs();
            _facing = -1;
          }
          if (pet.isFlying) {
            _petY += _roamVy;
            if (_petY <= 0.28 || _petY >= 0.66) _roamVy = -_roamVy;
          }
          if (_tickCount % 16 == 0) _walkFrame = !_walkFrame;
          needsSetState = true;
        } else if (_walkFrame) {
          _walkFrame = false;
          needsSetState = true;
        }
      }

      if (needsSetState) setState(() {});
    });
  }

  Future<void> _onCatchBall() async {
    if (widget.state.hapticsEnabled) HapticFeedback.mediumImpact();
    final leveledUp = await widget.state.grantXp(15, happyBoost: 12);
    _triggerTrick('jump');
    _spawnParticles(['🎾', '★', '✦'], 8);
    _showBubble(
      leveledUp
          ? '🎉 LEVEL ${widget.state.activeProgress.level}! Nice catch!'
          : 'Got it! 🎾 (+15 XP)',
      durationMs: 2600,
    );
  }

  void _triggerTrick(String kind) {
    setState(() => _trickType = kind);
    _trickCtrl.duration = Duration(milliseconds: kind == 'spin' ? 740 : 540);
    _trickCtrl.forward(from: 0);
  }

  void _spawnParticles(List<String> symbols, int count) {
    final now = DateTime.now();
    for (int i = 0; i < count; i++) {
      final angle = (math.pi * 2 * i) / count + (_rand.nextDouble() - 0.5) * 0.4;
      final dist = 38 + _rand.nextDouble() * 44;
      _particles.add(
        _Particle(
          symbol: symbols[_rand.nextInt(symbols.length)],
          startX: _petX,
          startY: _petY,
          dx: math.cos(angle) * dist,
          dy: math.sin(angle) * dist - 22,
          createdAt: now,
        ),
      );
    }
    setState(() {});
  }

  void _showBubble(String text, {int durationMs = 3400, bool speak = true}) {
    _bubbleTimer?.cancel();
    setState(() => _bubble = text);
    if (speak) widget.state.speak(text);
    _bubbleTimer = Timer(Duration(milliseconds: durationMs), () {
      if (mounted) setState(() => _bubble = '');
    });
  }

  Future<void> _handleTapPet() async {
    if (widget.state.sleeping) await widget.state.toggleSleep();
    if (widget.state.hapticsEnabled) HapticFeedback.lightImpact();
    final pet = widget.state.activePet;
    final leveledUp = await widget.state.grantXp(8, happyBoost: 6);
    _triggerTrick('jump');
    _spawnParticles(pet.particles, 7);
    final line = leveledUp
        ? '🎉 LEVEL UP! I\'m now Level ${widget.state.activeProgress.level}!'
        : pet.phrases[_rand.nextInt(pet.phrases.length)];
    _showBubble(line, durationMs: leveledUp ? 4200 : 3200);
  }

  Future<void> _handleDoubleTapPet() async {
    if (widget.state.sleeping) await widget.state.toggleSleep();
    if (widget.state.hapticsEnabled) HapticFeedback.heavyImpact();
    final leveledUp = await widget.state.grantXp(12, happyBoost: 10);
    _triggerTrick('spin');
    _spawnParticles(['★', '✦', '⚡', '🎉'], 12);
    _showBubble(
      leveledUp
          ? '🎉 SUPER TRICK! LEVEL ${widget.state.activeProgress.level}!'
          : '★ SUPER TRICK! ★',
      durationMs: 3200,
    );
  }

  Future<void> _handleFeed() async {
    if (widget.state.sleeping) await widget.state.toggleSleep();
    if (widget.state.hapticsEnabled) HapticFeedback.mediumImpact();
    final pet = widget.state.activePet;
    final leveledUp = await widget.state.grantXp(25, happyBoost: 22, isFeed: true);
    _triggerTrick('munch');
    _spawnParticles([pet.snackIcon, '♥', '✦', '★'], 10);
    _showBubble(
      leveledUp
          ? '🎉 LEVEL ${widget.state.activeProgress.level}! That ${pet.snackName} was delicious!'
          : 'Yum! Loved the ${pet.snackName}! ${pet.snackIcon} (+25 XP)',
      durationMs: 3800,
    );
  }

  void _handleThrowBall() {
    if (widget.state.sleeping) widget.state.toggleSleep();
    if (widget.state.hapticsEnabled) HapticFeedback.mediumImpact();
    setState(() {
      _ballActive = true;
      _ballCatches = 0;
      _ballX = 0.2 + _rand.nextDouble() * 0.6;
      _ballY = 0.16;
      _ballVx = (_rand.nextBool() ? 1 : -1) * 0.015;
      _ballVy = -0.008;
    });
    _showBubble('Ooh, a ball! I\'ll catch it! 🎾', durationMs: 2400);
  }

  void _handleSay() {
    final text = _sayCtrl.text.trim();
    _sayCtrl.clear();
    FocusScope.of(context).unfocus();
    final pet = widget.state.activePet;
    final line = text.isNotEmpty
        ? text
        : pet.phrases[_rand.nextInt(pet.phrases.length)];
    _triggerTrick('jump');
    _spawnParticles(pet.particles, 6);
    _showBubble(line, durationMs: 3800);
  }

  double _petPixelSize() {
    switch (widget.state.petSize) {
      case 'small':
        return 92;
      case 'large':
        return 146;
      default:
        return 118;
    }
  }

  @override
  void dispose() {
    _sayCtrl.dispose();
    _bubbleTimer?.cancel();
    _blinkTimer?.cancel();
    _physicsTimer?.cancel();
    _idleCtrl.dispose();
    _trickCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pet = state.activePet;
    final prog = state.activeProgress;
    final spritePx = _petPixelSize();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
      children: [
        // Top Status Bar (Pet name + Voice + Sleep + Roam)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        pet.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.mintSoft,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: AppColors.mint, width: 1.4),
                        ),
                        child: Text(
                          pet.movement,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: AppColors.mint,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    state.roamEnabled
                        ? 'Roaming freely · Tap, double-tap, or drag!'
                        : 'Pinned where you drop · Tap or double-tap for trick!',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            _roundIconBtn(
              icon: state.voiceEnabled ? '🗣' : '🔇',
              active: state.voiceEnabled,
              onTap: () => state.setVoiceEnabled(!state.voiceEnabled),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // LIVE INTERACTIVE PLAYGROUND
        InkCard(
          padding: EdgeInsets.zero,
          color: AppColors.butter,
          radius: 24,
          shadowOffset: 4,
          child: SizedBox(
            height: 310,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: LayoutBuilder(
                builder: (ctx, box) {
                  final w = box.maxWidth;
                  final h = box.maxHeight;
                  final px = (_petX * w).clamp(spritePx * 0.55, w - spritePx * 0.55);
                  final py = (_petY * h).clamp(spritePx * 0.65, h - spritePx * 0.45);

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Soft cream floor band
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 82,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceTint,
                            border: Border(
                              top: BorderSide(color: AppColors.ink, width: 2),
                            ),
                          ),
                        ),
                      ),

                      // Cute corner hint badge
                      Positioned(
                        top: 10,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: AppColors.ink, width: 1.5),
                          ),
                          child: Text(
                            state.sleeping
                                ? '💤 Napping...'
                                : state.roamEnabled
                                    ? '🚶 Roam Mode'
                                    : '📌 Stay Mode',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ),

                      // Bouncy Ball Toy
                      if (_ballActive)
                        Positioned(
                          left: (_ballX * w - 20).clamp(6, w - 46),
                          top: (_ballY * h - 20).clamp(6, h - 46),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const RadialGradient(
                                center: Alignment(-0.3, -0.35),
                                colors: [Color(0xFFFFE55C), Color(0xFFFF6B35)],
                              ),
                              border: Border.all(color: AppColors.ink, width: 2),
                              boxShadow: const [
                                BoxShadow(color: AppColors.ink, offset: Offset(2, 2)),
                              ],
                            ),
                            child: const Center(
                              child: Text('🎾', style: TextStyle(fontSize: 18)),
                            ),
                          ),
                        ),

                      // Floating Particles
                      for (final p in _particles) _buildParticle(p, w, h),

                      // Pet Shadow
                      Positioned(
                        left: px - spritePx * 0.34,
                        top: py + spritePx * 0.38,
                        child: Container(
                          width: spritePx * 0.68,
                          height: 13,
                          decoration: BoxDecoration(
                            color: AppColors.ink.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),

                      // Speech Bubble directly above pet head
                      if (_bubble.isNotEmpty)
                        Positioned(
                          left: (px - 105).clamp(10, w - 220),
                          top: (py - spritePx * 0.56 - 48).clamp(10, h - 120),
                          child: Container(
                            width: 210,
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                            decoration: BoxDecoration(
                              color: AppColors.ink,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: pet.accent, width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  offset: Offset(0, 4),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Text(
                              _bubble,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ),

                      // Draggable & Animated Pet!
                      Positioned(
                        left: px - spritePx / 2,
                        top: py - spritePx / 2,
                        child: GestureDetector(
                          onTap: _handleTapPet,
                          onDoubleTap: _handleDoubleTapPet,
                          onPanUpdate: (details) {
                            setState(() {
                              _petX = ((px + details.delta.dx) / w).clamp(0.14, 0.86);
                              _petY = ((py + details.delta.dy) / h).clamp(0.24, 0.80);
                              if (details.delta.dx.abs() > 0.8) {
                                _facing = details.delta.dx >= 0 ? 1 : -1;
                              }
                            });
                          },
                          onPanEnd: (_) {
                            if (state.hapticsEnabled) HapticFeedback.selectionClick();
                          },
                          child: AnimatedBuilder(
                            animation: Listenable.merge([_idleCtrl, _trickCtrl]),
                            builder: (_, child) {
                              final t = _idleCtrl.value * math.pi * 2;
                              double dy = 0;
                              double rot = 0;
                              double scaleX = 1;
                              double scaleY = 1;

                              if (state.sleeping) {
                                dy = math.sin(t) * 2.5 + 4;
                                scaleX = 1.06 + math.sin(t) * 0.03;
                                scaleY = 0.88 - math.sin(t) * 0.03;
                              } else if (_trickType == 'spin') {
                                final v = _trickCtrl.value;
                                dy = -math.sin(v * math.pi) * 44;
                                rot = v * math.pi * 2;
                              } else if (_trickType == 'jump') {
                                final v = _trickCtrl.value;
                                dy = -math.sin(v * math.pi) * 32;
                                scaleX = 1 - math.sin(v * math.pi) * 0.08;
                                scaleY = 1 + math.sin(v * math.pi) * 0.1;
                              } else if (_trickType == 'munch') {
                                final v = _trickCtrl.value * math.pi * 4;
                                dy = -math.sin(v).abs() * 10;
                                rot = math.sin(v) * 0.14;
                              } else {
                                // Character-specific alive idle animation!
                                if (pet.isFlying) {
                                  dy = math.sin(t) * 9 - 4;
                                  rot = math.sin(t) * 0.06;
                                } else if (pet.movement == 'Hopper') {
                                  final hop = math.max(0.0, math.sin(t * 2));
                                  dy = -hop * 12;
                                } else {
                                  dy = math.sin(t) * 3;
                                  rot = math.sin(t) * 0.03;
                                }
                              }

                              return Transform.translate(
                                offset: Offset(0, dy),
                                child: Transform.rotate(
                                  angle: rot,
                                  child: Transform.scale(
                                    scaleX: scaleX * _facing,
                                    scaleY: scaleY,
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                PetSpriteImage(
                                  pet: pet,
                                  size: spritePx,
                                  blinking: _isBlinking || state.sleeping,
                                  walkFrame: _walkFrame,
                                ),
                                if (state.sleeping)
                                  const Positioned(
                                    right: 0,
                                    top: -8,
                                    child: Text(
                                      'Zzz',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // LEVEL / XP / HAPPINESS CARD
        InkCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          radius: 16,
          shadowOffset: 3,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Lv. ${prog.level}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (prog.xp / prog.xpMax).clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: AppColors.creamDeep,
                        color: AppColors.mint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${prog.xp} / ${prog.xpMax} XP',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '♥ ${prog.happiness}%',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.rose,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // MAKE PET SAY ANYTHING BAR
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _sayCtrl,
                onSubmitted: (_) => _handleSay(),
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'Make ${pet.name} say anything...',
                  hintStyle: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: AppColors.ink, width: 2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: AppColors.coral, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CoralButton(
              label: 'Say',
              fullWidth: false,
              background: AppColors.ink,
              onPressed: _handleSay,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 4 QUICK ACTION BUTTONS
        Row(
          children: [
            Expanded(
              child: _actionChip('${pet.snackIcon} Feed', onTap: _handleFeed),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _actionChip('✨ Play', onTap: _handleTapPet),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _actionChip(
                state.roamEnabled ? '🚶 Roam' : '📌 Stay',
                active: state.roamEnabled,
                onTap: () => state.toggleRoam(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _actionChip(
                state.sleeping ? '☀️ Wake' : '💤 Nap',
                active: state.sleeping,
                onTap: () => state.toggleSleep(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // THROW BALL BUTTON
        CoralButton(
          label: _ballActive
              ? '🎾 Throw Another Ball'
              : '🎾 Throw Bouncy Ball (+15 XP)',
          background: AppColors.coral,
          onPressed: _handleThrowBall,
        ),
        const SizedBox(height: 12),

        // STUDY BUDDY FOCUS TIMER + SIZE ROW
        InkCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          radius: 15,
          shadowOffset: 2,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (state.focusRemainingSec > 0) ...[
                    Text(
                      '⏱ ${state.focusLabel}  ${(state.focusRemainingSec ~/ 60).toString().padLeft(2, '0')}:${(state.focusRemainingSec % 60).toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                        color: AppColors.coral,
                      ),
                    ),
                    TextButton(
                      onPressed: () => state.stopFocusTimer(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.rose,
                        backgroundColor: AppColors.roseSoft,
                      ),
                      child: const Text('Stop', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ] else ...[
                    const Text(
                      '⏱ Study Buddy',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    Row(
                      children: [
                        _smallPill('25m Focus', onTap: () {
                          state.startFocusTimer(25, 'Focus');
                          _showBubble('⏱ 25m Focus started! You got this!', durationMs: 3000);
                        }),
                        const SizedBox(width: 6),
                        _smallPill('5m Break', onTap: () {
                          state.startFocusTimer(5, 'Break');
                          _showBubble('☕ 5m Break timer set! Relax!', durationMs: 3000);
                        }),
                      ],
                    ),
                  ],
                ],
              ),
              const Divider(color: AppColors.border, height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pet Size',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  Row(
                    children: [
                      for (final sz in ['small', 'medium', 'large'])
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: GestureDetector(
                            onTap: () => state.setPetSize(sz),
                            child: Container(
                              width: 34,
                              height: 28,
                              decoration: BoxDecoration(
                                color: state.petSize == sz
                                    ? AppColors.ink
                                    : AppColors.surfaceTint,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.ink, width: 1.5),
                              ),
                              child: Center(
                                child: Text(
                                  sz[0].toUpperCase(),
                                  style: TextStyle(
                                    color: state.petSize == sz ? Colors.white : AppColors.ink,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildParticle(_Particle p, double w, double h) {
    final elapsed = DateTime.now().difference(p.createdAt).inMilliseconds / 850.0;
    final t = elapsed.clamp(0.0, 1.0);
    return Positioned(
      left: p.startX * w + p.dx * t - 10,
      top: p.startY * h + p.dy * t - 10,
      child: Opacity(
        opacity: (1 - t).clamp(0.0, 1.0),
        child: Text(
          p.symbol,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget _roundIconBtn({
    required String icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: active ? AppColors.butter : AppColors.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.ink, width: 2),
          boxShadow: const [BoxShadow(color: AppColors.ink, offset: Offset(2, 2))],
        ),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 18))),
      ),
    );
  }

  Widget _actionChip(String label, {bool active = false, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: active ? AppColors.butter : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.ink, width: 1.8),
          boxShadow: const [BoxShadow(color: AppColors.ink, offset: Offset(0, 2))],
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }

  Widget _smallPill(String label, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.butter,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.ink, width: 1.5),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}
