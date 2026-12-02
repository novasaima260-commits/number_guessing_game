import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const NumberGuessApp());
}

class NumberGuessApp extends StatelessWidget {
  const NumberGuessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Guess The Number',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'sans-serif',
      ),
      home: const CartoonGameShell(),
    );
  }
}

enum DifficultyLevel {
  easy('Easy', 50, 8, Color(0xFF4ADE80)),
  normal('Normal', 100, 10, Color(0xFFFBBF24)),
  hard('Hard', 500, 12, Color(0xFFF87171));

  final String label;
  final int maxNumber;
  final int maxTries;
  final Color badgeColor;

  const DifficultyLevel(
    this.label,
    this.maxNumber,
    this.maxTries,
    this.badgeColor,
  );
}

enum MascotMood { neutral, low, high, win, error }

class GameRecord {
  final int secretNumber;
  final int tries;
  final int maxTries;
  final String difficultyLabel;
  final String timeLabel;
  final bool won;

  GameRecord({
    required this.secretNumber,
    required this.tries,
    required this.maxTries,
    required this.difficultyLabel,
    required this.timeLabel,
    required this.won,
  });
}

class CartoonGameShell extends StatefulWidget {
  const CartoonGameShell({super.key});

  @override
  State<CartoonGameShell> createState() => _CartoonGameShellState();
}

