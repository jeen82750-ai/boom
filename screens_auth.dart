import 'dart:async';

import 'package:flutter/gestures.dart'; // ✅ FIX: Added for TapGestureRecognizer
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pinput/pinput.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:animate_do/animate_do.dart';

import 'app.dart';
import 'providers.dart';
import 'services.dart';
import 'widgets.dart';

// ═══════════════════════════════════════════════════════
// SPLASH SCREEN (FIXED — Error Recovery + Reduced Delay
//                       + Simplified Animation)
// ═══════════════════════════════════════════════════════

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  // ✅ FIX: Error recovery state
  bool _hasError = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _animController.forward();
    _initializeAndNavigate();
  }

  Future<void> _initializeAndNavigate() async {
    try {
      // ✅ FIX: SharedPrefsService should already be initialized in main.dart
      // This is a safety fallback — no-op if already initialized
      try {
        await SharedPrefsService.init();
      } catch (_) {
        // May already be initialized from main.dart
      }

      // Initialize push notifications
      await PushNotificationService.initialize();

      // Check auth status
      await ref.read(authProvider.notifier).checkAuth();

      // ✅ FIX: Reduced from 2.5s to 800ms — only wait for animation to finish
      // No artificial delay, just enough time for branding visibility
      await Future.delayed(const Duration(milliseconds: 800));

      if (!mounted) return;

      final authState = ref.read(authProvider);

      if (authState.isAuthenticated) {
        AnalyticsService.logScreenView('home');
        context.go('/home');
      } else {
        final isFirstLaunch = SharedPrefsService.isFirstLaunch();
        if (isFirstLaunch || !SharedPrefsService.isOnboardingComplete()) {
          context.go('/onboarding');
        } else {
          context.go('/login');
        }
      }
    } catch (e) {
      debugPrint('Splash init error: $e');

      // ✅ FIX: Show error UI with retry instead of silent redirect
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = _getUserFriendlyError(e);
        });
      }
    }
  }

  String _getUserFriendlyError(dynamic error) {
    final msg = error.toString().toLowerCase();
    if (msg.contains('network') || msg.contains('socket')) {
      return 'No internet connection. Please check your network and try again.';
    }
    if (msg.contains('firebase') || msg.contains('server')) {
      return 'Unable to connect to server. Please try again later.';
    }
    return 'Something went wrong during initialization. Please try again.';
  }

  void _retryInit() {
    setState(() {
      _hasError = false;
      _errorMessage = '';
    });
    _initializeAndNavigate();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.splashGradient,
        ),
        child: _hasError ? _buildErrorRecoveryUI() : _buildSplashContent(),
      ),
    );
  }

  // ✅ FIX: Error recovery UI with retry button
  Widget _buildErrorRecoveryUI() {
    return SafeArea(
      child: FadeIn(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cloud_off_rounded,
                    size: 40,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: AppDimensions.xl),
                Text(
                  'Initialization Failed',
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                Text(
                  _errorMessage,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.85),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppDimensions.xxl),
                ElevatedButton.icon(
                  onPressed: _retryInit,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(
                    'Retry',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(160, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusMd),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSplashContent() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 3),

        // ✅ FIX: Simplified animation — Opacity instead of FadeTransition
        // FadeTransition inside AnimatedBuilder was redundant
        AnimatedBuilder(
          animation: _animController,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Opacity(
                opacity: _fadeAnimation.value,
                child: child,
              ),
            );
          },
          child: Container(
            width: AppDimensions.logoSizeSplash,
            height: AppDimensions.logoSizeSplash,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Center(
              child: ShaderMask(
                shaderCallback: (bounds) =>
                    AppColors.primaryGradient.createShader(bounds),
                child: const Icon(
                  Icons.monetization_on_rounded,
                  size: 56,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: AppDimensions.xl),

        // App Name
        FadeInUp(
          delay: const Duration(milliseconds: 600),
          duration: const Duration(milliseconds: 600),
          child: Text(
            AppStrings.appName,
            style: GoogleFonts.poppins(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
              letterSpacing: 1.5,
            ),
          ),
        ),

        const SizedBox(height: AppDimensions.sm),

        // Tagline
        FadeInUp(
          delay: const Duration(milliseconds: 900),
          duration: const Duration(milliseconds: 600),
          child: Text(
            AppStrings.appTagline,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.white.withOpacity(0.85),
              letterSpacing: 0.5,
            ),
          ),
        ),

        const Spacer(flex: 3),

        // Loading indicator
        FadeIn(
          delay: const Duration(milliseconds: 1200),
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              color: Colors.white.withOpacity(0.7),
              strokeWidth: 2.5,
            ),
          ),
        ),

        const SizedBox(height: AppDimensions.xxxxl),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════
// ONBOARDING SCREEN (FIXED — Earnings Disclaimer Added)
// ═══════════════════════════════════════════════════════

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();

  final List<_OnboardingSlide> _slides = const [
    _OnboardingSlide(
      icon: Icons.task_alt_rounded,
      title: AppStrings.onboardTitle1,
      description: AppStrings.onboardDesc1,
      gradient: LinearGradient(
        colors: [Color(0xFF00B4D8), Color(0xFF48CAE4)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    _OnboardingSlide(
      icon: Icons.monetization_on_rounded,
      title: AppStrings.onboardTitle2,
      description: AppStrings.onboardDesc2,
      gradient: LinearGradient(
        colors: [Color(0xFF7C4DFF), Color(0xFFB388FF)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    _OnboardingSlide(
      icon: Icons.account_balance_wallet_rounded,
      title: AppStrings.onboardTitle3,
      description: AppStrings.onboardDesc3,
      gradient: LinearGradient(
        colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView('onboarding');
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    final currentPage = ref.read(onboardingPageProvider);
    if (currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _completeOnboarding() {
    SharedPrefsService.setOnboardingComplete(true);
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final currentPage = ref.watch(onboardingPageProvider);
    final isLastPage = currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar: Language + Skip
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.base,
                vertical: AppDimensions.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Language Button
                  GestureDetector(
                    onTap: () => LanguagePickerDialog.show(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusSm),
                        border:
                            Border.all(color: AppColors.divider, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.language_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Consumer(
                            builder: (context, ref, _) {
                              final langNotifier =
                                  ref.watch(languageProvider.notifier);
                              return Text(
                                langNotifier.currentLanguageName,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Skip Button
                  if (!isLastPage)
                    TextButton(
                      onPressed: _completeOnboarding,
                      child: Text(
                        AppStrings.skip,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Page View
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  ref.read(onboardingPageProvider.notifier).state = index;
                },
                itemBuilder: (context, index) {
                  return _OnboardingPage(slide: _slides[index]);
                },
              ),
            ),

            // Bottom Section
            Padding(
              padding: const EdgeInsets.all(AppDimensions.xl),
              child: Column(
                children: [
                  // Dot Indicator
                  SmoothPageIndicator(
                    controller: _pageController,
                    count: _slides.length,
                    effect: ExpandingDotsEffect(
                      activeDotColor: AppColors.primary,
                      dotColor: AppColors.primary.withOpacity(0.2),
                      dotHeight: 8,
                      dotWidth: 8,
                      expansionFactor: 3,
                      spacing: 6,
                    ),
                  ),

                  const SizedBox(height: AppDimensions.xl),

                  // ✅ FIX: Earnings disclaimer on last page
                  if (isLastPage) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.base,
                      ),
                      child: Text(
                        '*Earnings depend on task availability and successful completion. '
                        'Results may vary. Terms & conditions apply.',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: AppColors.textLight,
                          fontStyle: FontStyle.italic,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),
                  ],

                  // Next / Get Started Button
                  GradientButton(
                    text: isLastPage
                        ? AppStrings.getStarted
                        : AppStrings.next,
                    onPressed: _onNext,
                    icon: isLastPage
                        ? Icons.rocket_launch_rounded
                        : Icons.arrow_forward_rounded,
                  ),

                  const SizedBox(height: AppDimensions.base),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  final IconData icon;
  final String title;
  final String description;
  final LinearGradient gradient;

  const _OnboardingSlide({
    required this.icon,
    required this.title,
    required this.description,
    required this.gradient,
  });
}

class _OnboardingPage extends StatelessWidget {
  final _OnboardingSlide slide;

  const _OnboardingPage({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),

          // Illustration
          FadeInDown(
            duration: const Duration(milliseconds: 600),
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                gradient: slide.gradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: slide.gradient.colors.first.withOpacity(0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Icon(
                slide.icon,
                size: 72,
                color: AppColors.white,
              ),
            ),
          ),

          const SizedBox(height: AppDimensions.xxxl),

          // Title
          FadeInUp(
            delay: const Duration(milliseconds: 200),
            duration: const Duration(milliseconds: 500),
            child: Text(
              slide.title,
              style: GoogleFonts.poppins(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: AppDimensions.base),

          // Description
          FadeInUp(
            delay: const Duration(milliseconds: 400),
            duration: const Duration(milliseconds: 500),
            child: Text(
              slide.description,
              style: GoogleFonts.poppins(
                fontSize: 15,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// LOGIN SCREEN (FIXED — Tappable Privacy/Terms Links,
//   Country Code Selector, Controller Disposal,
//   Google Icon Asset)
// ═══════════════════════════════════════════════════════

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  // ✅ FIX: Properly managed TapGestureRecognizers (disposed on widget dispose)
  late final TapGestureRecognizer _privacyTapRecognizer;
  late final TapGestureRecognizer _termsTapRecognizer;

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView('login');

    _privacyTapRecognizer = TapGestureRecognizer()
      ..onTap = _showPrivacyPolicy;
    _termsTapRecognizer = TapGestureRecognizer()
      ..onTap = _showTermsConditions;
  }

  @override
  void dispose() {
    _privacyTapRecognizer.dispose();
    _termsTapRecognizer.dispose();
    super.dispose();
  }

  // ✅ FIX: Privacy Policy dialog — user can now READ the policy
  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: Text(
          AppStrings.privacyPolicy,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(
              AppStrings.privacyPolicyContent,
              style: GoogleFonts.poppins(fontSize: 13, height: 1.6),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppStrings.close,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ FIX: Terms & Conditions dialog — user can now READ the terms
  void _showTermsConditions() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: Text(
          AppStrings.termsConditions,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(
              AppStrings.termsConditionsContent,
              style: GoogleFonts.poppins(fontSize: 13, height: 1.6),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppStrings.close,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final privacyAccepted = ref.watch(privacyAcceptedProvider);

    // Listen for auth state changes
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.isAuthenticated) {
        context.go('/home');
      }
      if (next.status == AuthStatus.error && next.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        ref.read(authProvider.notifier).clearError();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.xl),
          child: Column(
            children: [
              const SizedBox(height: AppDimensions.xxxl),

              // App Logo
              FadeInDown(
                duration: const Duration(milliseconds: 600),
                child: Container(
                  width: AppDimensions.logoSizeLogin,
                  height: AppDimensions.logoSizeLogin,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusLg),
                    boxShadow: [AppColors.buttonShadow],
                  ),
                  child: const Icon(
                    Icons.monetization_on_rounded,
                    size: 40,
                    color: AppColors.white,
                  ),
                ),
              ),

              const SizedBox(height: AppDimensions.xxl),

              // Welcome Illustration
              FadeInUp(
                delay: const Duration(milliseconds: 200),
                duration: const Duration(milliseconds: 500),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.waving_hand_rounded,
                    size: 56,
                    color: AppColors.primary,
                  ),
                ),
              ),

              const SizedBox(height: AppDimensions.xl),

              // Title
              FadeInUp(
                delay: const Duration(milliseconds: 300),
                duration: const Duration(milliseconds: 500),
                child: Text(
                  AppStrings.signInSignUp,
                  style: GoogleFonts.poppins(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: AppDimensions.sm),

              // Subtitle
              FadeInUp(
                delay: const Duration(milliseconds: 400),
                duration: const Duration(milliseconds: 500),
                child: Text(
                  AppStrings.chooseMethod,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: AppDimensions.xxl),

              // ✅ FIX: Privacy Checkbox — Links are now TAPPABLE
              FadeInUp(
                delay: const Duration(milliseconds: 500),
                duration: const Duration(milliseconds: 500),
                child: Container(
                  padding: const EdgeInsets.all(AppDimensions.md),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(
                      color: privacyAccepted
                          ? AppColors.primary
                          : AppColors.divider,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Checkbox — tappable to toggle
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          ref.read(privacyAcceptedProvider.notifier).state =
                              !privacyAccepted;
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            gradient: privacyAccepted
                                ? AppColors.buttonGradient
                                : null,
                            color: privacyAccepted
                                ? null
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: privacyAccepted
                                ? null
                                : Border.all(
                                    color: AppColors.textLight,
                                    width: 2,
                                  ),
                          ),
                          child: privacyAccepted
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: AppColors.white,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),

                      // ✅ FIX: RichText with TapGestureRecognizers on links
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                            children: [
                              const TextSpan(
                                text: AppStrings.privacyAgree,
                              ),
                              TextSpan(
                                text: AppStrings.privacyPolicy,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                  decoration: TextDecoration.underline,
                                ),
                                // ✅ FIX: Now tappable — opens Privacy Policy
                                recognizer: _privacyTapRecognizer,
                              ),
                              const TextSpan(text: ' & '),
                              TextSpan(
                                text: AppStrings.termsConditions,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                  decoration: TextDecoration.underline,
                                ),
                                // ✅ FIX: Now tappable — opens Terms & Conditions
                                recognizer: _termsTapRecognizer,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppDimensions.xl),

              // Google Sign In Button
              FadeInUp(
                delay: const Duration(milliseconds: 600),
                duration: const Duration(milliseconds: 500),
                child: GradientButton(
                  text: AppStrings.continueWithGoogle,
                  isLoading: authState.isLoading,
                  isEnabled: privacyAccepted,
                  onPressed: privacyAccepted
                      ? () {
                          ref
                              .read(authProvider.notifier)
                              .signInWithGoogle();
                        }
                      : null,
                  // ✅ FIX: Uses asset with fallback for Google icon
                  iconWidget: Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/icons/google_icon.png',
                        width: 18,
                        height: 18,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            'G',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppDimensions.base),

              // Phone Sign In Button
              FadeInUp(
                delay: const Duration(milliseconds: 700),
                duration: const Duration(milliseconds: 500),
                child: GradientButton(
                  text: AppStrings.useMobileNumber,
                  isEnabled: privacyAccepted && !authState.isLoading,
                  onPressed: privacyAccepted && !authState.isLoading
                      ? () => _showPhoneDialog()
                      : null,
                  icon: Icons.phone_android_rounded,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0096C7), Color(0xFF0077A8)],
                  ),
                ),
              ),

              const SizedBox(height: AppDimensions.xxl),

              // Not enabled message
              if (!privacyAccepted)
                FadeIn(
                  child: Text(
                    'Please agree to the Privacy Policy to continue',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textLight,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ FIX: Phone dialog with country code selector + controller disposal
  void _showPhoneDialog() {
    final phoneController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        // ✅ FIX: Country code selector state
        String selectedCountryCode = '+91';
        String selectedFlag = '🇮🇳';

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(AppDimensions.radiusLg),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.xl),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.phone_android_rounded,
                          color: AppColors.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.base),

                      // Title
                      Text(
                        AppStrings.enterPhone,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        'We will send you a verification code',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.lg),

                      // ✅ FIX: Phone Input with Country Code Selector
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Country Code Dropdown
                          Container(
                            height: 56,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                            ),
                            decoration: BoxDecoration(
                              border:
                                  Border.all(color: AppColors.divider),
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusMd,
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: selectedCountryCode,
                                isDense: false,
                                items: const [
                                  DropdownMenuItem(
                                    value: '+91',
                                    child: Text('🇮🇳 +91'),
                                  ),
                                  DropdownMenuItem(
                                    value: '+62',
                                    child: Text('🇮🇩 +62'),
                                  ),
                                  DropdownMenuItem(
                                    value: '+1',
                                    child: Text('🇺🇸 +1'),
                                  ),
                                  DropdownMenuItem(
                                    value: '+44',
                                    child: Text('🇬🇧 +44'),
                                  ),
                                  DropdownMenuItem(
                                    value: '+971',
                                    child: Text('🇦🇪 +971'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setDialogState(() {
                                      selectedCountryCode = value;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),

                          // Phone Number Field
                          Expanded(
                            child: TextFormField(
                              controller: phoneController,
                              keyboardType: TextInputType.phone,
                              maxLength: 12,
                              autofocus: true,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 1,
                              ),
                              decoration: InputDecoration(
                                hintText: AppStrings.phoneHint,
                                counterText: '',
                              ),
                              validator: (value) {
                                if (value == null ||
                                    value.trim().isEmpty) {
                                  return 'Please enter your number';
                                }
                                final digits = value
                                    .trim()
                                    .replaceAll(RegExp(r'[^0-9]'), '');
                                if (digits.length < 10) {
                                  return 'Enter a valid phone number';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.xl),

                      // Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 46),
                              ),
                              child: const Text(AppStrings.cancel),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.md),
                          Expanded(
                            child: GradientButton(
                              text: AppStrings.sendOtp,
                              height: 46,
                              onPressed: () {
                                if (formKey.currentState!.validate()) {
                                  final phone =
                                      '$selectedCountryCode${phoneController.text.trim()}';
                                  Navigator.of(dialogContext).pop();
                                  ref
                                      .read(authProvider.notifier)
                                      .sendOtp(phone);
                                  context.push('/otp', extra: phone);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).then((_) {
      // ✅ FIX: Dispose controller after dialog closes — prevents memory leak
      phoneController.dispose();
    });
  }
}

// ═══════════════════════════════════════════════════════
// OTP SCREEN (FIXED — No Double Submission, Rate Limiting,
//   Async Resend, Masked Phone, State Cleanup)
// ═══════════════════════════════════════════════════════

class OtpScreen extends ConsumerStatefulWidget {
  final String phoneNumber;

  const OtpScreen({
    super.key,
    required this.phoneNumber,
  });

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  // ✅ FIX: Rate limiting for OTP attempts
  int _attemptCount = 0;
  bool _isRateLimited = false;
  Timer? _rateLimitTimer;
  static const int _maxAttempts = 5;
  static const Duration _rateLimitCooldown = Duration(minutes: 2);

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView('otp_verification');

    // Start timer
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(otpTimerProvider.notifier).startTimer();
    });
  }

  @override
  void dispose() {
    _otpController.dispose();
    _focusNode.dispose();
    _rateLimitTimer?.cancel();
    super.dispose();
  }

  String get _maskedPhone {
    if (widget.phoneNumber.length > 5) {
      final prefix = widget.phoneNumber.substring(0, 4);
      final suffix =
          widget.phoneNumber.substring(widget.phoneNumber.length - 3);
      return '$prefix XXXXX $suffix';
    }
    return widget.phoneNumber;
  }

  // ✅ FIX: Single entry point for OTP verification with rate limiting
  void _verifyOtp(String otp) {
    if (otp.length != 6) return;

    // Rate limit check
    if (_isRateLimited) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Too many attempts. Please wait before trying again.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _attemptCount++;

    if (_attemptCount >= _maxAttempts) {
      setState(() => _isRateLimited = true);

      _rateLimitTimer = Timer(_rateLimitCooldown, () {
        if (mounted) {
          setState(() {
            _isRateLimited = false;
            _attemptCount = 0;
          });
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Too many attempts. Please wait 2 minutes.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _focusNode.unfocus();
    ref.read(authProvider.notifier).verifyOtp(otp);
  }

  // ✅ FIX: Async resend with proper success/error handling
  Future<void> _handleResendOtp() async {
    ref.read(otpTimerProvider.notifier).resetTimer();

    try {
      await ref.read(authProvider.notifier).resendOtp();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // ✅ FIX: Masked phone number — not full number
            content: Text('OTP resent to $_maskedPhone'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to resend OTP. Please try again.',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ✅ FIX: Clean up state when leaving OTP screen
  void _handleBack() {
    ref.read(authProvider.notifier).clearError();
    // NOTE: Requires cancelTimer() method on OtpTimerNotifier
    // to properly stop the countdown. See providers.dart changes below.
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final timerValue = ref.watch(otpTimerProvider);
    final canResend = ref.watch(otpTimerProvider.notifier).canResend;
    final formattedTime =
        ref.read(otpTimerProvider.notifier).formattedTime;

    // Listen for auth state changes
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.isAuthenticated) {
        context.go('/home');
      }
      if (next.status == AuthStatus.error && next.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        ref.read(authProvider.notifier).clearError();
        _otpController.clear();
      }
    });

    // Pinput Theme
    final defaultPinTheme = PinTheme(
      width: AppDimensions.otpFieldSize,
      height: AppDimensions.otpFieldSize,
      textStyle: GoogleFonts.poppins(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.divider, width: 2),
        boxShadow: [AppColors.softShadow],
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.primary, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );

    final submittedPinTheme = defaultPinTheme.copyWith(
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
    );

    final errorPinTheme = defaultPinTheme.copyWith(
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.05),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.error, width: 2),
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          // ✅ FIX: Uses _handleBack for proper cleanup
          onPressed: authState.isLoading ? null : _handleBack,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.xl),
          child: Column(
            children: [
              const SizedBox(height: AppDimensions.xl),

              // Icon
              FadeInDown(
                duration: const Duration(milliseconds: 500),
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: [AppColors.buttonShadow],
                  ),
                  child: const Icon(
                    Icons.sms_rounded,
                    size: 36,
                    color: AppColors.white,
                  ),
                ),
              ),

              const SizedBox(height: AppDimensions.xl),

              // Title
              FadeInUp(
                delay: const Duration(milliseconds: 200),
                child: Text(
                  AppStrings.verifyNumber,
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: AppDimensions.sm),

              // Subtitle with masked phone number
              FadeInUp(
                delay: const Duration(milliseconds: 300),
                child: Column(
                  children: [
                    Text(
                      AppStrings.enterOtp,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _maskedPhone,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                        letterSpacing: 1,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppDimensions.xxxl),

              // OTP Input
              FadeInUp(
                delay: const Duration(milliseconds: 400),
                child: Pinput(
                  length: 6,
                  controller: _otpController,
                  focusNode: _focusNode,
                  autofocus: true,
                  defaultPinTheme: defaultPinTheme,
                  focusedPinTheme: focusedPinTheme,
                  submittedPinTheme: submittedPinTheme,
                  errorPinTheme: errorPinTheme,
                  pinAnimationType: PinAnimationType.scale,
                  animationDuration: const Duration(milliseconds: 200),
                  hapticFeedbackType: HapticFeedbackType.lightImpact,
                  enabled: !authState.isLoading && !_isRateLimited,
                  // ✅ FIX: ONLY onCompleted — removed duplicate onChanged
                  onCompleted: _verifyOtp,
                  // ❌ REMOVED: onChanged with duplicate _verifyOtp call
                ),
              ),

              const SizedBox(height: AppDimensions.xl),

              // Rate limit warning
              if (_isRateLimited)
                FadeIn(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: AppDimensions.md),
                    padding: const EdgeInsets.all(AppDimensions.md),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusMd),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.error,
                          size: 20,
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Expanded(
                          child: Text(
                            'Too many attempts. Please wait before trying again.',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Timer & Resend
              FadeInUp(
                delay: const Duration(milliseconds: 500),
                child: canResend
                    ? GestureDetector(
                        // ✅ FIX: Async resend — success shown only AFTER completion
                        onTap: authState.isLoading ? null : _handleResendOtp,
                        child: Text(
                          AppStrings.resendOtp,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      )
                    : RichText(
                        text: TextSpan(
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                          children: [
                            const TextSpan(
                                text: '${AppStrings.resendIn} '),
                            TextSpan(
                              text: formattedTime,
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),

              const SizedBox(height: AppDimensions.xxxl),

              // Verify Button
              FadeInUp(
                delay: const Duration(milliseconds: 600),
                child: GradientButton(
                  text: AppStrings.verify,
                  isLoading: authState.isLoading,
                  isEnabled:
                      !authState.isLoading && !_isRateLimited,
                  onPressed: () {
                    if (_otpController.text.length == 6) {
                      _verifyOtp(_otpController.text);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter 6-digit OTP'),
                          backgroundColor: AppColors.warning,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  icon: Icons.verified_rounded,
                ),
              ),

              const SizedBox(height: AppDimensions.xl),

              // Change Number — uses _handleBack for cleanup
              FadeInUp(
                delay: const Duration(milliseconds: 700),
                child: TextButton.icon(
                  onPressed: authState.isLoading ? null : _handleBack,
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: Text(
                    AppStrings.changeNumber,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}