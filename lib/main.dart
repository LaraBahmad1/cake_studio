// Cake Studio - Design Your Dream Cake
// CSCI410 Flutter project: single screen, StatefulWidget + setState,
// cake preview drawn with CustomPainter (2D drawing), export as PNG.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb, ByteData;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';

void main() => runApp(const CakeStudioApp());

// ---------------------------------------------------------------- palette
const Color kCocoa = Color(0xFF5A3A32);
const Color kBlush = Color(0xFFF7D9DD);
const Color kIvory = Color(0xFFFFF7F0);
const Color kSage = Color(0xFFA9C09A);
const Color kRose = Color(0xFFD98095);

// ------------------------------------------------------------------ model
enum CakeShape { round, heart, square }

enum CakeStyle { vintage, minimalist, cute, luxury }

enum Deco { flowers, pearls, ribbons, cherries, hearts }

class FrostingOption {
  final String name;
  final Color color;
  const FrostingOption(this.name, this.color);
}

const List<FrostingOption> kFrostings = [
  FrostingOption('Pink', Color(0xFFF4B8C4)),
  FrostingOption('White', Color(0xFFFFFAF2)),
  FrostingOption('Beige', Color(0xFFE9D3B2)),
  FrostingOption('Chocolate', Color(0xFF5E3626)),
  FrostingOption('Pistachio', Color(0xFFC3DBAB)),
];

// -------------------------------------------------------------------- app
class CakeStudioApp extends StatelessWidget {
  const CakeStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cake Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: kRose,
        scaffoldBackgroundColor: kIvory,
      ),
      home: const CakeStudioPage(),
    );
  }
}

class CakeStudioPage extends StatefulWidget {
  const CakeStudioPage({super.key});

  @override
  State<CakeStudioPage> createState() => _CakeStudioPageState();
}

class _CakeStudioPageState extends State<CakeStudioPage> {
  final GlobalKey _previewKey = GlobalKey();
  final TextEditingController _messageCtrl = TextEditingController();

