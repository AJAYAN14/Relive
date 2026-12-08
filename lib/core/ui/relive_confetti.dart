import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_design_tokens.dart';

class _ConfettiParticle {
  const _ConfettiParticle({
    required this.vx,
    required this.vy,
    required this.color,
    required this.rotation,
    required this.rotationSpeed,
  });

  final double vx;
  final double vy;
  final Color color;
  final double rotation;
  final double rotationSpeed;
}

/// 庆祝撒花粒子动画画布组件，支持系统减弱动态效果降级。
class ReliveConfetti extends StatefulWidget {
  /// 创建一个粒子撒花动画组件。
  const ReliveConfetti({
    super.key,
    this.intensity = 100,
    this.hapticsEnabled = true,
  });

  /// 生成的粒子数量与爆发强度。
  final int intensity;

  /// 是否触发初始触觉反馈。
  final bool hapticsEnabled;

  @override
  State<ReliveConfetti> createState() => _ReliveConfettiState();
}

class _ReliveConfettiState extends State<ReliveConfetti>
    with SingleTickerProviderStateMixin {
  static const List<Color> _palette = <Color>[
    AppColors.reliveParticleRed,
    AppColors.reliveParticleTeal,
    AppColors.reliveParticleGold,
    AppColors.reliveParticleBlue,
    AppColors.reliveParticleGreen,
    AppColors.reliveParticleOrange,
    AppColors.reliveParticleLightBlue,
  ];

  late final AnimationController _controller;
  late List<_ConfettiParticle> _particles;
  late double _maxDurationSec;
  bool _hasPlayedInitial = false;

  @override
  void initState() {
    super.initState();
    _maxDurationSec = widget.intensity > 100 ? 4.0 : 2.5;
    _particles = _generateParticles(widget.intensity);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (_maxDurationSec * 1000).round()),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasPlayedInitial) {
      _hasPlayedInitial = true;
      _play();
    }
  }

  @override
  void didUpdateWidget(covariant ReliveConfetti oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.intensity != oldWidget.intensity) {
      _maxDurationSec = widget.intensity > 100 ? 4.0 : 2.5;
      _particles = _generateParticles(widget.intensity);
      _controller.duration = Duration(
        milliseconds: (_maxDurationSec * 1000).round(),
      );
      _play();
    }
  }

  List<_ConfettiParticle> _generateParticles(int count) {
    final random = math.Random();
    final speedBoost = count > 100 ? 1.5 : 1.0;
    return List<_ConfettiParticle>.generate(count, (_) {
      final angle = random.nextDouble() * 2 * math.pi;
      final speed = (random.nextDouble() * 15 + 10) * speedBoost;
      return _ConfettiParticle(
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed - 15,
        color: _palette[random.nextInt(_palette.length)],
        rotation: random.nextDouble() * 360,
        rotationSpeed: random.nextDouble() * 10 - 5,
      );
    });
  }

  void _play() {
    if (AppMotion.isReduced(context)) {
      _controller.value = 1.0;
      return;
    }
    if (widget.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isReduced(context)) {
      return const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _ConfettiPainter(
                particles: _particles,
                timeSec: _controller.value * _maxDurationSec,
                maxDurationSec: _maxDurationSec,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({
    required this.particles,
    required this.timeSec,
    required this.maxDurationSec,
  });

  final List<_ConfettiParticle> particles;
  final double timeSec;
  final double maxDurationSec;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final alpha = (1.0 - timeSec / maxDurationSec).clamp(0.0, 1.0);
    if (alpha <= 0) {
      return;
    }

    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final dx = p.vx * timeSec * 40;
      final dy = p.vy * timeSec * 40 + 0.5 * 60.0 * timeSec * timeSec * 40;
      final x = cx + dx;
      final y = cy + dy;
      if (y >= size.height) {
        continue;
      }

      final angleRad =
          (p.rotation + p.rotationSpeed * timeSec * 10) * math.pi / 180;
      paint.color = p.color.withValues(alpha: alpha);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angleRad);
      canvas.drawRect(const Rect.fromLTWH(-8, -4, 16, 8), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.timeSec != timeSec ||
        oldDelegate.particles != particles;
  }
}
