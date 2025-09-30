import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  static const _method = MethodChannel('sleep_api/methods');
  static const _events = EventChannel('sleep_api/events');

  StreamSubscription? _sub;
  String _status = 'Initializing...';
  final List<String> _logs = <String>[];
  int? _currentConfidence;
  int? _currentMotion;
  int? _currentLight;
  DateTime? _lastUpdate;
  final List<Map<String, dynamic>> _segments = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> _classifyHistory = <Map<String, dynamic>>[];

  Future<void> _ensurePermission() async {
    final has = await _method.invokeMethod<bool>('checkPermission');
    if (has != true) {
      await _method.invokeMethod('requestPermission');
    }
  }

  void _start() async {
    setState(() => _status = 'Requesting permission...');
    await _ensurePermission();
    setState(() => _status = 'Starting...');
    await _method.invokeMethod('startSleepTracking');
    _sub ??= _events.receiveBroadcastStream().listen((event) {
      setState(() {
        _logs.insert(0, event.toString());
        if (_logs.length > 100) _logs.removeLast();
        _status = 'รับข้อมูลแบบเรียลไทม์';
        if (event is Map) {
          final map = Map<String, dynamic>.from(event);
          final type = map['type'] as String?;
          if (type == 'classify') {
            _currentConfidence = map['confidence'] as int?;
            _currentMotion = map['motion'] as int?;
            _currentLight = map['light'] as int?;
            final ts = map['timestampMillis'] as int?;
            if (ts != null) {
              _lastUpdate = DateTime.fromMillisecondsSinceEpoch(ts);
              _classifyHistory.insert(0, { 't': ts, 'c': _currentConfidence ?? 0 });
              // keep only last 6 hours of points and cap the list
              final cutoff = DateTime.now().millisecondsSinceEpoch - const Duration(hours: 6).inMilliseconds;
              _classifyHistory.removeWhere((e) => (e['t'] as int) < cutoff);
              if (_classifyHistory.length > 1000) {
                _classifyHistory.removeRange(1000, _classifyHistory.length);
              }
            }
          } else if (type == 'segment') {
            _segments.insert(0, map);
            if (_segments.length > 20) _segments.removeLast();
          }
        }
      });
    }, onError: (e) {
      setState(() => _status = 'Error: $e');
    });
  }

  void _stop() async {
    await _method.invokeMethod('stopSleepTracking');
    await _sub?.cancel();
    _sub = null;
    setState(() => _status = 'Stopped');
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_start);
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
      appBar: AppBar(
        // TRY THIS: Try changing the color here to a specific color (to
        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
        // change color while the other colors stay the same.
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
        title: Text(widget.title),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('สถานะ: ' + _status, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('กราฟการนอนแบบเรียลไทม์', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 220,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: SleepChartPainter(
                          history: _classifyHistory,
                          segments: _segments,
                          nowMillis: DateTime.now().millisecondsSinceEpoch,
                          windowMillis: const Duration(hours: 6).inMilliseconds,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('ความมั่นใจ: ' + (_currentConfidence?.toString() ?? '-')),
                        const SizedBox(width: 16),
                        Text('การเคลื่อนไหว: ' + (_currentMotion?.toString() ?? '-')),
                        const SizedBox(width: 16),
                        Text('แสง: ' + (_currentLight?.toString() ?? '-')),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(_lastUpdate == null ? '' : 'อัปเดต: ' + _lastUpdate!.toLocal().toString(), overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('ช่วงการนอนล่าสุด (Segments)'),
            const SizedBox(height: 8),
            SizedBox(
              height: 140,
              child: _segments.isEmpty
                  ? const Center(child: Text('ยังไม่มีข้อมูลช่วงการนอน'))
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _segments.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (ctx, i) {
                        final seg = _segments[i];
                        final start = DateTime.fromMillisecondsSinceEpoch((seg['startMillis'] as int?) ?? 0).toLocal();
                        final end = DateTime.fromMillisecondsSinceEpoch((seg['endMillis'] as int?) ?? 0).toLocal();
                        final status = seg['status']?.toString() ?? '-';
                        return Container(
                          width: 220,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('ช่วงการนอน', style: TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 8),
                              Text('เริ่ม: ' + start.toString()),
                              Text('สิ้นสุด: ' + end.toString()),
                              Text('สถานะ: ' + status),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 16),
            const Text('เหตุการณ์ล่าสุด (ดีบัก)'),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  itemCount: _logs.length,
                  itemBuilder: (ctx, i) => Text(_logs[i]),
                ),
              ),
            ),
          ],
        ),
      ),
      // no FAB
    );
  }
}

class SleepChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> history; // [{'t': millis, 'c': 0-100}]
  final List<Map<String, dynamic>> segments; // segment maps with startMillis/endMillis
  final int nowMillis;
  final int windowMillis;

  SleepChartPainter({
    required this.history,
    required this.segments,
    required this.nowMillis,
    required this.windowMillis,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFF7F7F7);
    canvas.drawRect(Offset.zero & size, bg);

    final axisPaint = Paint()
      ..color = const Color(0xFFD0D0D0)
      ..strokeWidth = 1;

    // Axes
    canvas.drawLine(Offset(0, size.height - 20), Offset(size.width, size.height - 20), axisPaint);
    canvas.drawLine(Offset(40, 0), Offset(40, size.height), axisPaint);

    // Y labels (0, 50, 100)
    final textPainter = (String s) {
      final tp = TextPainter(
        text: TextSpan(text: s, style: const TextStyle(color: Colors.black54, fontSize: 10)),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      return tp;
    };
    void drawYLabel(double value) {
      final y = _mapY(value, size.height);
      final tp = textPainter(value.toInt().toString());
      tp.paint(canvas, Offset(4, y - tp.height / 2));
      canvas.drawLine(Offset(40, y), Offset(size.width, y), axisPaint..color = const Color(0xFFE9E9E9));
    }
    drawYLabel(100);
    drawYLabel(50);
    drawYLabel(0);

    // Shade sleep segments
    final shade = Paint()..color = const Color(0x332196F3);
    for (final seg in segments) {
      final start = (seg['startMillis'] as int?) ?? 0;
      final end = (seg['endMillis'] as int?) ?? 0;
      if (end == 0) continue;
      final x1 = _mapX(start, nowMillis, windowMillis, size.width);
      final x2 = _mapX(end, nowMillis, windowMillis, size.width);
      if (x2 < 40 || x1 > size.width) continue;
      final clamped1 = x1.clamp(40.0, size.width);
      final clamped2 = x2.clamp(40.0, size.width);
      canvas.drawRect(Rect.fromLTWH(clamped1, 0, (clamped2 - clamped1).abs(), size.height - 20), shade);
    }

    // Draw line for confidence
    final line = Paint()
      ..color = const Color(0xFF1976D2)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path();
    bool first = true;
    // iterate history in reverse chronological order already; draw from left to right by time window
    final minT = nowMillis - windowMillis;
    final points = history.where((e) => (e['t'] as int) >= minT).toList();
    points.sort((a, b) => (a['t'] as int).compareTo(b['t'] as int));
    for (final p in points) {
      final t = p['t'] as int;
      final c = (p['c'] as int).clamp(0, 100);
      final x = _mapX(t, nowMillis, windowMillis, size.width);
      final y = _mapY(c.toDouble(), size.height);
      if (x < 40) continue;
      if (first) {
        path.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
      }
    }
    if (!first) canvas.drawPath(path, line);

    // current time marker
    final marker = Paint()
      ..color = const Color(0xFFEF5350)
      ..strokeWidth = 1.5;
    final xNow = _mapX(nowMillis, nowMillis, windowMillis, size.width);
    canvas.drawLine(Offset(xNow, 0), Offset(xNow, size.height - 20), marker);
  }

  double _mapX(int t, int now, int window, double width) {
    final minT = now - window;
    final ratio = (t - minT) / window;
    return 40 + ratio * (width - 40);
  }

  double _mapY(double confidence, double height) {
    final chartHeight = height - 20; // bottom padding for x-axis
    final ratio = 1.0 - (confidence / 100.0);
    return ratio * chartHeight;
  }

  @override
  bool shouldRepaint(covariant SleepChartPainter oldDelegate) {
    return oldDelegate.history != history ||
        oldDelegate.segments != segments ||
        oldDelegate.nowMillis != nowMillis;
  }
}