class _CartoonGameShellState extends State<CartoonGameShell>
    with SingleTickerProviderStateMixin {
  String currentScreen = 'main'; // 'main', 'game', 'history'
  DifficultyLevel selectedDifficulty = DifficultyLevel.normal;
  bool soundAndHapticsEnabled = true;

  final Random _random = Random();
  final TextEditingController _guessController = TextEditingController();
  late final AnimationController _bounceController;

  int secretNumber = 0;
  int attempts = 0;
  int? lastGuess;
  String hintText = '';
  Color hintBgColor = Colors.white;
  MascotMood mood = MascotMood.neutral;
  String badgeText = '?';
  Color badgeColor = const Color(0xFF06D6A0);
  bool isGameOver = false;
  bool isWon = false;

  final List<GameRecord> history = [];

  static const Color inkDark = Color(0xFF2B2D42);

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _prepareNewGame(navigateToGame: false);
  }

  @override
  void dispose() {
    _guessController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  String _formatCurrentTime() {
    final now = TimeOfDay.now();
    final hour = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  void _playFeedback({bool heavy = false, bool success = false}) {
    if (!soundAndHapticsEnabled) return;
    if (success) {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.heavyImpact();
    } else if (heavy) {
      HapticFeedback.mediumImpact();
    } else {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.lightImpact();
    }
  }

  void _triggerBounce() {
    _bounceController.forward(from: 0);
  }

  void _goToScreen(String screenName) {
    _playFeedback();
    setState(() {
      currentScreen = screenName;
    });
    _triggerBounce();
  }

  void _setDifficulty(DifficultyLevel level) {
    _playFeedback();
    setState(() {
      selectedDifficulty = level;
    });
    _prepareNewGame(navigateToGame: false);
  }

  void _prepareNewGame({required bool navigateToGame}) {
    final maxNum = selectedDifficulty.maxNumber;
    setState(() {
      secretNumber = _random.nextInt(maxNum) + 1;
      attempts = 0;
      lastGuess = null;
      isGameOver = false;
      isWon = false;
      mood = MascotMood.neutral;
      badgeText = '?';
      badgeColor = const Color(0xFF06D6A0);
      hintBgColor = Colors.white;
      hintText = 'Guess a number between 1 and $maxNum!';
      _guessController.clear();
      if (navigateToGame) {
        currentScreen = 'game';
      }
    });
    _triggerBounce();
  }

  void _adjustGuessBy(int delta) {
    if (isGameOver) return;
    _playFeedback();
    final maxNum = selectedDifficulty.maxNumber;
    final current =
        int.tryParse(_guessController.text.trim()) ?? (maxNum ~/ 2);
    final updated = (current + delta).clamp(1, maxNum);
    setState(() {
      _guessController.text = updated.toString();
    });
  }

  void _checkGuess() {
    if (isGameOver) return;

    final maxNum = selectedDifficulty.maxNumber;
    final maxTries = selectedDifficulty.maxTries;
    final parsed = int.tryParse(_guessController.text.trim());

    if (parsed == null || parsed < 1 || parsed > maxNum) {
      _playFeedback(heavy: true);
      setState(() {
        mood = MascotMood.error;
        badgeText = '!';
        badgeColor = const Color(0xFFFF595E);
        hintBgColor = const Color(0xFFFFE5EC);
        hintText = 'Please enter a valid number from 1 to $maxNum!';
      });
      _triggerBounce();
      return;
    }

    setState(() {
      attempts += 1;
      lastGuess = parsed;

      if (parsed == secretNumber) {
        isWon = true;
        isGameOver = true;
        mood = MascotMood.win;
        badgeText = '★';
        badgeColor = const Color(0xFF06D6A0);
        hintBgColor = const Color(0xFFD8F3DC);
        hintText = 'Awesome! You found $secretNumber in $attempts/$maxTries tries!';
        _playFeedback(success: true);

        history.insert(
          0,
          GameRecord(
            secretNumber: secretNumber,
            tries: attempts,
            maxTries: maxTries,
            difficultyLabel: selectedDifficulty.label,
            timeLabel: _formatCurrentTime(),
            won: true,
          ),
        );
      } else if (attempts >= maxTries) {
        isWon = false;
        isGameOver = true;
        mood = MascotMood.error;
        badgeText = 'X';
        badgeColor = const Color(0xFFFF595E);
        hintBgColor = const Color(0xFFFFE5EC);
        hintText = 'Out of tries! The secret number was $secretNumber.';
        _playFeedback(heavy: true);

        history.insert(
          0,
          GameRecord(
            secretNumber: secretNumber,
            tries: attempts,
            maxTries: maxTries,
            difficultyLabel: selectedDifficulty.label,
            timeLabel: _formatCurrentTime(),
            won: false,
          ),
        );
      } else if (parsed < secretNumber) {
        mood = MascotMood.low;
        badgeText = '↑';
        badgeColor = const Color(0xFFFF9F1C);
        hintBgColor = const Color(0xFFFFF3CD);
        hintText = '$parsed is too low! Try a HIGHER number.';
        _playFeedback();
      } else {
        mood = MascotMood.high;
        badgeText = '↓';
        badgeColor = const Color(0xFF3A86FF);
        hintBgColor = const Color(0xFFE0F2FE);
        hintText = '$parsed is too high! Try a LOWER number.';
        _playFeedback();
      }
    });

    _guessController.clear();
    _triggerBounce();
  }

  int get _winsCount => history.where((item) => item.won).length;

  int? get _bestScore {
    final wins = history.where((item) => item.won).toList();
    if (wins.isEmpty) return null;
    return wins.map((e) => e.tries).reduce(min);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF4FACFE),
              Color(0xFF38BDF8),
              Color(0xFFA8EDEA),
            ],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: 64,
              left: 22,
              child: _FloatingNumberSticker(
                label: '7',
                angle: -0.22,
                color: Color(0xFFFFD166),
              ),
            ),
            const Positioned(
              top: 170,
              right: 22,
              child: _FloatingNumberSticker(
                label: '42',
                angle: 0.25,
                color: Color(0xFFFF9F1C),
              ),
            ),
            const Positioned(
              bottom: 165,
              left: 24,
              child: _FloatingNumberSticker(
                label: '?',
                angle: 0.16,
                color: Color(0xFF06D6A0),
              ),
            ),
            const Positioned(
              bottom: 240,
              right: 22,
              child: _FloatingNumberSticker(
                label: '99',
                angle: -0.18,
                color: Color(0xFFFF6B6B),
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.97, end: 1.0).animate(
                        CurvedAnimation(
                          parent: _bounceController,
                          curve: Curves.elasticOut,
                        ),
                      ),
                      child: _buildActiveScreen(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveScreen() {
    switch (currentScreen) {
      case 'game':
        return _buildGameScreen();
      case 'history':
        return _buildHistoryScreen();
      case 'main':
      default:
        return _buildMainScreen();
    }
  }

  // 1. MAIN SCREEN
  Widget _buildMainScreen() {
    return Column(
      key: const ValueKey('main'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _CartoonPill(
              text: _bestScore == null ? 'Best: --' : 'Best: $_bestScore tries',
              icon: Icons.emoji_events_rounded,
              bgColor: const Color(0xFFFFD166),
            ),
            GestureDetector(
              onTap: () {
                setState(() {
                  soundAndHapticsEnabled = !soundAndHapticsEnabled;
                });
                _playFeedback();
              },
              child: _CartoonPill(
                text: soundAndHapticsEnabled ? 'FX On' : 'FX Off',
                icon: soundAndHapticsEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                bgColor: soundAndHapticsEnabled
                    ? Colors.white
                    : const Color(0xFFE2E8F0),
              ),
            ),
          ],
        ),
        Column(
          children: [
            _CartoonOutlinedTitle(
              text: 'GUESS',
              fillColor: const Color(0xFFFFD166),
              fontSize: 46,
            ),
            const SizedBox(height: 2),
            _CartoonOutlinedTitle(
              text: 'THE NUMBER!',
              fillColor: const Color(0xFFFF6B6B),
              fontSize: 38,
            ),
          ],
        ),
        _ExpressiveMascot(
          size: 136,
          mood: MascotMood.neutral,
          badgeText: '?',
          badgeColor: const Color(0xFF06D6A0),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: inkDark, width: 3.5),
            boxShadow: const [
              BoxShadow(color: inkDark, offset: Offset(0, 4), blurRadius: 0),
            ],
          ),
          child: Row(
            children: DifficultyLevel.values.map((level) {
              final isSelected = selectedDifficulty == level;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () => _setDifficulty(level),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? level.badgeColor : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: inkDark, width: 2.5),
                        boxShadow: isSelected
                            ? const [
                                BoxShadow(
                                  color: inkDark,
                                  offset: Offset(0, 2.5),
                                  blurRadius: 0,
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        children: [
                          Text(
                            level.label,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: inkDark,
                            ),
                          ),
                          Text(
                            '1-${level.maxNumber}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Column(
          children: [
            _GlossyCartoonButton(
              label: 'PLAY GAME',
              icon: Icons.play_arrow_rounded,
              topColor: const Color(0xFF4ADE80),
              bottomColor: const Color(0xFF16A34A),
              onTap: () => _prepareNewGame(navigateToGame: true),
            ),
            const SizedBox(height: 12),
            _GlossyCartoonButton(
              label: 'HISTORY (${history.length})',
              icon: Icons.history_rounded,
              topColor: const Color(0xFFFBBF24),
              bottomColor: const Color(0xFFF59E0B),
              onTap: () => _goToScreen('history'),
            ),
          ],
        ),
      ],
    );
  }

  // 2. GAME SCREEN
  Widget _buildGameScreen() {
    final maxNum = selectedDifficulty.maxNumber;
    final maxTries = selectedDifficulty.maxTries;

    return Column(
      key: const ValueKey('game'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _CartoonSmallButton(
              label: 'Home',
              icon: Icons.home_rounded,
              color: const Color(0xFFFFD166),
              onTap: () => _goToScreen('main'),
            ),
            _CartoonPill(
              text: selectedDifficulty.label,
              icon: Icons.speed_rounded,
              bgColor: selectedDifficulty.badgeColor,
            ),
            _CartoonPill(
              text: 'Tries: $attempts/$maxTries',
              icon: Icons.bolt_rounded,
              bgColor: Colors.white,
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ExpressiveMascot(
              size: 112,
              mood: mood,
              badgeText: badgeText,
              badgeColor: badgeColor,
            ),
            if (lastGuess != null) ...[
              const SizedBox(width: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: inkDark, width: 3.5),
                  boxShadow: const [
                    BoxShadow(color: inkDark, offset: Offset(0, 4), blurRadius: 0),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'LAST',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      '$lastGuess',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: inkDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: hintBgColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: inkDark, width: 4),
            boxShadow: const [
              BoxShadow(color: inkDark, offset: Offset(0, 6), blurRadius: 0),
            ],
          ),
          child: Text(
            hintText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: inkDark,
            ),
          ),
        ),
        Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: inkDark, width: 4),
                boxShadow: const [
                  BoxShadow(color: inkDark, offset: Offset(0, 6), blurRadius: 0),
                ],
              ),
              child: TextField(
                controller: _guessController,
                enabled: !isGameOver,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                onSubmitted: (_) => _checkGuess(),
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: inkDark,
                ),
                decoration: InputDecoration(
                  hintText: '1 - $maxNum',
                  hintStyle: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                  ),
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _QuickAdjustChip(label: '-10', onTap: () => _adjustGuessBy(-10)),
                _QuickAdjustChip(label: '-1', onTap: () => _adjustGuessBy(-1)),
                _QuickAdjustChip(label: '+1', onTap: () => _adjustGuessBy(1)),
                _QuickAdjustChip(label: '+10', onTap: () => _adjustGuessBy(10)),
              ],
            ),
          ],
        ),
        isGameOver
            ? _GlossyCartoonButton(
                label: 'PLAY AGAIN',
                icon: Icons.refresh_rounded,
                topColor: const Color(0xFF4ADE80),
                bottomColor: const Color(0xFF16A34A),
                onTap: () => _prepareNewGame(navigateToGame: true),
              )
            : _GlossyCartoonButton(
                label: 'CHECK GUESS',
                icon: Icons.track_changes_rounded,
                topColor: const Color(0xFF60A5FA),
                bottomColor: const Color(0xFF2563EB),
                onTap: _checkGuess,
              ),
      ],
    );
  }

  // 3. HISTORY SCREEN
  Widget _buildHistoryScreen() {
    return Column(
      key: const ValueKey('history'),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _CartoonSmallButton(
              label: 'Back',
              icon: Icons.arrow_back_rounded,
              color: const Color(0xFFFFD166),
              onTap: () => _goToScreen('main'),
            ),
            const Text(
              'Game History',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: inkDark,
              ),
            ),
            _CartoonPill(
              text: '$_winsCount/${history.length} Won',
              icon: Icons.stars_rounded,
              bgColor: const Color(0xFF4ADE80),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (history.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: _CartoonPill(
                  text: _bestScore == null
                      ? 'Best: --'
                      : 'Best: $_bestScore tries',
                  icon: Icons.emoji_events_rounded,
                  bgColor: const Color(0xFFFFD166),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CartoonPill(
                  text: 'Played: ${history.length}',
                  icon: Icons.sports_esports_rounded,
                  bgColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E7),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: inkDark, width: 4),
              boxShadow: const [
                BoxShadow(color: inkDark, offset: Offset(0, 6), blurRadius: 0),
              ],
            ),
            child: history.isEmpty
                ? const Center(
                    child: Text(
                      'No games recorded yet!\nTap PLAY GAME to start your first round.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: history.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = history[index];
                      final statusColor = item.won
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFEF4444);
                      final statusLabel = item.won ? 'WON' : 'LOST';

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: inkDark, width: 3),
                          boxShadow: const [
                            BoxShadow(
                              color: inkDark,
                              offset: Offset(0, 3),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: item.won
                                        ? const Color(0xFFFFD166)
                                        : const Color(0xFFFECACA),
                                    borderRadius: BorderRadius.circular(12),
                                    border:
                                        Border.all(color: inkDark, width: 2.5),
                                  ),
                                  child: Text(
                                    '${item.secretNumber}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: inkDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$statusLabel • ${item.tries}/${item.maxTries} tries',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: inkDark,
                                      ),
                                    ),
                                    Text(
                                      '${item.difficultyLabel} • ${item.timeLabel}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: inkDark, width: 2.5),
                              ),
                              child: Text(
                                statusLabel,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
        const SizedBox(height: 14),
        _GlossyCartoonButton(
          label: 'CLEAR HISTORY',
          icon: Icons.delete_sweep_rounded,
          topColor: const Color(0xFFF87171),
          bottomColor: const Color(0xFFDC2626),
          onTap: () {
            _playFeedback(heavy: true);
            setState(() => history.clear());
            _triggerBounce();
          },
        ),
      ],
    );
  }
}

