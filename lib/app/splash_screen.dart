import 'dart:async';

import 'package:flutter/material.dart';

import '../core/common/context_extensions.dart';
import '../core/theme/app_design_tokens.dart';

/// 应用冷启动过渡页。
class SplashScreen extends StatefulWidget {
  /// 创建一个冷启动过渡页。
  const SplashScreen({
    super.key,
    this.duration = const Duration(milliseconds: 1100),
    required this.onComplete,
  });

  /// 过渡停留时长。
  final Duration duration;

  /// 过渡结束后触发的导航回调。
  final VoidCallback onComplete;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _alphaController;
  late final AnimationController _scaleController;
  late final Animation<double> _alphaAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _completeTimer;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _alphaController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _alphaAnimation = CurvedAnimation(
      parent: _alphaController,
      curve: AppMotion.standardCurve,
    );

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: AppMotion.emphasizeCurve),
    );

    _completeTimer = Timer(widget.duration, () {
      if (mounted) {
        widget.onComplete();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasStarted) {
      _hasStarted = true;
      if (AppMotion.isReduced(context)) {
        _alphaController.value = 1.0;
        _scaleController.value = 1.0;
      } else {
        _alphaController.forward();
        _scaleController.forward();
      }
    }
  }

  @override
  void dispose() {
    _completeTimer?.cancel();
    _alphaController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Scaffold(
      backgroundColor: semantic.canvas,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[
              _alphaController,
              _scaleController,
            ]),
            builder: (context, child) {
              return Opacity(
                opacity: _alphaAnimation.value.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: child,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: AppRadius.mdAll,
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      width: 88,
                      height: 88,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) {
                        return Container(
                          width: 88,
                          height: 88,
                          color: semantic.accentSoft,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.photo_library_outlined,
                            size: 38,
                            color: semantic.accent,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    l10n.appName,
                    textAlign: TextAlign.center,
                    style: textTheme.displaySmall?.copyWith(
                      color: semantic.textPrimary,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.splashSlogan,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
