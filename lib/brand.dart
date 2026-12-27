import 'package:flutter/material.dart';

/// LifeVault's leaf mark, drawn as vectors so it stays sharp at every size.
class LifeVaultMark extends StatelessWidget {
  final double size;
  const LifeVaultMark({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _MarkPainter()),
      );
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final base = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xffaa74ff), Color(0xff4e23d8)],
      ).createShader(const Rect.fromLTWH(0, 0, 64, 64));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 64, 64), const Radius.circular(17)),
        base);
    final leaf = Path()
      ..moveTo(16, 41)
      ..cubicTo(17, 25, 31, 18, 49, 15)
      ..cubicTo(47, 32, 38, 45, 24, 46)
      ..cubicTo(20, 46, 18, 44, 16, 41)
      ..close();
    canvas.drawPath(leaf, Paint()..color = const Color(0xfff4eeff));
    final vein = Path()
      ..moveTo(14, 49)
      ..cubicTo(22, 37, 30, 33, 42, 27);
    canvas.drawPath(
        vein,
        Paint()
          ..color = const Color(0xffd9c6ff)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Layered landscape used on the dashboard's illustrated card.
class MountainArt extends StatelessWidget {
  const MountainArt({super.key});

  @override
  Widget build(BuildContext context) => const CustomPaint(
        painter: _MountainPainter(),
        child: SizedBox.expand(),
      );
}

class _MountainPainter extends CustomPainter {
  const _MountainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xff1a1d61),
                Color(0xff6743c1),
                Color(0xffe4a8da)
              ]).createShader(Offset.zero & size));
    canvas.drawCircle(
        Offset(w * .82, h * .29),
        h * .11,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xffffedfb),
            const Color(0xfff1b9e5).withValues(alpha: .8)
          ]).createShader(Rect.fromCircle(
              center: Offset(w * .82, h * .29), radius: h * .11)));
    Path mountain(List<Offset> points) => Path()
      ..moveTo(0, h)
      ..lineTo(0, points.first.dy)
      ..addPolygon(points, false)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
        mountain([
          Offset(0, h * .63),
          Offset(w * .17, h * .44),
          Offset(w * .32, h * .61),
          Offset(w * .51, h * .38),
          Offset(w * .72, h * .58),
          Offset(w, h * .39)
        ]),
        Paint()..color = const Color(0xff775bc5));
    canvas.drawPath(
        mountain([
          Offset(0, h * .76),
          Offset(w * .23, h * .57),
          Offset(w * .4, h * .74),
          Offset(w * .64, h * .48),
          Offset(w * .79, h * .67),
          Offset(w, h * .51)
        ]),
        Paint()..color = const Color(0xff4b3b9a));
    canvas.drawPath(
        mountain([
          Offset(0, h * .87),
          Offset(w * .2, h * .69),
          Offset(w * .43, h * .91),
          Offset(w * .65, h * .66),
          Offset(w * .85, h * .85),
          Offset(w, h * .73)
        ]),
        Paint()..color = const Color(0xff25276b));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class WelcomeWaves extends StatelessWidget {
  final bool dark;
  const WelcomeWaves({super.key, required this.dark});

  @override
  Widget build(BuildContext context) => CustomPaint(
      painter: _WelcomeWavesPainter(dark), child: const SizedBox.expand());
}

class _WelcomeWavesPainter extends CustomPainter {
  final bool dark;
  const _WelcomeWavesPainter(this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final haze = Paint()
      ..shader = RadialGradient(colors: [
        const Color(0xff8652ee).withValues(alpha: dark ? .28 : .14),
        Colors.transparent,
      ]).createShader(
          Rect.fromCircle(center: Offset(w * .55, h * .21), radius: w * .66));
    canvas.drawRect(Offset.zero & size, haze);
    final back = Path()
      ..moveTo(0, h * .68)
      ..cubicTo(w * .22, h * .62, w * .43, h * .9, w, h * .74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
        back,
        Paint()
          ..color = dark ? const Color(0xff21164d) : const Color(0xffeee7ff));
    final front = Path()
      ..moveTo(0, h * .83)
      ..cubicTo(w * .26, h * .68, w * .55, h * .91, w, h * .83)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
        front,
        Paint()
          ..color = dark ? const Color(0xff301b74) : const Color(0xffdacbff));
  }

  @override
  bool shouldRepaint(covariant _WelcomeWavesPainter oldDelegate) =>
      dark != oldDelegate.dark;
}

/// Lightweight vector artwork for the dashboard hero.
class VaultOrbitArt extends StatelessWidget {
  final double size;
  const VaultOrbitArt({super.key, this.size = 170});

  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: size, child: CustomPaint(painter: _OrbitPainter()));
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 180, size.height / 180);
    final ring = Paint()
      ..color = Colors.white.withValues(alpha: .27)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(const Offset(90, 90), 72, ring);
    canvas.drawCircle(const Offset(90, 90), 52, ring);
    canvas.drawCircle(const Offset(90, 90), 31, ring);
    final glow = Paint()
      ..shader = RadialGradient(colors: [
        Colors.white.withValues(alpha: .32),
        Colors.white.withValues(alpha: 0)
      ]).createShader(const Rect.fromLTWH(35, 35, 110, 110));
    canvas.drawCircle(const Offset(90, 90), 56, glow);
    final core = Paint()..color = Colors.white.withValues(alpha: .9);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(70, 66, 40, 48), const Radius.circular(9)),
        core);
    final fold = Path()
      ..moveTo(97, 66)
      ..lineTo(110, 79)
      ..lineTo(97, 79)
      ..close();
    canvas.drawPath(fold, Paint()..color = const Color(0xffc9b4ff));
    final mark = Paint()
      ..color = const Color(0xff6a43d6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final check = Path()
      ..moveTo(78, 94)
      ..lineTo(86, 102)
      ..lineTo(101, 86);
    canvas.drawPath(check, mark);
    for (final point in [
      const Offset(90, 18),
      const Offset(155, 58),
      const Offset(28, 123),
      const Offset(132, 143),
    ]) {
      canvas.drawCircle(
          point, 4.5, Paint()..color = Colors.white.withValues(alpha: .85));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