class _CartoonOutlinedTitle extends StatelessWidget {
  final String text;
  final Color fillColor;
  final double fontSize;

  const _CartoonOutlinedTitle({
    required this.text,
    required this.fillColor,
    required this.fontSize,
  });

  static const Color inkDark = Color(0xFF2B2D42);

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: const Offset(0, 6),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
              color: inkDark,
            ),
          ),
        ),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..strokeJoin = StrokeJoin.round
              ..color = inkDark,
          ),
        ),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            color: fillColor,
          ),
        ),
      ],
    );
  }
}

class _FloatingNumberSticker extends StatelessWidget {
  final String label;
  final double angle;
  final Color color;

  const _FloatingNumberSticker({
    required this.label,
    required this.angle,
    required this.color,
  });

  static const Color inkDark = Color(0xFF2B2D42);

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.45),
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: inkDark.withValues(alpha: 0.25),
          ),
        ),
      ),
    );
  }
}

class _CartoonPill extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color bgColor;

  const _CartoonPill({
    required this.text,
    required this.icon,
    required this.bgColor,
  });

  static const Color inkDark = Color(0xFF2B2D42);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: inkDark, width: 3),
        boxShadow: const [
          BoxShadow(color: inkDark, offset: Offset(0, 3.5), blurRadius: 0),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: inkDark),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: inkDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpressiveMascot extends StatelessWidget {
  final double size;
  final MascotMood mood;
  final String badgeText;
  final Color badgeColor;

  const _ExpressiveMascot({
    required this.size,
    required this.mood,
    required this.badgeText,
    required this.badgeColor,
  });

  static const Color inkDark = Color(0xFF2B2D42);

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: size * 1.25,
          height: size * 1.15,
          child: CustomPaint(
            painter: _MascotPainter(mood: mood),
          ),
        ),
        Positioned(
          top: -4,
          right: 6,
          child: Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor,
              shape: BoxShape.circle,
              border: Border.all(color: inkDark, width: 3.5),
              boxShadow: const [
                BoxShadow(color: inkDark, offset: Offset(0, 3.5), blurRadius: 0),
              ],
            ),
            child: Text(
              badgeText,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MascotPainter extends CustomPainter {
  final MascotMood mood;
  static const Color inkDark = Color(0xFF2B2D42);

  _MascotPainter({required this.mood});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 4;
    final r = size.height * 0.42;

    final outlinePaint = Paint()
      ..color = inkDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final armFill = Paint()..color = const Color(0xFFFFD166);
    final leftArm = Rect.fromCenter(
      center: Offset(cx - r - 8, cy + 6),
      width: 22,
      height: 14,
    );
    final rightArm = Rect.fromCenter(
      center: Offset(cx + r + 8, cy + 6),
      width: 22,
      height: 14,
    );
    canvas.drawOval(leftArm, armFill);
    canvas.drawOval(leftArm, outlinePaint);
    canvas.drawOval(rightArm, armFill);
    canvas.drawOval(rightArm, outlinePaint);

    canvas.drawCircle(Offset(cx, cy + 6), r, Paint()..color = inkDark);
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()..color = const Color(0xFFFFD166),
    );
    canvas.drawCircle(Offset(cx, cy), r, outlinePaint);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.78),
      -2.5,
      1.1,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );

    final cheekPaint =
        Paint()..color = const Color(0xFFFF6B6B).withValues(alpha: 0.55);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - r * 0.52, cy + r * 0.14),
        width: 16,
        height: 10,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + r * 0.52, cy + r * 0.14),
        width: 16,
        height: 10,
      ),
      cheekPaint,
    );

    final eyeY = cy - r * 0.16;
    final eyeOffsetX = r * 0.34;
    for (final side in [-1.0, 1.0]) {
      final ex = cx + side * eyeOffsetX;
      canvas.drawCircle(
        Offset(ex, eyeY),
        r * 0.21,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(Offset(ex, eyeY), r * 0.21, outlinePaint);

      double pupilDy = 0;
      if (mood == MascotMood.low) pupilDy = -2.5;
      if (mood == MascotMood.high) pupilDy = 2.5;

      canvas.drawCircle(
        Offset(ex + side * 1.5, eyeY + pupilDy),
        r * 0.095,
        Paint()..color = inkDark,
      );
    }

    final mouthY = cy + r * 0.34;
    if (mood == MascotMood.error) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, mouthY + 2), width: 18, height: 22),
        Paint()..color = const Color(0xFFFF6B6B),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, mouthY + 2), width: 18, height: 22),
        outlinePaint,
      );
    } else if (mood == MascotMood.win) {
      final path = Path()
        ..moveTo(cx - 18, mouthY - 2)
        ..quadraticBezierTo(cx, mouthY + 22, cx + 18, mouthY - 2)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFFF6B6B));
      canvas.drawPath(path, outlinePaint);
    } else {
      final path = Path()
        ..moveTo(cx - 14, mouthY)
        ..quadraticBezierTo(cx, mouthY + 13, cx + 14, mouthY);
      canvas.drawPath(path, outlinePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) {
    return oldDelegate.mood != mood;
  }
}

