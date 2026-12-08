import 'dart:async';

import 'package:flutter/material.dart';

import '../core/common/context_extensions.dart';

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

  @override
  void initState() {
    super.initState();
    _alphaController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _alphaAnimation = CurvedAnimation(
      parent: _alphaController,
      curve: Curves.fastOutSlowIn,
    );

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOutBack),
    );

    _alphaController.forward();
    _scaleController.forward();

    _completeTimer = Timer(widget.duration, () {
      if (mounted) {
        widget.onComplete();
      }
    });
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    width: 96,
                    height: 96,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 96,
                        height: 96,
                        color: colorScheme.primaryContainer,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.photo_library_outlined,
                          size: 40,
                          color: colorScheme.primary,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  l10n.appName,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.splashSlogan,
                  style: TextStyle(
                    fontSize: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
