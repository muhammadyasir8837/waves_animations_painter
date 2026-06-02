import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Particle Explosion Demo',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark, // Dark mode makes particle glows pop!
        ),
      ),
      home: const MyHomePage(),
    );
  }
}

/// Simple model holding state data for a single roaming circle shard.
class Shard {
  Offset position;
  Offset velocity;
  double radius;
  Color color;

  Shard({
    required this.position,
    required this.velocity,
    required this.radius,
    required this.color,
  });

  /// Updates position based on speed vector, handling border collision bounces.
  void update(Size bounds) {
    position += velocity;

    // Left/Right wall bounce boundary check
    if (position.dx - radius <= 0 || position.dx + radius >= bounds.width) {
      velocity = Offset(-velocity.dx, velocity.dy);
    }
    // Top/Bottom wall bounce boundary check
    if (position.dy - radius <= 0 || position.dy + radius >= bounds.height) {
      velocity = Offset(velocity.dx, -velocity.dy);
    }
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        title: const Text(
          "Yasir Khan",
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        centerTitle: true,
      ),
      // Using a Stack allows background particles to float seamlessly under your list items
      body: Stack(children: [const AnimationWidget(), _buildListView()]),
    );
  }

  Widget _buildListView() {
    final List<String> entries = <String>['A', 'B', 'C', 'D', 'E', 'F'];

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        // Semi-transparent cards let the roaming shards glow through the list layout
        return Card(
          elevation: 4,
          color: Theme.of(context).colorScheme.surface.withOpacity(0.75),
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Entry ${entries[index]}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),
        );
      },
      separatorBuilder: (context, index) => const SizedBox(height: 12),
    );
  }
}

class AnimationWidget extends StatefulWidget {
  const AnimationWidget({super.key});

  @override
  _AnimationWidgetState createState() => _AnimationWidgetState();
}

class _AnimationWidgetState extends State<AnimationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Shard> _shards = [];
  final int _totalShardsCount = 45;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();

    // Setting a 1-second duration loop acting as our physics system "tick" clock pulse
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  /// Populates the initial explosion shards from a singular central focal ring arrangement
  void _initializeShards(Size size) {
    final math.Random random = math.Random();
    final Offset center = Offset(size.width / 2, size.height / 2);

    for (int i = 0; i < _totalShardsCount; i++) {
      // Angular breakdown maths to simulate splitting a whole circle outward
      double angle = (i / _totalShardsCount) * 2 * math.pi;
      double speed = 1.5 + random.nextDouble() * 2.5;

      _shards.add(
        Shard(
          position: Offset(
            center.dx + math.cos(angle) * 30,
            center.dy + math.sin(angle) * 30,
          ),
          velocity: Offset(math.cos(angle) * speed, math.sin(angle) * speed),
          radius: 4.0 + random.nextDouble() * 12.0,
          color: Colors.primaries[random.nextInt(Colors.primaries.length)]
              .withOpacity(0.4),
        ),
      );
    }
    _isInitialized = true;
  }

  @override
  Widget build(BuildContext context) {
    // LayoutBuilder intercepts parent window constraints to safely capture system heights/widths
    return LayoutBuilder(
      builder: (context, constraints) {
        final Size totalCanvasSize = Size(
          constraints.maxWidth,
          constraints.maxHeight,
        );

        if (!_isInitialized) {
          _initializeShards(totalCanvasSize);
        }

        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            // Step-Forward update cycle on data values prior to canvas paint execution
            for (var shard in _shards) {
              shard.update(totalCanvasSize);
            }

            return CustomPaint(
              painter: FragmentedPainter(shardsList: _shards),
              size: Size.infinite,
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class FragmentedPainter extends CustomPainter {
  final List<Shard> shardsList;
  FragmentedPainter({required this.shardsList});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint drawingTool = Paint()..style = PaintingStyle.fill;

    for (var shard in shardsList) {
      drawingTool.color = shard.color;

      // Optional: Add a subtle blur masking effect onto shards for visual depth
      drawingTool.maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

      canvas.drawCircle(shard.position, shard.radius, drawingTool);
    }
  }

  @override
  bool shouldRepaint(covariant FragmentedPainter oldDelegate) {
    // Always returns true to keep continuous execution matching our physics recalculations
    return true;
  }
}
