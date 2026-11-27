
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const NumberGuessingGame());
}

class GameData {
  static List<Map<String, dynamic>> history = [];
}

class NumberGuessingGame extends StatelessWidget {
  const NumberGuessingGame({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Number Guessing Game',
      theme: ThemeData.dark(),
      home: const MainScreen(),
    );
  }
}

// MAIN SCREEN

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101828),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.games, size: 90, color: Colors.cyan),
            const SizedBox(height: 20),
            const Text(
              'Number Guessing Game',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            const Text('Guess a number between 1 and 10'),
            const SizedBox(height: 40),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const GameScreen(),
                  ),
                );
              },
              child: const Text('Start Game'),
            ),

            const SizedBox(height: 15),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const HistoryScreen(),
                  ),
                );
              },
              child: const Text('Game History'),
            ),
          ],
        ),
      ),
    );
  }
}

// GAME SCREEN

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final Random random = Random();
  final TextEditingController controller = TextEditingController();

  int secretNumber = 0;
  int score = 0;
  int attempts = 0;

  String message = 'Enter a number from 1 to 10';
  bool gameFinished = false;

  @override
  void initState() {
    super.initState();
    newGame();
  }

  void newGame() {
    secretNumber = random.nextInt(10) + 1;
    score = 0;
    attempts = 0;
    message = 'Guess the secret number!';
    gameFinished = false;
    controller.clear();
    setState(() {});
  }

  void checkNumber() {
    if (gameFinished) return;

    int? guess = int.tryParse(controller.text);

    if (guess == null || guess < 1 || guess > 10) {
      setState(() {
        message = 'Please enter a number from 1 to 10';
      });
      return;
    }

    attempts++;

    setState(() {
      if (guess == secretNumber) {
        score = 10;
        gameFinished = true;
        message = 'Congratulations! You Won! 🎉';

        GameData.history.insert(0, {
          'result': 'Won',
          'score': score,
          'attempts': attempts,
          'date': DateTime.now().toString().substring(0, 16),
        });
      } else if (guess < secretNumber) {
        message = 'Too Low! Try a higher number.';
      } else {
        message = 'Too High! Try a lower number.';
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101828),
      appBar: AppBar(
        title: const Text('Game Screen'),
        backgroundColor: const Color(0xFF1D2939),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.lightbulb, size: 70, color: Colors.amber),
                const SizedBox(height: 20),

                const Text(
                  'Guess the Number',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 25),

                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    hintText: 'Enter number (1-10)',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: checkNumber,
                  child: const Text('Check Number'),
                ),

                const SizedBox(height: 20),

                Text(
                  'Score: $score',
                  style: const TextStyle(fontSize: 20),
                ),

                const SizedBox(height: 10),

                Text(
                  'Attempts: $attempts',
                  style: const TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 25),

                ElevatedButton(
                  onPressed: newGame,
                  child: const Text('New Game'),
                ),

                const SizedBox(height: 10),

                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const HistoryScreen(),
                      ),
                    );
                  },
                  child: const Text('View History'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// HISTORY SCREEN

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101828),
      appBar: AppBar(
        title: const Text('Game History'),
        backgroundColor: const Color(0xFF1D2939),
      ),
      body: GameData.history.isEmpty
          ? const Center(
              child: Text(
                'No game records yet!\nPlay a game first.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: GameData.history.length,
              itemBuilder: (context, index) {
                final game = GameData.history[index];

                return Card(
                  color: const Color(0xFF1D2939),
                  margin: const EdgeInsets.only(bottom: 15),
                  child: ListTile(
                    leading: const Icon(
                      Icons.emoji_events,
                      color: Colors.amber,
                      size: 35,
                    ),
                    title: Text('Result: ${game['result']}'),
                    subtitle: Text(
                      'Score: ${game['score']}\n'
                      'Attempts: ${game['attempts']}\n'
                      'Date: ${game['date']}',
                    ),
                  ),
                );
              },
            ),
    );
  }
}
