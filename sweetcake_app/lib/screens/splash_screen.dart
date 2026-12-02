import 'package:flutter/material.dart';

import '../config/theme.dart';

/// Splash screen: logo beranimasi singkat sambil menunggu sesi dipulihkan.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  late final Animation<double> _rise = Tween<double>(begin: 12, end: 0).animate(
    CurvedAnimation(parent: _controller, curve: const Cubic(0.23, 1, 0.32, 1)),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: AnimatedBuilder(
            animation: _rise,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _rise.value),
              child: child,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Icon(Icons.cake_rounded, size: 46, color: AppColors.primary),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('SweetCake', style: AppTheme.heading(size: 32)),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Kue rumahan, dibuat dengan cinta',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xxl),
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
