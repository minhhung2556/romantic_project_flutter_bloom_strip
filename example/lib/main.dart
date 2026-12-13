import 'package:flutter_bloom_strip/flutter_bloom_strip.dart';
import 'package:material_ui/material_ui.dart';

const _photos = <String>[
  'photo-1441974231531-c6227db76b6e',
  'photo-1469474968028-56623f02e42e',
  'photo-1470071459604-3b5ec3a7fe05',
  'photo-1500530855697-b586d89ba3ee',
  'photo-1501785888041-af3ef285b470',
  'photo-1506744038136-46273834b3fb',
  'photo-1576086213369-97a306d36557',
  'photo-1578496479939-722d9dd1cc5b',
  'photo-1578496480157-697fc14d2e55',
  'photo-1578496781329-41da6c97ffc4',
  'photo-1579684256060-d5a308109e21',
  'photo-1582719201952-ea63ac1671dc',
  'photo-1583911860205-72f8ac8ddcbe',
  'photo-1583912086296-be5b665036d3',
  'photo-1583912267550-d974311a9a6e',
  'photo-1601961545517-59307b1fbac3',
];

// The 16 photos repeat three times to make a longer strip.
String _url(int index) =>
    'https://images.unsplash.com/${_photos[index % _photos.length]}?w=240&q=70';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bloom strip',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.pinkAccent,
        useMaterial3: true,
      ),
      home: const ExamplePage(),
    );
  }
}

class ExamplePage extends StatefulWidget {
  const ExamplePage({super.key});

  @override
  State<ExamplePage> createState() => _ExamplePageState();
}

class _ExamplePageState extends State<ExamplePage> {
  static const _count = 48;
  final _controller = BloomStripController();
  bool _paused = false;
  int _focused = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(
      () => setState(() => _focused = _controller.focusedIndex),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(int index) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Opened photo ${index + 1}'),
          duration: const Duration(seconds: 1),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bloom strip')),
      body: Column(
        children: [
          const SizedBox(height: 24),
          Text(
            'Photo ${_focused + 1} of $_count',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: BloomStrip(
              itemCount: _count,
              controller: _controller,
              paused: _paused,
              onOpen: _open,
              semanticLabel: 'Photo strip. Arrow keys browse, Enter opens.',
              cursor: const CircleAvatar(
                radius: 26,
                backgroundColor: Colors.white,
                child: Text(
                  'Open',
                  style: TextStyle(color: Colors.black, fontSize: 12),
                ),
              ),
              itemBuilder: (context, index) => Image.network(
                _url(index),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Colors.blueGrey),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 12,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Previous photo',
                  onPressed: () => _controller.step(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                FilledButton(
                  onPressed: () => setState(() => _paused = !_paused),
                  child: Text(_paused ? 'Resume' : 'Pause'),
                ),
                IconButton.filledTonal(
                  tooltip: 'Next photo',
                  onPressed: () => _controller.step(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
