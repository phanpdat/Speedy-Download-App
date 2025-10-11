import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:math' as math;
import 'dart:math';
import '../../../generated/assets.gen.dart';
import '../../modules/app/app_router.dart';
import '../..//common/extensions/int_duration.dart';
import '../../common/utils/getit_utils.dart';

@RoutePage()
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late AnimationController _bounceController;
  late AnimationController _rotateController;
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _pulseController;
  late AnimationController _morphController;
  late AnimationController _glowController;
  late AnimationController _particleController;
  late AnimationController _waveController;

  late Animation<double> _bounceAnimation;
  late Animation<double> _rotateAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _morphAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _particleAnimation;
  late Animation<double> _waveAnimation;

  final List<Particle> _particles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _generateParticles();
    _initializeAnimations();
    _startAnimations();
    _navigateAfterDelay();
  }

  void _generateParticles() {
    for (int i = 0; i < 20; i++) {
      _particles.add(Particle(
        x: _random.nextDouble() * 400,
        y: _random.nextDouble() * 800,
        size: _random.nextDouble() * 4 + 2,
        speed: _random.nextDouble() * 2 + 1,
        angle: _random.nextDouble() * 2 * math.pi,
      ));
    }
  }

  void _initializeAnimations() {
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _bounceAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.elasticOut,
    ));

    _rotateController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _rotateAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _rotateController,
      curve: Curves.easeInOut,
    ));

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    ));

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _morphController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );
    _morphAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _morphController,
      curve: Curves.easeInOut,
    ));

    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _glowAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));

    _particleController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _particleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _particleController,
      curve: Curves.linear,
    ));

    _waveController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );
    _waveAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _waveController,
      curve: Curves.easeInOut,
    ));
  }

  void _startAnimations() {
    _fadeController.forward();

    Future.delayed(const Duration(milliseconds: 300), () {
      _scaleController.forward();
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      _bounceController.forward();
    });

    Future.delayed(const Duration(milliseconds: 900), () {
      _rotateController.repeat();
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      _pulseController.repeat(reverse: true);
    });

    Future.delayed(const Duration(milliseconds: 1500), () {
      _morphController.repeat(reverse: true);
    });

    Future.delayed(const Duration(milliseconds: 1800), () {
      _glowController.repeat(reverse: true);
    });

    Future.delayed(const Duration(milliseconds: 2100), () {
      _particleController.repeat();
    });

    Future.delayed(const Duration(milliseconds: 2400), () {
      _waveController.repeat();
    });
  }

  void _navigateAfterDelay() async {
    await Future.delayed(3.seconds);
    if (mounted) {
      getIt<AppRouter>().replaceAll([LoginRoute()]);
    }
  }

  @override
  void dispose() {
    _bounceController.dispose();
    _rotateController.dispose();
    _fadeController.dispose();
    _scaleController.dispose();
    _pulseController.dispose();
    _morphController.dispose();
    _glowController.dispose();
    _particleController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF4A90E2),
              const Color(0xFF357ABD),
              const Color(0xFF2C3E50),
              const Color(0xFF1A1A2E),
            ],
            stops: const [0.0, 0.3, 0.7, 1.0],
          ),
        ),
        child: Stack(
          children: [
            ..._particles.map((particle) => AnimatedBuilder(
                  animation: _particleController,
                  builder: (context, child) {
                    final progress = _particleAnimation.value;
                    final x = particle.x +
                        math.cos(particle.angle + progress * 2 * math.pi) * 50;
                    final y = particle.y +
                        math.sin(particle.angle + progress * 2 * math.pi) * 50;

                    return Positioned(
                      left: x,
                      top: y,
                      child: Container(
                        width: particle.size,
                        height: particle.size,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.5),
                              blurRadius: 4,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                )),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _waveController,
                builder: (context, child) {
                  return CustomPaint(
                    size: Size(MediaQuery.of(context).size.width, 100),
                    painter: WavePainter(
                      animation: _waveAnimation.value,
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  );
                },
              ),
            ),
            Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _fadeController,
                  _scaleController,
                  _bounceController,
                  _rotateController,
                  _pulseController,
                  _morphController,
                  _glowController,
                ]),
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value * _pulseAnimation.value,
                    child: Transform.translate(
                      offset: Offset(
                        0,
                        (1 - _bounceAnimation.value) * 50,
                      ),
                      child: Transform.rotate(
                        angle: _rotateAnimation.value * 0.1,
                        child: Opacity(
                          opacity: _fadeAnimation.value,
                          child: Stack(
                            children: [
                              Container(
                                width: 150.w + (_glowAnimation.value * 30),
                                height: 150.w + (_glowAnimation.value * 30),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                      20 + (_morphAnimation.value * 10)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.white.withValues(
                                          alpha: 0.3 * _glowAnimation.value),
                                      blurRadius:
                                          30 + (_glowAnimation.value * 20),
                                      spreadRadius:
                                          5 + (_glowAnimation.value * 10),
                                    ),
                                    BoxShadow(
                                      color: const Color(0xFF4A90E2).withValues(
                                          alpha: 0.5 * _glowAnimation.value),
                                      blurRadius:
                                          20 + (_glowAnimation.value * 15),
                                      spreadRadius:
                                          3 + (_glowAnimation.value * 8),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 150.w,
                                height: 150.w,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                      20 + (_morphAnimation.value * 10)),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.3),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                    BoxShadow(
                                      color:
                                          Colors.white.withValues(alpha: 0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, -5),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                      20 + (_morphAnimation.value * 10)),
                                  child: Assets.appImages.logo.image(
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Positioned(
              bottom: 100,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _fadeController,
                builder: (context, child) {
                  return Opacity(
                    opacity: _fadeAnimation.value,
                    child: Center(
                      child: Text(
                        'Speedy Download',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 2,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Particle {
  double x;
  double y;
  double size;
  double speed;
  double angle;

  Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.angle,
  });
}

class WavePainter extends CustomPainter {
  final double animation;
  final Color color;

  WavePainter({required this.animation, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);

    for (double i = 0; i <= size.width; i += 5) {
      final y = size.height * 0.8 +
          math.sin((i / size.width * 2 * math.pi) + (animation * 2 * math.pi)) *
              20;
      path.lineTo(i, y);
    }

    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