  CakeShape _shape = CakeShape.round;
  int _tiers = 1;
  int _frosting = 0;
  CakeStyle _style = CakeStyle.vintage;
  final Set<Deco> _decos = {Deco.flowers};

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _shape = CakeShape.round;
      _tiers = 1;
      _frosting = 0;
      _style = CakeStyle.vintage;
      _decos
        ..clear()
        ..add(Deco.flowers);
      _messageCtrl.clear();
    });
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save() async {
    try {
      final boundary =
          _previewKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 3);
      final ByteData? data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null) throw Exception('Could not encode image');
      final bytes = data.buffer.asUint8List();

      // Chrome / web: download the PNG file through the browser.
      if (kIsWeb) {
        downloadPng(
          bytes,
          'my_cake_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        _toast('Your cake was downloaded 🎂 (check your Downloads folder)');
        return;
      }

      // Android / iOS: save to the photo gallery.
      if (!await Gal.hasPermission()) {
        if (!await Gal.requestPermission()) {
          _toast('Permission to save photos was denied.');
          return;
        }
      }
      await Gal.putImageBytes(bytes, album: 'Cake Studio');
      _toast('Your cake was saved to the gallery 🎂');
    } catch (e) {
      _toast('Could not save the cake: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFBE4E6), kIvory],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                const SizedBox(height: 12),
                _preview(),
                const SizedBox(height: 18),
                _section('1. Choose Cake Shape', _shapePicker()),
                _section('Number of Tiers', _tierPicker()),
                _section('2. Choose Frosting Color', _frostingPicker()),
                _section('3. Choose Style', _stylePicker()),
                _section('4. Add Decorations', _decoPicker()),
                _section('Personal Message', _messageField()),
                const SizedBox(height: 8),
                _actions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------- UI pieces
  Widget _header() {
    return const Center(
      child: Column(
        children: [
          Text(
            'Cake Studio',
            style: TextStyle(
              fontFamily: 'serif',
              fontStyle: FontStyle.italic,
              fontSize: 38,
              color: kCocoa,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            'Design Your Dream Cake',
            style: TextStyle(color: kCocoa, letterSpacing: 1.2, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _preview() {
    return Center(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: kCocoa.withAlpha(40),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: FittedBox(
            child: RepaintBoundary(
              key: _previewKey,
              child: SizedBox(
                width: CakePainter.canvasW,
                height: CakePainter.canvasH,
                child: CustomPaint(
                  painter: CakePainter(
                    shape: _shape,
                    tiers: _tiers,
                    frosting: kFrostings[_frosting].color,
                    style: _style,
                    decos: Set<Deco>.of(_decos),
                    message: _messageCtrl.text.trim(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'serif',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: kCocoa,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _shapePicker() {
    const items = {
      CakeShape.round: ['Round', Icons.circle_outlined],
      CakeShape.heart: ['Heart', Icons.favorite_border],
      CakeShape.square: ['Square', Icons.crop_square],
    };
    return Row(
      children: [
        for (final e in items.entries)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _ChoiceCard(
                selected: _shape == e.key,
                onTap: () => setState(() => _shape = e.key),
                child: Column(
                  children: [
                    Icon(e.value[1] as IconData, color: kCocoa, size: 26),
                    const SizedBox(height: 4),
                    Text(
                      e.value[0] as String,
                      style: const TextStyle(fontSize: 12, color: kCocoa),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tierPicker() {
    return Row(
      children: [
        for (final n in [1, 2])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _ChoiceCard(
              selected: _tiers == n,
              onTap: () => setState(() => _tiers = n),
              width: 120,
              child: Text(
                n == 1 ? 'Single tier' : 'Two tiers',
                style: const TextStyle(color: kCocoa, fontSize: 13),
              ),
            ),
          ),
      ],
    );
  }

  Widget _frostingPicker() {
    return Wrap(
      spacing: 14,
      children: [
        for (int i = 0; i < kFrostings.length; i++)
          GestureDetector(
            onTap: () => setState(() => _frosting = i),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: kFrostings[i].color,
                    border: Border.all(
                      color: _frosting == i ? kCocoa : Colors.white,
                      width: _frosting == i ? 3 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(30),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  kFrostings[i].name,
                  style: const TextStyle(fontSize: 10, color: kCocoa),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _stylePicker() {
    const items = {
      CakeStyle.vintage: ['Vintage', '🎀'],
      CakeStyle.minimalist: ['Minimalist', '🤍'],
      CakeStyle.cute: ['Cute', '🍓'],
      CakeStyle.luxury: ['Luxury', '✨'],
    };
    return Row(
      children: [
        for (final e in items.entries)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _ChoiceCard(
                selected: _style == e.key,
                onTap: () => setState(() => _style = e.key),
                child: Column(
                  children: [
                    Text(e.value[1], style: const TextStyle(fontSize: 22)),
                    const SizedBox(height: 2),
                    Text(
                      e.value[0],
                      style: const TextStyle(fontSize: 11, color: kCocoa),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _decoPicker() {
    const items = {
      Deco.flowers: ['Flowers', '🌸'],
      Deco.pearls: ['Pearls', '⚪'],
      Deco.ribbons: ['Ribbons', '🎀'],
      Deco.cherries: ['Cherries', '🍒'],
      Deco.hearts: ['Hearts', '💗'],
    };
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in items.entries)
          _ChoiceCard(
            selected: _decos.contains(e.key),
            width: 96,
            onTap: () => setState(() {
              if (!_decos.add(e.key)) _decos.remove(e.key);
            }),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(e.value[1], style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 4),
                Text(
                  e.value[0],
                  style: const TextStyle(fontSize: 12, color: kCocoa),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _messageField() {
    return TextField(
      controller: _messageCtrl,
      maxLength: 24,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(color: kCocoa),
      decoration: InputDecoration(
        hintText: 'Your message… (e.g. Happy Birthday)',
        prefixIcon: const Icon(Icons.edit_outlined, color: kCocoa),
        filled: true,
        fillColor: Colors.white.withAlpha(180),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _actions() {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.download_rounded),
            label: const Text('Save My Cake'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF8A5A55),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filledTonal(
          onPressed: _reset,
          tooltip: 'Reset',
          icon: const Icon(Icons.refresh_rounded),
          style: IconButton.styleFrom(
            backgroundColor: kBlush,
            foregroundColor: kCocoa,
            padding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  void downloadPng(Uint8List bytes, String s) {}
}

// Reusable selectable card used by shapes, tiers, styles and decorations.
class _ChoiceCard extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final double? width;

  const _ChoiceCard({
    required this.selected,
    required this.onTap,
    required this.child,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: width,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? kBlush : Colors.white.withAlpha(170),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? kRose : Colors.transparent,
            width: 2,
          ),
        ),
        child: child,
      ),
    );
  }
}

// ---------------------------------------------------------------- painter
Color _shade(Color c, double amount) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
}

class CakePainter extends CustomPainter {
  static const double canvasW = 360;
  static const double canvasH = 430;

  final CakeShape shape;
  final int tiers;
  final Color frosting;
  final CakeStyle style;
  final Set<Deco> decos;
  final String message;

  const CakePainter({
    required this.shape,
    required this.tiers,
    required this.frosting,
    required this.style,
    required this.decos,
    required this.message,
  });

  double get _depthFactor {
    switch (shape) {
      case CakeShape.round:
        return 0.30;
      case CakeShape.square:
        return 0.34;
      case CakeShape.heart:
        return 0.50;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    _background(canvas, size);

    const plateY = 305.0;
    _plate(canvas, cx, plateY);

    // tier definitions, bottom to top: [width, height]
    final specs = tiers == 2
        ? <List<double>>[
            [232, 92],
            [148, 74],
          ]
        : <List<double>>[
            [244, 116],
          ];

    double bottomY = plateY;
    double topW = 0, topY = 0;
    for (int i = 0; i < specs.length; i++) {
      final w = specs[i][0], h = specs[i][1];
      final yTop = bottomY - h;
      _tier(canvas, cx, yTop, w, h);
      bottomY = yTop;
      topW = w;
      topY = yTop;
    }

    _topDecorations(canvas, cx, topY, topW);
    _message(canvas, size, plateY);
  }

  // ---------------------------------------------------------- background
  void _background(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFCE7E9), Color(0xFFF4CFD5)],
        ).createShader(rect),
    );
    final rnd = math.Random(3);
    for (int i = 0; i < 9; i++) {
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * 200),
        10 + rnd.nextDouble() * 26,
        Paint()..color = Colors.white.withAlpha(40),
      );
    }
  }

  // --------------------------------------------------------------- plate
  void _plate(Canvas canvas, double cx, double y) {
    const w = 322.0, d = 104.0, thickness = 14.0;
    final rect = Rect.fromCenter(center: Offset(cx, y), width: w, height: d);

    canvas.drawOval(
      rect.shift(const Offset(0, thickness + 8)),
      Paint()
        ..color = Colors.black.withAlpha(50)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    final side = Paint()..color = const Color(0xFFD7CFCC);
    for (double dy = thickness; dy >= 0; dy -= 1) {
      canvas.drawOval(rect.shift(Offset(0, dy)), side);
    }
    canvas.drawOval(
      rect,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFE7E1DF)],
        ).createShader(rect),
    );
    // marble veins
    final vein = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.grey.withAlpha(70);
    final rnd = math.Random(11);
    for (int i = 0; i < 5; i++) {
      final sx = cx - w * 0.4 + rnd.nextDouble() * w * 0.8;
      final p = Path()
        ..moveTo(sx, y - d * 0.3)
        ..quadraticBezierTo(
          sx + rnd.nextDouble() * 40 - 20,
          y,
          sx + rnd.nextDouble() * 50 - 25,
          y + d * 0.3,
        );
      canvas.save();
      canvas.clipPath(Path()..addOval(rect));
      canvas.drawPath(p, vein);
      canvas.restore();
    }
  }

  // --------------------------------------------------------------- shapes
  Path _topPath(double cx, double cy, double w, double d) {
    final l = cx - w / 2, t = cy - d / 2;
    switch (shape) {
      case CakeShape.round:
        return Path()..addOval(Rect.fromLTWH(l, t, w, d));
      case CakeShape.square:
        return Path()
          ..moveTo(cx, t)
          ..lineTo(cx + w / 2, cy)
          ..lineTo(cx, t + d)
          ..lineTo(cx - w / 2, cy)
          ..close();
      case CakeShape.heart:
        return Path()
          ..moveTo(cx, t + d)
          ..cubicTo(
            l - w * 0.15,
            t + d * 0.55,
            l + w * 0.05,
            t - d * 0.15,
            cx,
            t + d * 0.28,
          )
          ..cubicTo(
            l + w * 0.95,
            t - d * 0.15,
            l + w * 1.15,
            t + d * 0.55,
            cx,
            t + d,
          )
          ..close();
    }
  }

  List<Offset> _samples(
    Path p,
    double step, {
    bool frontOnly = false,
    double minY = 0,
  }) {
    final out = <Offset>[];
    for (final m in p.computeMetrics()) {
      for (double dist = 0; dist < m.length; dist += step) {
        final t = m.getTangentForOffset(dist);
        if (t == null) continue;
        if (!frontOnly || t.position.dy >= minY) out.add(t.position);
      }
    }
    return out;
  }

  // ----------------------------------------------------------------- tier
  void _tier(Canvas canvas, double cx, double yTop, double w, double h) {
    final d = w * _depthFactor;
    final top = _topPath(cx, yTop, w, d);
    final frontMinY = shape == CakeShape.heart ? yTop - d * 0.18 : yTop;

    // side (extruded by stamping the top outline downwards)
    final sidePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          _shade(frosting, -0.14),
          frosting,
          _shade(frosting, 0.05),
          _shade(frosting, -0.18),
        ],
        stops: const [0, 0.3, 0.62, 1],
      ).createShader(Rect.fromLTWH(cx - w / 2, 0, w, 1));
    for (double dy = h; dy >= 0; dy -= 1.5) {
      canvas.save();
      canvas.translate(0, dy);
      canvas.drawPath(top, sidePaint);
      canvas.restore();
    }

    // ribbon band (behind top face so it tucks under the rim)
    final s = (w / 240).clamp(0.6, 1.0);
    if (decos.contains(Deco.ribbons)) {
      final band = Rect.fromLTWH(cx - 8 * s, yTop + d / 2 - 4, 16 * s, h + 4);
      canvas.drawRect(band, Paint()..color = _ribbonColor());
      canvas.drawRect(
        Rect.fromLTWH(cx - 8 * s, yTop + d / 2 - 4, 3 * s, h + 4),
        Paint()..color = Colors.white.withAlpha(60),
      );
    }

    // drips for the "cute" style
    if (style == CakeStyle.cute) {
      final drip = _dripColor();
      final pts = _samples(top, 15, frontOnly: true, minY: frontMinY);
      final p = Paint()..color = drip;
      for (int i = 0; i < pts.length; i++) {
        final len = 12.0 + ((i * 37) % 5) * 8.0;
        canvas.drawCircle(pts[i], 6, p);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(pts[i].dx - 5, pts[i].dy, 10, len),
            const Radius.circular(5),
          ),
          p,
        );
      }
    }

    // top face
    final tb = top.getBounds();
    canvas.drawPath(
      top,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -0.3),
          colors: [_shade(frosting, 0.08), frosting],
        ).createShader(tb),
    );
    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _shade(frosting, -0.12).withAlpha(140),
    );

    // style specific details
    switch (style) {
      case CakeStyle.vintage:
        _rosetteBorder(canvas, _samples(top, 12), 6.5);
        final bottom = top.shift(Offset(0, h));
        _rosetteBorder(
          canvas,
          _samples(bottom, 11, frontOnly: true, minY: frontMinY + h),
          7.5,
        );
        break;
      case CakeStyle.minimalist:
        canvas.drawPath(
          top,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = _shade(frosting, 0.1).withAlpha(200),
        );
        break;
      case CakeStyle.cute:
        _sprinkles(canvas, top);
        break;
      case CakeStyle.luxury:
        _goldDetails(canvas, top, h, frontMinY);
        break;
    }

    // pearls along the front rim
    if (decos.contains(Deco.pearls)) {
      for (final p in _samples(top, 14, frontOnly: true, minY: frontMinY)) {
        _pearl(canvas, p.translate(0, 2), 4.4);
      }
    }

    // bow
    if (decos.contains(Deco.ribbons)) {
      _bow(canvas, Offset(cx, yTop + d / 2 + h * 0.30), s);
    }
  }

  Color _ribbonColor() =>
      _isPinkish(frosting) ? const Color(0xFFC95A75) : const Color(0xFFE08397);

  bool _isPinkish(Color c) =>
      c.red > 220 && c.green < 200 && c.blue > 170 && c.red - c.green > 40;

  Color _dripColor() =>
      _isPinkish(frosting) ? const Color(0xFFFFF1F3) : const Color(0xFFF8B9C7);

  void _rosetteBorder(Canvas canvas, List<Offset> pts, double r) {
    final light = _shade(
      frosting,
      frosting.computeLuminance() > 0.8 ? -0.03 : 0.1,
    );
    final shadow = _shade(frosting, -0.14);
    for (final p in pts) {
      canvas.drawCircle(p.translate(0.6, 1.2), r, Paint()..color = shadow);
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: [Colors.white.withAlpha(230), light],
          ).createShader(Rect.fromCircle(center: p, radius: r)),
      );
      canvas.drawArc(
        Rect.fromCircle(center: p, radius: r * 0.6),
        0.5,
        4.2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = shadow.withAlpha(150),
      );
    }
  }

  void _sprinkles(Canvas canvas, Path top) {
    const colors = [
      Color(0xFFE9758F),
      Color(0xFFFFFFFF),
      Color(0xFFA9C09A),
      Color(0xFFF4C16D),
    ];
    final rnd = math.Random(5);
    final b = top.getBounds();
    int drawn = 0, tries = 0;
    while (drawn < 26 && tries < 300) {
      tries++;
      final p = Offset(
        b.left + rnd.nextDouble() * b.width,
        b.top + rnd.nextDouble() * b.height,
      );
      if (!top.contains(p)) continue;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(rnd.nextDouble() * math.pi);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-3.5, -1.2, 7, 2.4),
          const Radius.circular(1.2),
        ),
        Paint()..color = colors[drawn % colors.length],
      );
      canvas.restore();
      drawn++;
    }
  }

  void _goldDetails(Canvas canvas, Path top, double h, double frontMinY) {
    const gold = Color(0xFFC9A24B);
    const goldLight = Color(0xFFF1D88B);
    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = gold,
    );
    for (final row in [0.2, 0.27]) {
      final shifted = top.shift(Offset(0, h * row));
      final pts = _samples(
        shifted,
        row == 0.2 ? 7 : 14,
        frontOnly: true,
        minY: frontMinY + h * row,
      );
      for (final p in pts) {
        canvas.drawCircle(p, row == 0.2 ? 1.5 : 2.6, Paint()..color = gold);
        canvas.drawCircle(
          p.translate(-0.5, -0.5),
          row == 0.2 ? 0.6 : 1.0,
          Paint()..color = goldLight,
        );
      }
    }
    // gold flakes on top
    final rnd = math.Random(9);
    final b = top.getBounds();
    int drawn = 0, tries = 0;
    while (drawn < 16 && tries < 200) {
      tries++;
      final p = Offset(
        b.left + rnd.nextDouble() * b.width,
        b.top + rnd.nextDouble() * b.height,
      );
      if (!top.contains(p)) continue;
      final f = Path()
        ..moveTo(p.dx, p.dy - 3)
        ..lineTo(p.dx + 2.6, p.dy)
        ..lineTo(p.dx, p.dy + 3)
        ..lineTo(p.dx - 2.6, p.dy)
        ..close();
      canvas.drawPath(f, Paint()..color = drawn.isEven ? gold : goldLight);
      drawn++;
    }
  }

  // ------------------------------------------------------------ top decor
  void _topDecorations(Canvas canvas, double cx, double yTop, double w) {
    final d = w * _depthFactor;
    final s = (w / 160).clamp(0.7, 1.25);

    if (decos.contains(Deco.hearts)) {
      final spots = [
        Offset(-w * 0.28, -d * 0.02),
        Offset(w * 0.28, d * 0.02),
        Offset(-w * 0.12, d * 0.22),
        Offset(w * 0.14, -d * 0.22),
        Offset(0, d * 0.28),
      ];
      for (final o in spots) {
        final c = Offset(cx + o.dx, yTop + o.dy);
        final hp = _heartPath(c, 13 * s);
        canvas.drawPath(
          hp.shift(const Offset(0.8, 1.4)),
          Paint()..color = Colors.black.withAlpha(35),
        );
        canvas.drawPath(hp, Paint()..color = const Color(0xFFE9758F));
        canvas.drawCircle(
          c.translate(-3 * s, -3 * s),
          1.6 * s,
          Paint()..color = Colors.white.withAlpha(180),
        );
      }
    }

    if (decos.contains(Deco.flowers)) {
      final shift = decos.contains(Deco.cherries) ? -w * 0.1 : 0.0;
      final base = Offset(cx + shift, yTop - d * 0.04);
      final rnd = math.Random(2);
      // leaves
      final leaf = Paint()..color = const Color(0xFF7E9E6B);
      for (int i = 0; i < 7; i++) {
        final a = i * math.pi * 2 / 7 + 0.3;
        canvas.save();
        canvas.translate(
          base.dx + math.cos(a) * 30 * s,
          base.dy + math.sin(a) * 15 * s,
        );
        canvas.rotate(a);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 20 * s, height: 8 * s),
          leaf,
        );
        canvas.restore();
      }
      // baby's breath
      for (int i = 0; i < 18; i++) {
        final a = rnd.nextDouble() * math.pi * 2;
        final r = 26 + rnd.nextDouble() * 22;
        canvas.drawCircle(
          Offset(
            base.dx + math.cos(a) * r * s,
            base.dy + math.sin(a) * r * s * 0.55,
          ),
          1.7 * s,
          Paint()..color = Colors.white.withAlpha(235),
        );
      }
      // roses
      final roses = <List<double>>[
        [-20, -2, 13],
        [20, 0, 12],
        [0, 8, 12],
        [-8, -14, 11],
        [12, -14, 11],
        [0, -4, 14],
      ];
      for (final r in roses) {
        _rose(canvas, Offset(base.dx + r[0] * s, base.dy + r[1] * s), r[2] * s);
      }
    }

    if (decos.contains(Deco.cherries)) {
      final shift = decos.contains(Deco.flowers) ? w * 0.27 : 0.0;
      final mid = Offset(cx + shift, yTop + d * 0.02);
      _cherries(canvas, mid, s);
    }
  }

  Path _heartPath(Offset c, double s) => Path()
    ..moveTo(c.dx, c.dy + s * 0.5)
    ..cubicTo(
      c.dx - s * 0.9,
      c.dy - s * 0.05,
      c.dx - s * 0.45,
      c.dy - s * 0.7,
      c.dx,
      c.dy - s * 0.25,
    )
    ..cubicTo(
      c.dx + s * 0.45,
      c.dy - s * 0.7,
      c.dx + s * 0.9,
      c.dy - s * 0.05,
      c.dx,
      c.dy + s * 0.5,
    )
    ..close();

  void _rose(Canvas canvas, Offset o, double r) {
    canvas.drawCircle(
      o.translate(1, 2),
      r,
      Paint()..color = Colors.black.withAlpha(35),
    );
    canvas.drawCircle(
      o,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFF9C3CE), Color(0xFFE17B94)],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFB9506B).withAlpha(170);
    for (int i = 1; i <= 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(
          center: o.translate(i.isEven ? 1 : -1, 0),
          radius: r * i / 3.6,
        ),
        i * 1.2,
        4.0,
        false,
        line,
      );
    }
  }

  void _cherries(Canvas canvas, Offset mid, double s) {
    final r = 9.0 * s;
    final c1 = mid.translate(-10 * s, 6 * s);
    final c2 = mid.translate(10 * s, 8 * s);
    final stemTop = mid.translate(2 * s, -30 * s);
    final stem = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF5B7B3A);
    for (final c in [c1, c2]) {
      final p = Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(
          (c.dx + stemTop.dx) / 2,
          c.dy - r * 3,
          stemTop.dx,
          stemTop.dy,
        );
      canvas.drawPath(p, stem);
    }
    for (final c in [c1, c2]) {
      canvas.drawCircle(
        c.translate(1.5, 2.5),
        r,
        Paint()..color = Colors.black.withAlpha(40),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.4, -0.4),
            colors: [Color(0xFFFF6B6B), Color(0xFF9E1B2F)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
      canvas.drawCircle(
        c.translate(-r * 0.35, -r * 0.4),
        r * 0.2,
        Paint()..color = Colors.white.withAlpha(200),
      );
    }
  }

  void _pearl(Canvas canvas, Offset p, double r) {
    canvas.drawCircle(
      p.translate(0.8, 1.4),
      r,
      Paint()..color = Colors.black.withAlpha(40),
    );
    canvas.drawCircle(
      p,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.4),
          colors: [Color(0xFFFFFFFF), Color(0xFFE6DAD3)],
        ).createShader(Rect.fromCircle(center: p, radius: r)),
    );
  }

  void _bow(Canvas canvas, Offset c, double s) {
    final col = _ribbonColor();
    final dark = _shade(col, -0.1);
    Path loop(double dir) => Path()
      ..moveTo(c.dx, c.dy)
      ..cubicTo(
        c.dx + dir * 20 * s,
        c.dy - 30 * s,
        c.dx + dir * 46 * s,
        c.dy - 12 * s,
        c.dx + dir * 38 * s,
        c.dy + 6 * s,
      )
      ..cubicTo(
        c.dx + dir * 32 * s,
        c.dy + 22 * s,
        c.dx + dir * 14 * s,
        c.dy + 14 * s,
        c.dx,
        c.dy,
      )
      ..close();
    Path tail(double dir) => Path()
      ..moveTo(c.dx, c.dy)
      ..lineTo(c.dx + dir * 8 * s, c.dy + 30 * s)
      ..lineTo(c.dx + dir * 20 * s, c.dy + 26 * s)
      ..lineTo(c.dx + dir * 6 * s, c.dy - 2 * s)
      ..close();

    for (final dir in [-1.0, 1.0]) {
      canvas.drawPath(tail(dir), Paint()..color = dark);
    }
    for (final dir in [-1.0, 1.0]) {
      canvas.drawPath(
        loop(dir).shift(const Offset(0, 1.5)),
        Paint()..color = Colors.black.withAlpha(35),
      );
      canvas.drawPath(loop(dir), Paint()..color = col);
      canvas.drawPath(
        loop(dir),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = dark,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 14 * s, height: 16 * s),
        Radius.circular(5 * s),
      ),
      Paint()..color = dark,
    );
  }

  // -------------------------------------------------------------- message
  void _message(Canvas canvas, Size size, double plateY) {
    if (message.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: message,
        style: const TextStyle(
          fontFamily: 'serif',
          fontStyle: FontStyle.italic,
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: kCocoa,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: size.width - 40);
    tp.paint(canvas, Offset((size.width - tp.width) / 2, plateY + 78));
  }

  @override
  bool shouldRepaint(covariant CakePainter old) => true;
}
