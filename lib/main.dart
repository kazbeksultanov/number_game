import 'package:flutter/material.dart';
import 'dart:math';
import 'package:confetti/confetti.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Санды табу ойыны',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const NumberGamePage(),
    );
  }
}

class NumberGamePage extends StatefulWidget {
  const NumberGamePage({super.key});

  @override
  State<NumberGamePage> createState() => _NumberGamePageState();
}

class LevelResult {
  final int level;
  final int seconds;

  LevelResult(this.level, this.seconds);
}

class _NumberGamePageState extends State<NumberGamePage> {
  int level = 1;
  int targetNumber = 1;
  List<List<int>> grid = [];
  bool gameStarted = false;
  bool gameWon = false;
  int? selectedRow;
  int? selectedCol;

  DateTime? levelStartTime;
  int currentSeconds = 0;
  List<LevelResult> levelHistory = [];

  final TextEditingController targetController = TextEditingController(text: '1');
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 5));

    // Update timer every second
    Stream.periodic(const Duration(seconds: 1)).listen((_) {
      if (levelStartTime != null && !gameWon && mounted) {
        setState(() {
          currentSeconds = DateTime.now().difference(levelStartTime!).inSeconds;
        });
      }
    });
  }

  @override
  void dispose() {
    targetController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  int get dimension => level + 2; // Level 1 = 3x3, Level 2 = 4x4, etc.

  void generateGrid() {
    final random = Random();
    grid = List.generate(dimension, (_) => List.filled(dimension, 0));

    // Place target number at random position
    int targetRow = random.nextInt(dimension);
    int targetCol = random.nextInt(dimension);
    grid[targetRow][targetCol] = targetNumber;

    // Fill rest with random numbers (avoiding target number)
    for (int i = 0; i < dimension; i++) {
      for (int j = 0; j < dimension; j++) {
        if (i != targetRow || j != targetCol) {
          int randomNum;
          do {
            randomNum = random.nextInt(9) + 1;
          } while (randomNum == targetNumber);
          grid[i][j] = randomNum;
        }
      }
    }

    setState(() {
      gameStarted = true;
      gameWon = false;
      selectedRow = null;
      selectedCol = null;
      _confettiController.stop();
      levelStartTime = DateTime.now();
      currentSeconds = 0;
    });
  }

  void onTileTap(int row, int col) {
    if (gameWon) return;

    setState(() {
      selectedRow = row;
      selectedCol = col;
      if (grid[row][col] == targetNumber) {
        gameWon = true;
        _confettiController.play();

        // Record the time for this level
        int timeTaken = DateTime.now().difference(levelStartTime!).inSeconds;
        levelHistory.add(LevelResult(level, timeTaken));

        // Automatically go to next level after 5 seconds
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted) {
            setState(() {
              level++;
            });
            generateGrid();
          }
        });
      }
    });
  }

  void startNewGame() {
    int? target = int.tryParse(targetController.text);

    if (target != null && target > 0 && target <= 9) {
      setState(() {
        targetNumber = target;
        level = 1;
        levelHistory.clear();
      });
      generateGrid();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Санды тап!'),
      ),
      body: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
              if (!gameStarted) ...[
                const Text(
                  'Санды табу ойыны',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: targetController,
                    decoration: const InputDecoration(
                      labelText: 'Ізделетін сан (1-9)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: startNewGame,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Ойынды бастау', style: TextStyle(fontSize: 20)),
                ),
              ] else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Деңгей: $level',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.purple),
                    ),
                    const SizedBox(width: 30),
                    Text(
                      'Санды тап: $targetNumber',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                    const SizedBox(width: 30),
                    Text(
                      'Уақыт: ${currentSeconds}с',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.orange),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Game Grid
                      Expanded(
                        flex: 2,
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final gridSize = constraints.maxWidth;
                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: dimension,
                                    crossAxisSpacing: 8,
                                    mainAxisSpacing: 8,
                                  ),
                                  itemCount: dimension * dimension,
                                  itemBuilder: (context, index) {
                                    int row = index ~/ dimension;
                                    int col = index % dimension;
                                    int number = grid[row][col];
                                    bool isSelected = selectedRow == row && selectedCol == col;
                                    bool isTarget = number == targetNumber;

                                    Color tileColor;
                                    if (isSelected && isTarget) {
                                      tileColor = Colors.green;
                                    } else if (isSelected && !isTarget) {
                                      tileColor = Colors.red;
                                    } else {
                                      tileColor = Colors.blue[300]!;
                                    }

                                    return GestureDetector(
                                      onTap: () => onTileTap(row, col),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: tileColor,
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.2),
                                              blurRadius: 4,
                                              offset: const Offset(2, 2),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: Text(
                                            number.toString(),
                                            style: TextStyle(
                                              fontSize: (gridSize / dimension) * 0.5,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      // History Table
                      Expanded(
                        flex: 1,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Нәтижелер',
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 10),
                              if (gameWon) ...[
                                const Center(
                                  child: Text(
                                    '🎉 Таптың! 🎉',
                                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              const Divider(),
                              Expanded(
                                child: levelHistory.isEmpty
                                    ? const Center(
                                        child: Text(
                                          'Әлі нәтиже жоқ',
                                          style: TextStyle(fontSize: 16, color: Colors.grey),
                                        ),
                                      )
                                    : ListView.builder(
                                        itemCount: levelHistory.length,
                                        itemBuilder: (context, index) {
                                          final result = levelHistory[index];
                                          return Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 4),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  'Деңгей ${result.level}',
                                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                                                ),
                                                Text(
                                                  '${result.seconds}с',
                                                  style: const TextStyle(fontSize: 16, color: Colors.orange, fontWeight: FontWeight.bold),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => setState(() {
                    gameStarted = false;
                    level = 1;
                  }),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Қайта бастау', style: TextStyle(fontSize: 20)),
                ),
              ],
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                Colors.red,
                Colors.blue,
                Colors.green,
                Colors.yellow,
                Colors.orange,
                Colors.purple,
                Colors.pink,
              ],
              numberOfParticles: 30,
              gravity: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