class _QuickAdjustChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickAdjustChip({required this.label, required this.onTap});

  static const Color inkDark = Color(0xFF2B2D42);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: inkDark, width: 2.5),
          boxShadow: const [
            BoxShadow(color: inkDark, offset: Offset(0, 3), blurRadius: 0),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            color: inkDark,
          ),
        ),
      ),
    );
  }
}

class _GlossyCartoonButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color topColor;
  final Color bottomColor;
  final VoidCallback onTap;

  const _GlossyCartoonButton({
    required this.label,
    required this.icon,
    required this.topColor,
    required this.bottomColor,
    required this.onTap,
  });

  @override
  State<_GlossyCartoonButton> createState() => _GlossyCartoonButtonState();
}

class _GlossyCartoonButtonState extends State<_GlossyCartoonButton> {
  bool _isPressed = false;
  static const Color inkDark = Color(0xFF2B2D42);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 75),
        transform: Matrix4.translationValues(0, _isPressed ? 4 : 0, 0),
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [widget.topColor, widget.bottomColor],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: inkDark, width: 4),
          boxShadow: [
            BoxShadow(
              color: inkDark,
              offset: Offset(0, _isPressed ? 2 : 6),
              blurRadius: 0,
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 4,
              left: 14,
              right: 14,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.icon, color: Colors.white, size: 26),
                  const SizedBox(width: 10),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      color: Colors.white,
                      shadows: [
                        Shadow(offset: Offset(2, 2), color: inkDark),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartoonSmallButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CartoonSmallButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  static const Color inkDark = Color(0xFF2B2D42);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: inkDark, width: 3),
          boxShadow: const [
            BoxShadow(color: inkDark, offset: Offset(0, 4), blurRadius: 0),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: inkDark, size: 18),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: inkDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
