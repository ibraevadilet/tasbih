import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const int kGoal = 100;
const Color kLcdGreen = Color(0xFF2E9B33);
const Color kLcdOff = Color(0x2E000000);
const Color kBody = Color(0xFF1A1A1A);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const TasbihApp());
}

class TasbihApp extends StatelessWidget {
  const TasbihApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Тасбих Lite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: Colors.black),
      home: const CounterPage(),
    );
  }
}

class CounterPage extends StatefulWidget {
  const CounterPage({super.key});

  @override
  State<CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<CounterPage> {
  int _count = 0;
  SharedPreferences? _prefs;
  int _buzzToken = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      _prefs = p;
      if (mounted) setState(() => _count = p.getInt('count') ?? 0);
    });
  }

  void _save() => _prefs?.setInt('count', _count);

  void _increment() {
    setState(() => _count = (_count + 1) % 1000000);
    _save();
    if (_count % kGoal == 0) {
      _longBuzz();
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  void _decrement() {
    if (_count == 0) return;
    setState(() => _count--);
    _save();
    HapticFeedback.selectionClick();
  }

  void _reset() {
    setState(() => _count = 0);
    _save();
    HapticFeedback.lightImpact();
  }

  /// Long and strong vibration: a series of heavy impacts (~1.5 s).
  Future<void> _longBuzz() async {
    final token = ++_buzzToken;
    for (var i = 0; i < 12; i++) {
      if (token != _buzzToken) return;
      HapticFeedback.vibrate();
      HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _increment,
        child: SafeArea(
          child: SizedBox.expand(
            child: Column(
              children: [
                const SizedBox(height: 32),
                const Text(
                  'Тасбих',
                  style: TextStyle(color: Color(0xFF5A5A5A), fontSize: 24, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text('Напоминание: $kGoal', style: const TextStyle(color: Color(0xFF4A4A4A), fontSize: 16)),
                const Spacer(),
                _device(),
                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _device() {
    return SizedBox(
      width: 300,
      height: 400,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _BodyPainter())),
          Positioned(
            top: 71,
            left: 63,
            child: Container(
              width: 174,
              height: 70,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(color: kLcdGreen, borderRadius: BorderRadius.circular(6)),
              child: CustomPaint(painter: _LcdPainter(_count)),
            ),
          ),
          Positioned(top: 173, left: 49, child: _roundBtn(Icons.undo_rounded, _decrement)),
          Positioned(top: 173, left: 203, child: _roundBtn(Icons.refresh_rounded, _reset)),
          Positioned(
            top: 220,
            left: 90,
            child: Container(
              width: 121,
              height: 121,
              decoration: const BoxDecoration(color: Color(0xFF2B2B2B), shape: BoxShape.circle),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(color: Color(0xFF2B2B2B), shape: BoxShape.circle),
        child: Icon(icon, size: 26, color: const Color(0xFF666666)),
      ),
    );
  }
}

class _BodyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    Offset o(double x, double y) => Offset(x * w, y * h);
    final p = Path()..moveTo(o(.5, 0).dx, 0);
    void c(double a, double b, double c1, double d, double e, double f) =>
        p.cubicTo(a * w, b * h, c1 * w, d * h, e * w, f * h);
    c(.82, 0, 1.0, .11, 1.0, .303);
    c(1.0, .459, .93, .551, .905, .643);
    c(.90, .714, .93, .762, .92, .833);
    c(.90, .93, .75, 1.0, .5, 1.0);
    c(.25, 1.0, .10, .93, .08, .833);
    c(.07, .762, .10, .714, .095, .643);
    c(.07, .551, 0, .459, 0, .303);
    c(0, .11, .18, 0, .5, 0);
    p.close();
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeJoin = StrokeJoin.round
        ..color = kBody,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// 6-digit seven-segment display with ghost (unlit) segments.
class _LcdPainter extends CustomPainter {
  _LcdPainter(this.value);
  final int value;

  // segments: a b c d e f g
  static const _digits = <List<bool>>[
    [true, true, true, true, true, true, false],
    [false, true, true, false, false, false, false],
    [true, true, false, true, true, false, true],
    [true, true, true, true, false, false, true],
    [false, true, true, false, false, true, true],
    [true, false, true, true, false, true, true],
    [true, false, true, true, true, true, true],
    [true, true, true, false, false, false, false],
    [true, true, true, true, true, true, true],
    [true, true, true, true, false, true, true],
  ];

  @override
  void paint(Canvas canvas, Size s) {
    const n = 6;
    final dw = s.width / n;
    final text = value.toString().padLeft(n, '0');
    final significant = value.toString().length;
    for (var i = 0; i < n; i++) {
      final d = int.parse(text[i]);
      final lit = i >= n - significant;
      _digit(canvas, Rect.fromLTWH(i * dw + 4, 0, dw - 8, s.height), d, lit);
    }
  }

  void _digit(Canvas c, Rect r, int d, bool lit) {
    final tb = r.width * 0.19; // base (ghost) thickness
    final on = Paint()..color = const Color(0xFF0A1A0A);
    final x0 = r.left, x1 = r.right, y0 = r.top, y1 = r.bottom;
    final ym = (y0 + y1) / 2;
    final g = tb * 0.12;

    Path h(double y, double t) => Path()
      ..moveTo(x0 + t * 0.5 + g, y)
      ..lineTo(x0 + t + g, y - t / 2)
      ..lineTo(x1 - t - g, y - t / 2)
      ..lineTo(x1 - t * 0.5 - g, y)
      ..lineTo(x1 - t - g, y + t / 2)
      ..lineTo(x0 + t + g, y + t / 2)
      ..close();
    Path v(double x, double ya, double yb, double t) => Path()
      ..moveTo(x, ya + t * 0.5 + g)
      ..lineTo(x + t / 2, ya + t + g)
      ..lineTo(x + t / 2, yb - t - g)
      ..lineTo(x, yb - t * 0.5 - g)
      ..lineTo(x - t / 2, yb - t - g)
      ..lineTo(x - t / 2, ya + t + g)
      ..close();

    List<Path> build(double t) => [
      h(y0 + tb / 2, t),
      v(x1 - tb / 2, y0, ym, t),
      v(x1 - tb / 2, ym, y1, t),
      h(y1 - tb / 2, t),
      v(x0 + tb / 2, ym, y1, t),
      v(x0 + tb / 2, y0, ym, t),
      h(ym, t),
    ];
    final bold = build(tb * 1.35);
    for (var i = 0; i < 7; i++) {
      if (lit && _digits[d][i]) c.drawPath(bold[i], on);
    }
  }

  @override
  bool shouldRepaint(covariant _LcdPainter old) => old.value != value;
}
