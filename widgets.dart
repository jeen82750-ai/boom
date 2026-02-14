import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:animate_do/animate_do.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'app.dart';
import 'models.dart';
import 'providers.dart';

// ═══════════════════════════════════════════════════════
// PAYMENT VALIDATORS (NEW - For Financial Input Safety)
// ═══════════════════════════════════════════════════════

class PaymentValidators {
  /// Validates UPI ID format (e.g., username@bankname)
  static String? validateUPI(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'UPI ID is required';
    }
    final trimmed = value.trim().toLowerCase();
    // UPI format: alphanumeric with dots/hyphens @ provider
    final upiRegex = RegExp(r'^[a-zA-Z0-9._-]+@[a-zA-Z]{2,}$');
    if (!upiRegex.hasMatch(trimmed)) {
      return 'Enter valid UPI ID (e.g., name@upi)';
    }
    return null;
  }

  /// Validates Email format
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    final trimmed = value.trim().toLowerCase();
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Enter valid email address';
    }
    return null;
  }

  /// Validates Phone number (10-12 digits)
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final digitsOnly = value.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < 10 || digitsOnly.length > 12) {
      return 'Enter valid phone number (10-12 digits)';
    }
    return null;
  }

  /// Validates Bank Account number (9-18 digits)
  static String? validateBankAccount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Account number is required';
    }
    final digitsOnly = value.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < 9 || digitsOnly.length > 18) {
      return 'Enter valid account number (9-18 digits)';
    }
    return null;
  }

  /// Validates IFSC Code (11 characters, first 4 alpha, 5th is 0)
  static String? validateIFSC(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'IFSC code is required';
    }
    final trimmed = value.trim().toUpperCase();
    final ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
    if (!ifscRegex.hasMatch(trimmed)) {
      return 'Enter valid IFSC code';
    }
    return null;
  }

  /// Generic required field validator
  static String? validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }
}

// ═══════════════════════════════════════════════════════
// GRADIENT BUTTON
// ═══════════════════════════════════════════════════════

class GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isEnabled;
  final double? width;
  final double height;
  final IconData? icon;
  final Widget? iconWidget;
  final LinearGradient? gradient;
  final double borderRadius;
  final EdgeInsets? padding;
  final double fontSize;

  const GradientButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isEnabled = true,
    this.width,
    this.height = AppDimensions.buttonHeight,
    this.icon,
    this.iconWidget,
    this.gradient,
    this.borderRadius = AppDimensions.radiusMd,
    this.padding,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = !isEnabled || isLoading || onPressed == null;

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: text,
      child: Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          gradient: isDisabled
              ? LinearGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.4),
                    AppColors.primaryDark.withOpacity(0.4),
                  ],
                )
              : (gradient ?? AppColors.buttonGradient),
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: isDisabled ? [] : [AppColors.buttonShadow],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isDisabled
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onPressed?.call();
                  },
            borderRadius: BorderRadius.circular(borderRadius),
            splashColor: Colors.white.withOpacity(0.2),
            highlightColor: Colors.white.withOpacity(0.1),
            child: Padding(
              padding: padding ??
                  const EdgeInsets.symmetric(horizontal: AppDimensions.base),
              child: Center(
                child: isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: AppColors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (iconWidget != null) ...[
                            iconWidget!,
                            const SizedBox(width: AppDimensions.sm),
                          ] else if (icon != null) ...[
                            Icon(
                              icon,
                              color: AppColors.white,
                              size: 22,
                            ),
                            const SizedBox(width: AppDimensions.sm),
                          ],
                          Flexible(
                            child: Text(
                              text,
                              style: GoogleFonts.poppins(
                                fontSize: fontSize,
                                fontWeight: FontWeight.w600,
                                color: AppColors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// COIN CHIP
// ═══════════════════════════════════════════════════════

class CoinChip extends ConsumerWidget {
  final double? coins;
  final bool tappable;
  final CoinChipSize size;

  const CoinChip({
    super.key,
    this.coins,
    this.tappable = true,
    this.size = CoinChipSize.medium,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balanceAsync = ref.watch(coinBalanceStreamProvider);
    final displayCoins = coins ??
        balanceAsync.when(
          data: (balance) => balance,
          loading: () => ref.read(authProvider).user?.coinBalance ?? 0.0,
          error: (_, __) => ref.read(authProvider).user?.coinBalance ?? 0.0,
        );

    return Semantics(
      label: 'Coin balance: ${CoinConverter.formatCoins(displayCoins)}',
      button: tappable,
      child: GestureDetector(
        onTap: tappable ? () => context.push('/wallet') : null,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: size == CoinChipSize.small ? 8 : 12,
            vertical: size == CoinChipSize.small ? 4 : 6,
          ),
          decoration: BoxDecoration(
            gradient: AppColors.coinChipGradient,
            borderRadius: BorderRadius.circular(AppDimensions.radiusRound),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.monetization_on_rounded,
                color: AppColors.gold,
                size: size == CoinChipSize.small ? 16 : 20,
              ),
              const SizedBox(width: 4),
              Text(
                CoinConverter.formatCoins(displayCoins),
                style: GoogleFonts.poppins(
                  color: AppColors.white,
                  fontSize: size == CoinChipSize.small ? 12 : 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum CoinChipSize { small, medium, large }

// ═══════════════════════════════════════════════════════
// CUSTOM APP BAR
// ═══════════════════════════════════════════════════════

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final bool showBack;
  final bool showCoinChip;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final bool useGradient;

  const CustomAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.showBack = false,
    this.showCoinChip = false,
    this.actions,
    this.backgroundColor,
    this.useGradient = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(AppDimensions.appBarHeight);

  @override
  Widget build(BuildContext context) {
    final effectiveActions = <Widget>[
      ...?actions,
      if (showCoinChip) ...[
        const CoinChip(),
        const SizedBox(width: AppDimensions.base),
      ],
    ];

    if (useGradient) {
      return Container(
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: AppBar(
          title: titleWidget ??
              (title != null
                  ? Text(
                      title!,
                      style: GoogleFonts.poppins(
                        color: AppColors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : null),
          leading: showBack
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_rounded,
                      color: AppColors.white),
                  onPressed: () => context.pop(),
                )
              : null,
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.white,
          elevation: 0,
          actions: effectiveActions,
        ),
      );
    }

    return AppBar(
      title: titleWidget ??
          (title != null
              ? Text(
                  title!,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                )
              : null),
      leading: showBack
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded),
              onPressed: () => context.pop(),
            )
          : null,
      backgroundColor: backgroundColor ?? AppColors.background,
      elevation: 0,
      actions: effectiveActions,
    );
  }
}

// ═══════════════════════════════════════════════════════
// APP BOTTOM NAVIGATION BAR (FIXED - Router Sync)
// ═══════════════════════════════════════════════════════

class AppBottomNav extends ConsumerWidget {
  const AppBottomNav({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ✅ FIX: Derive index from current route instead of separate provider
    final location = GoRouterState.of(context).matchedLocation;
    final currentIndex = _getIndexFromLocation(location);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: const Border(
          top: BorderSide(color: AppColors.navBorder, width: 1),
        ),
        boxShadow: [AppColors.navShadow],
      ),
      child: SafeArea(
        child: SizedBox(
          height: AppDimensions.bottomNavHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: AppStrings.home,
                index: 0,
                currentIndex: currentIndex,
                onTap: () => _onTap(context, 0),
              ),
              _NavItem(
                icon: Icons.local_offer_rounded,
                label: AppStrings.offers,
                index: 1,
                currentIndex: currentIndex,
                onTap: () => _onTap(context, 1),
              ),
              _NavItem(
                icon: Icons.people_rounded,
                label: AppStrings.refer,
                index: 2,
                currentIndex: currentIndex,
                onTap: () => _onTap(context, 2),
              ),
              _NavItem(
                icon: Icons.emoji_events_rounded,
                label: AppStrings.contest,
                index: 3,
                currentIndex: currentIndex,
                onTap: () => _onTap(context, 3),
              ),
              _NavItem(
                icon: Icons.settings_rounded,
                label: AppStrings.settings,
                index: 4,
                currentIndex: currentIndex,
                onTap: () => _onTap(context, 4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ✅ FIX: Get index from route location for proper sync
  int _getIndexFromLocation(String location) {
    if (location.startsWith('/offers')) return 1;
    if (location.startsWith('/refer')) return 2;
    if (location.startsWith('/contest')) return 3;
    if (location.startsWith('/settings')) return 4;
    return 0; // Default to home
  }

  void _onTap(BuildContext context, int index) {
    HapticFeedback.selectionClick();
    final routes = ['/home', '/offers', '/refer', '/contest', '/settings'];
    context.go(routes[index]);
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int currentIndex;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = index == currentIndex;

    // ✅ FIX: Added Semantics for accessibility
    return Semantics(
      label: '$label tab',
      button: true,
      selected: isActive,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 64,
          height: 56, // ✅ FIX: Ensure minimum touch target
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.primary.withOpacity(0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isActive
                      ? AppColors.iconActive
                      : AppColors.iconInactive,
                  size: 24,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: isActive
                      ? AppColors.iconActive
                      : AppColors.iconInactive,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// OFFER CARD (FIXED - Animation Duration Cap)
// ═══════════════════════════════════════════════════════

class OfferCard extends StatelessWidget {
  final OfferModel offer;
  final int index;
  final VoidCallback? onTap;

  const OfferCard({
    super.key,
    required this.offer,
    this.index = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FadeInUp(
      // ✅ FIX: Cap animation duration to prevent infinite growth
      duration: Duration(milliseconds: 400 + ((index % 10) * 80)),
      child: Semantics(
        label: '${offer.title} by ${offer.brandName}. Earn ${CoinConverter.formatCoins(offer.totalCoins)} coins',
        button: true,
        child: GestureDetector(
          onTap: onTap ?? () => context.push('/offer-detail/${offer.id}'),
          child: Container(
            margin: const EdgeInsets.only(bottom: AppDimensions.md),
            padding: AppDimensions.cardPadding,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: AppDimensions.borderRadiusLg,
              boxShadow: [AppColors.cardShadow],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Brand Logo
                _buildBrandLogo(),
                const SizedBox(width: AppDimensions.md),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Brand Name + New Badge
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              offer.brandName,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (offer.isNew) _buildNewBadge(),
                        ],
                      ),
                      const SizedBox(height: 2),

                      // Title
                      Text(
                        offer.title,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppDimensions.sm),

                      // CTA + Coin Reward
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: AppColors.buttonGradient,
                                borderRadius: BorderRadius.circular(
                                    AppDimensions.radiusSm),
                              ),
                              child: Text(
                                AppStrings.downloadAndEarn,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.white,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusSm),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.monetization_on_rounded,
                                  color: AppColors.primary,
                                  size: 16,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  CoinConverter.formatCoins(offer.totalCoins),
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.sm),

                      // Bottom Meta Row
                      Row(
                        children: [
                          _buildMetaTag(
                            Icons.access_time_rounded,
                            offer.timeEstimate,
                          ),
                          const SizedBox(width: AppDimensions.md),
                          _buildMetaTag(
                            offer.offerType == OfferType.oneStep
                                ? Icons.flash_on_rounded
                                : Icons.layers_rounded,
                            offer.offerType.label,
                          ),
                          const Spacer(),
                          Icon(
                            Icons.thumb_up_rounded,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${offer.rating}',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandLogo() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      ),
      child: offer.brandLogoUrl.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              child: CachedNetworkImage(
                imageUrl: offer.brandLogoUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => _buildLogoPlaceholder(),
                errorWidget: (_, __, ___) => _buildLogoPlaceholder(),
              ),
            )
          : _buildLogoPlaceholder(),
    );
  }

  Widget _buildLogoPlaceholder() {
    return Center(
      child: Text(
        offer.brandName.isNotEmpty ? offer.brandName[0].toUpperCase() : 'A',
        style: GoogleFonts.poppins(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildNewBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.badgeNew,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        AppStrings.newBadge,
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: AppColors.white,
        ),
      ),
    );
  }

  Widget _buildMetaTag(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textSecondary),
        const SizedBox(width: 3),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════
// CATEGORY CHIP
// ═══════════════════════════════════════════════════════

class CategoryChipWidget extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isNew;
  final VoidCallback onTap;

  const CategoryChipWidget({
    super.key,
    required this.label,
    required this.isSelected,
    this.isNew = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label category${isSelected ? ", selected" : ""}',
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: AppDimensions.sm),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected ? AppColors.buttonGradient : null,
            color: isSelected ? null : AppColors.white,
            borderRadius: BorderRadius.circular(AppDimensions.radiusRound),
            border: isSelected
                ? null
                : Border.all(color: AppColors.chipBorder, width: 1.5),
            boxShadow: isSelected ? [AppColors.softShadow] : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppColors.white : AppColors.primaryDark,
                ),
              ),
              if (isNew) ...[
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.white.withOpacity(0.3)
                        : AppColors.badgeNew,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    AppStrings.newBadge,
                    style: GoogleFonts.poppins(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// LOADING SHIMMER
// ═══════════════════════════════════════════════════════

class LoadingShimmer extends StatelessWidget {
  final ShimmerType type;

  const LoadingShimmer({
    super.key,
    this.type = ShimmerType.offerList,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase,
      highlightColor: AppColors.shimmerHighlight,
      child: _buildShimmerContent(),
    );
  }

  Widget _buildShimmerContent() {
    switch (type) {
      case ShimmerType.offerList:
        return ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: 5,
          itemBuilder: (_, __) => _buildOfferCardShimmer(),
        );
      case ShimmerType.banner:
        return Container(
          height: AppDimensions.bannerHeight,
          margin: AppDimensions.screenPadding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppDimensions.borderRadiusLg,
          ),
        );
      case ShimmerType.profile:
        return _buildProfileShimmer();
      case ShimmerType.transactions:
        return ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: 6,
          itemBuilder: (_, __) => _buildTransactionShimmer(),
        );
      case ShimmerType.categories:
        return SizedBox(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 5,
            itemBuilder: (_, __) => Container(
              width: 90,
              height: 36,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(AppDimensions.radiusRound),
              ),
            ),
          ),
        );
    }
  }

  Widget _buildOfferCardShimmer() {
    return Container(
      margin: const EdgeInsets.only(
        bottom: AppDimensions.md,
        left: AppDimensions.base,
        right: AppDimensions.base,
      ),
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppDimensions.borderRadiusLg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 80,
                  height: 12,
                  color: Colors.grey[300],
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  height: 14,
                  color: Colors.grey[300],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 60,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(width: 60, height: 10, color: Colors.grey[300]),
                    const SizedBox(width: 12),
                    Container(width: 70, height: 10, color: Colors.grey[300]),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileShimmer() {
    return Padding(
      padding: AppDimensions.screenPadding,
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 70,
            height: 70,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Container(width: 120, height: 16, color: Colors.white),
          const SizedBox(height: 6),
          Container(width: 180, height: 12, color: Colors.white),
          const SizedBox(height: 24),
          Row(
            children: List.generate(
              2,
              (_) => Expanded(
                child: Container(
                  height: 80,
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionShimmer() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey[300],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 140, height: 14, color: Colors.grey[300]),
                const SizedBox(height: 4),
                Container(width: 90, height: 10, color: Colors.grey[300]),
              ],
            ),
          ),
          Container(width: 50, height: 14, color: Colors.grey[300]),
        ],
      ),
    );
  }
}

enum ShimmerType {
  offerList,
  banner,
  profile,
  transactions,
  categories,
}

// ═══════════════════════════════════════════════════════
// EMPTY STATE WIDGET
// ═══════════════════════════════════════════════════════

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? buttonText;
  final VoidCallback? onButtonTap;

  const EmptyStateWidget({
    super.key,
    this.icon = Icons.inbox_rounded,
    required this.title,
    required this.subtitle,
    this.buttonText,
    this.onButtonTap,
  });

  @override
  Widget build(BuildContext context) {
    return FadeIn(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.xxxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 48,
                  color: AppColors.primary.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: AppDimensions.xl),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.sm),
              Text(
                subtitle,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              if (buttonText != null && onButtonTap != null) ...[
                const SizedBox(height: AppDimensions.xl),
                SizedBox(
                  width: 200,
                  child: GradientButton(
                    text: buttonText!,
                    onPressed: onButtonTap,
                    height: AppDimensions.buttonHeightSm,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// APP ERROR WIDGET
// ═══════════════════════════════════════════════════════

class AppErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const AppErrorWidget({
    super.key,
    this.message = AppStrings.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: AppColors.error.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            Text(
              message,
              style: GoogleFonts.poppins(
                fontSize: 15,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppDimensions.lg),
              SizedBox(
                width: 160,
                child: GradientButton(
                  text: AppStrings.retry,
                  onPressed: onRetry,
                  height: AppDimensions.buttonHeightSm,
                  icon: Icons.refresh_rounded,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// CONFIRM DIALOG (FIXED - Dismissible)
// ═══════════════════════════════════════════════════════

class ConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmText;
  final String cancelText;
  final IconData? icon;
  final Color? iconColor;
  final bool isDangerous;

  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmText = AppStrings.confirm,
    this.cancelText = AppStrings.cancel,
    this.icon,
    this.iconColor,
    this.isDangerous = false,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = AppStrings.confirm,
    String cancelText = AppStrings.cancel,
    IconData? icon,
    bool isDangerous = false,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true, // ✅ FIX: Allow dismiss by tapping outside
      builder: (_) => PopScope(
        canPop: true, // ✅ FIX: Allow back button to dismiss
        child: ConfirmDialog(
          title: title,
          message: message,
          confirmText: confirmText,
          cancelText: cancelText,
          icon: icon,
          isDangerous: isDangerous,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: (iconColor ?? AppColors.primary).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 30,
                  color: iconColor ?? AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.base),
            ],
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              message,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusMd),
                      ),
                    ),
                    child: Text(cancelText),
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: GradientButton(
                    text: confirmText,
                    height: 44,
                    onPressed: () => Navigator.of(context).pop(true),
                    gradient: isDangerous
                        ? const LinearGradient(
                            colors: [Color(0xFFE53935), Color(0xFFC62828)],
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// FILTER BOTTOM SHEET
// ═══════════════════════════════════════════════════════

class FilterBottomSheet extends ConsumerStatefulWidget {
  const FilterBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FilterBottomSheet(),
    );
  }

  @override
  ConsumerState<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  late OfferFilterState _filterState;

  @override
  void initState() {
    super.initState();
    _filterState = ref.read(offersProvider).filterState;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      padding: const EdgeInsets.all(AppDimensions.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.base),

          // Header
          Row(
            children: [
              Expanded(
                child: Text(
                  '${AppStrings.filter} (${_filterState.activeFilterCount} ${AppStrings.selected})',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.base),

          // Offer Type
          _buildSectionTitle(AppStrings.offerType),
          const SizedBox(height: AppDimensions.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: OfferType.values.map((type) {
              final isSelected = _filterState.selectedTypes.contains(type);
              return _FilterChip(
                label: type.label,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    final newTypes =
                        Set<OfferType>.from(_filterState.selectedTypes);
                    if (isSelected) {
                      newTypes.remove(type);
                    } else {
                      newTypes.add(type);
                    }
                    _filterState =
                        _filterState.copyWith(selectedTypes: newTypes);
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppDimensions.lg),

          // Offer Category
          _buildSectionTitle(AppStrings.offerCategory),
          const SizedBox(height: AppDimensions.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: OfferCategory.values
                .where((c) => c != OfferCategory.all)
                .map((category) {
              final isSelected =
                  _filterState.selectedCategories.contains(category);
              return _FilterChip(
                label: category.label,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    final newCategories = Set<OfferCategory>.from(
                        _filterState.selectedCategories);
                    if (isSelected) {
                      newCategories.remove(category);
                    } else {
                      newCategories.add(category);
                    }
                    _filterState = _filterState.copyWith(
                        selectedCategories: newCategories);
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppDimensions.lg),

          // Offer Feature
          _buildSectionTitle(AppStrings.offerFeature),
          const SizedBox(height: AppDimensions.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterChip(
                label: AppStrings.newBadge,
                isSelected: _filterState.showNewOnly,
                onTap: () {
                  setState(() {
                    _filterState = _filterState.copyWith(
                      showNewOnly: !_filterState.showNewOnly,
                    );
                  });
                },
              ),
              _FilterChip(
                label: AppStrings.needDeposit,
                isSelected: _filterState.showDepositRequired,
                onTap: () {
                  setState(() {
                    _filterState = _filterState.copyWith(
                      showDepositRequired: !_filterState.showDepositRequired,
                    );
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xl),

          // Actions
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _filterState = const OfferFilterState();
                    });
                  },
                  child: Text(
                    AppStrings.clearAll,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                flex: 2,
                child: GradientButton(
                  text: AppStrings.apply,
                  height: 44,
                  onPressed: () {
                    ref.read(offersProvider.notifier).applyFilters(_filterState);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
          SizedBox(
              height:
                  MediaQuery.of(context).padding.bottom + AppDimensions.base),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label filter${isSelected ? ", selected" : ""}',
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected ? AppColors.buttonGradient : null,
            color: isSelected ? null : AppColors.white,
            borderRadius: BorderRadius.circular(AppDimensions.radiusRound),
            border: isSelected
                ? null
                : Border.all(color: AppColors.chipBorder, width: 1.5),
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isSelected ? AppColors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// LANGUAGE PICKER DIALOG
// ═══════════════════════════════════════════════════════

class LanguagePickerDialog extends ConsumerStatefulWidget {
  const LanguagePickerDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const LanguagePickerDialog(),
    );
  }

  @override
  ConsumerState<LanguagePickerDialog> createState() =>
      _LanguagePickerDialogState();
}

class _LanguagePickerDialogState extends ConsumerState<LanguagePickerDialog> {
  late String _selectedCode;

  @override
  void initState() {
    super.initState();
    _selectedCode = ref.read(languageProvider).languageCode;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppStrings.chooseLanguage,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              AppStrings.languageSubtitle,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xl),

            // Language Grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.5,
              ),
              itemCount: LanguageOption.supportedLanguages.length,
              itemBuilder: (context, index) {
                final lang = LanguageOption.supportedLanguages[index];
                final isSelected = _selectedCode == lang.code;

                return Semantics(
                  label: '${lang.nativeName} language${isSelected ? ", selected" : ""}',
                  button: true,
                  selected: isSelected,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCode = lang.code);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        gradient: isSelected ? AppColors.buttonGradient : null,
                        color: isSelected ? null : AppColors.white,
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusMd),
                        border: isSelected
                            ? null
                            : Border.all(
                                color: AppColors.chipBorder, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          lang.nativeName,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppColors.white
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppDimensions.xl),

            // Apply Button
            GradientButton(
              text: AppStrings.applySave,
              height: 44,
              onPressed: () {
                ref
                    .read(languageProvider.notifier)
                    .changeLanguage(_selectedCode);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// BANNER CAROUSEL (FIXED - Uses Firestore + Mounted Check)
// ═══════════════════════════════════════════════════════

class BannerCarousel extends ConsumerStatefulWidget {
  const BannerCarousel({super.key});

  @override
  ConsumerState<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends ConsumerState<BannerCarousel> {
  late PageController _pageController;
  int _currentPage = 0;
  Timer? _autoScrollTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
  }

  void _startAutoScroll(int bannerCount) {
    _autoScrollTimer?.cancel();
    if (bannerCount <= 1) return;

    _autoScrollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      // ✅ FIX: Critical mounted check to prevent crash
      if (!mounted) return;
      if (_pageController.hasClients) {
        final nextPage = (_currentPage + 1) % bannerCount;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: Use Firestore banners instead of hardcoded data
    final bannersAsync = ref.watch(bannersProvider);

    return bannersAsync.when(
      loading: () => const LoadingShimmer(type: ShimmerType.banner),
      error: (_, __) => const SizedBox.shrink(),
      data: (banners) {
        if (banners.isEmpty) {
          return const SizedBox.shrink();
        }

        // Start auto-scroll when data loads
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _startAutoScroll(banners.length);
          }
        });

        return Column(
          children: [
            SizedBox(
              height: AppDimensions.bannerHeight,
              child: PageView.builder(
                controller: _pageController,
                itemCount: banners.length,
                onPageChanged: (index) {
                  if (mounted) {
                    setState(() => _currentPage = index);
                  }
                },
                itemBuilder: (context, index) {
                  final banner = banners[index];
                  return _buildBannerItem(banner);
                },
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            // Dot Indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                banners.length,
                (index) => Semantics(
                  label: 'Banner ${index + 1} of ${banners.length}${_currentPage == index ? ", current" : ""}',
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _currentPage == index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentPage == index
                          ? AppColors.primary
                          : AppColors.primary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBannerItem(BannerModel banner) {
    // Parse gradient colors from banner model
    Color startColor;
    Color endColor;
    
    try {
      startColor = Color(
          int.parse(banner.gradientStart.replaceFirst('#', '0xFF')));
      endColor =
          Color(int.parse(banner.gradientEnd.replaceFirst('#', '0xFF')));
    } catch (_) {
      // Fallback colors if parsing fails
      startColor = AppColors.primary;
      endColor = AppColors.primaryDark;
    }

    return Semantics(
      label: '${banner.title}. ${banner.subtitle}',
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [startColor, endColor],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: AppDimensions.borderRadiusLg,
          boxShadow: [
            BoxShadow(
              color: startColor.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Background Pattern
            Positioned(
              right: -20,
              bottom: -20,
              child: Icon(
                _getBannerIcon(banner.type),
                size: 120,
                color: Colors.white.withOpacity(0.1),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(AppDimensions.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _getBannerIcon(banner.type),
                      color: AppColors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Text(
                    banner.title,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    banner.subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getBannerIcon(String type) {
    switch (type.toLowerCase()) {
      case 'welcome':
        return Icons.card_giftcard_rounded;
      case 'referral':
        return Icons.people_rounded;
      case 'offers':
        return Icons.local_offer_rounded;
      case 'contest':
        return Icons.emoji_events_rounded;
      case 'reward':
        return Icons.monetization_on_rounded;
      default:
        return Icons.campaign_rounded;
    }
  }
}

// ═══════════════════════════════════════════════════════
// STAT CARD (Profile Statistics)
// ═══════════════════════════════════════════════════════

class StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color? iconColor;

  const StatCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.base),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppDimensions.borderRadiusLg,
          boxShadow: [AppColors.cardShadow],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: (iconColor ?? AppColors.primary).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: iconColor ?? AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// SETTINGS TILE
// ═══════════════════════════════════════════════════════

class SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  const SettingsTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label setting',
      button: true,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: AppDimensions.borderRadiusLg,
            boxShadow: [AppColors.cardShadow],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (iconColor ?? AppColors.primary).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: iconColor ?? AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// OFFLINE BAR
// ═══════════════════════════════════════════════════════

class OfflineBar extends ConsumerWidget {
  const OfflineBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isConnected = ref.watch(isConnectedProvider);

    if (isConnected) return const SizedBox.shrink();

    return Semantics(
      label: 'No internet connection',
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          vertical: AppDimensions.sm,
          horizontal: AppDimensions.base,
        ),
        color: AppColors.error,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              color: AppColors.white,
              size: 16,
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              AppStrings.noInternet,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// TRANSACTION LIST ITEM
// ═══════════════════════════════════════════════════════

class TransactionListItem extends StatelessWidget {
  final WalletTransaction transaction;

  const TransactionListItem({
    super.key,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${transaction.description}. ${transaction.formattedAmount}. ${timeago.format(transaction.createdAt)}',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.base,
          vertical: AppDimensions.md,
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: transaction.category.color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                transaction.category.icon,
                color: transaction.category.color,
                size: 20,
              ),
            ),
            const SizedBox(width: AppDimensions.md),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.description,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeago.format(transaction.createdAt),
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textLight,
                    ),
                  ),
                ],
              ),
            ),

            // Amount
            Text(
              transaction.formattedAmount,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: transaction.isCredit
                    ? AppColors.creditGreen
                    : AppColors.debitRed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// WITHDRAWAL LIST ITEM
// ═══════════════════════════════════════════════════════

class WithdrawalListItem extends StatelessWidget {
  final WithdrawalModel withdrawal;

  const WithdrawalListItem({
    super.key,
    required this.withdrawal,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${withdrawal.formattedInr} via ${withdrawal.method.label}. Status: ${withdrawal.status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.base,
          vertical: AppDimensions.md,
        ),
        child: Row(
          children: [
            // Method Icon
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                withdrawal.method.icon,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: AppDimensions.md),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${withdrawal.formattedInr} via ${withdrawal.method.label}',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        withdrawal.maskedDestination,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textLight,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        timeago.format(withdrawal.createdAt),
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Status Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: withdrawal.status.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    withdrawal.status.icon,
                    size: 12,
                    color: withdrawal.status.color,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    withdrawal.status.label,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: withdrawal.status.color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// CONTEST CARD
// ═══════════════════════════════════════════════════════

class ContestCard extends StatelessWidget {
  final ContestModel contest;
  final VoidCallback? onJoin;
  final bool isJoining;

  const ContestCard({
    super.key,
    required this.contest,
    this.onJoin,
    this.isJoining = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${contest.title}. ${contest.entryType == ContestEntryType.free ? "Free entry" : "${contest.entryCost.toStringAsFixed(0)} coins entry"}. Max reward ${CoinConverter.formatCoins(contest.maxReward)}',
      child: Container(
        margin: const EdgeInsets.only(bottom: AppDimensions.md),
        padding: AppDimensions.cardPadding,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppDimensions.borderRadiusLg,
          boxShadow: [AppColors.cardShadow],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title + Participants
            Row(
              children: [
                Expanded(
                  child: Text(
                    contest.title,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${contest.registeredCount} ${AppStrings.participants}',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
            if (contest.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                contest.description,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: AppDimensions.md),

            // Entry + Max Reward + Timer
            Row(
              children: [
                // Entry
                _buildInfoChip(
                  label: 'Entry',
                  value: contest.entryType == ContestEntryType.free
                      ? AppStrings.free
                      : '${contest.entryCost.toStringAsFixed(0)} coins',
                  color: contest.entryType == ContestEntryType.free
                      ? AppColors.success
                      : AppColors.warning,
                ),
                const SizedBox(width: AppDimensions.sm),

                // Max Reward
                _buildInfoChip(
                  label: AppStrings.maxReward,
                  value: CoinConverter.formatCoins(contest.maxReward),
                  color: AppColors.gold,
                ),
                const Spacer(),

                // Timer
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_rounded,
                        size: 14,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        contest.formattedTimeRemaining,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),

            // Join Button
            if (!contest.hasJoined)
              GradientButton(
                text: AppStrings.joinNow,
                height: 40,
                isLoading: isJoining,
                onPressed: onJoin,
                icon: Icons.emoji_events_rounded,
              )
            else
              Container(
                width: double.infinity,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Joined',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            color: AppColors.textLight,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════
// NOTIFICATION LIST ITEM (FIXED - Accessibility)
// ═══════════════════════════════════════════════════════

class NotificationListItem extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback? onTap;

  const NotificationListItem({
    super.key,
    required this.notification,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${notification.isRead ? "" : "Unread. "}${notification.title}. ${notification.body}. ${timeago.format(notification.createdAt)}',
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.base,
            vertical: AppDimensions.md,
          ),
          decoration: BoxDecoration(
            color: notification.isRead
                ? Colors.transparent
                : AppColors.accent.withOpacity(0.3),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: notification.type.color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  notification.type.icon,
                  color: notification.type.color,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppDimensions.md),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: notification.isRead
                            ? FontWeight.w500
                            : FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.body,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      timeago.format(notification.createdAt),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppColors.textLight,
                      ),
                    ),
                  ],
                ),
              ),

              // ✅ FIX: Unread dot with Semantics (already covered by parent label)
              if (!notification.isRead)
                ExcludeSemantics(
                  child: Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 6),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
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

// ═══════════════════════════════════════════════════════
// USER OFFER CARD (My Offers)
// ═══════════════════════════════════════════════════════

class UserOfferCard extends StatelessWidget {
  final UserOffer userOffer;

  const UserOfferCard({
    super.key,
    required this.userOffer,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${userOffer.offerTitle} by ${userOffer.brandName}. Status: ${userOffer.status.label}. Earned ${CoinConverter.formatCoins(userOffer.coinsEarned)} of ${CoinConverter.formatCoins(userOffer.totalCoins)} coins',
      child: Container(
        margin: const EdgeInsets.only(bottom: AppDimensions.md),
        padding: AppDimensions.cardPadding,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppDimensions.borderRadiusLg,
          boxShadow: [AppColors.cardShadow],
        ),
        child: Row(
          children: [
            // Brand Logo
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: userOffer.brandLogoUrl.isNotEmpty
                  ? ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusMd),
                      child: CachedNetworkImage(
                        imageUrl: userOffer.brandLogoUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => _buildPlaceholder(),
                      ),
                    )
                  : _buildPlaceholder(),
            ),
            const SizedBox(width: AppDimensions.md),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userOffer.offerTitle,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    userOffer.brandName,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Progress or Status
                  if (userOffer.status == OfferStatus.started ||
                      userOffer.status == OfferStatus.pendingVerification)
                    Column(
                      children: [
                        Semantics(
                          label: '${(userOffer.progress * 100).toInt()} percent complete',
                          child: LinearProgressIndicator(
                            value: userOffer.progress,
                            backgroundColor: AppColors.divider,
                            color: AppColors.primary,
                            minHeight: 4,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),

                  Row(
                    children: [
                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: userOffer.status.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              userOffer.status.icon,
                              size: 12,
                              color: userOffer.status.color,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              userOffer.status.label,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: userOffer.status.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Coins
                      Row(
                        children: [
                          const Icon(
                            Icons.monetization_on_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${CoinConverter.formatCoins(userOffer.coinsEarned)} / ${CoinConverter.formatCoins(userOffer.totalCoins)}',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Text(
        userOffer.brandName.isNotEmpty
            ? userOffer.brandName[0].toUpperCase()
            : 'A',
        style: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// REDEEM TILE
// ═══════════════════════════════════════════════════════

class RedeemTile extends StatelessWidget {
  final RedeemOption option;
  final VoidCallback onTap;
  final bool isEnabled;

  const RedeemTile({
    super.key,
    required this.option,
    required this.onTap,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Redeem ${option.formattedAmount} for ${option.coinsRequired.toStringAsFixed(0)} coins${isEnabled ? "" : ", not available"}',
      button: true,
      enabled: isEnabled,
      child: GestureDetector(
        onTap: isEnabled
            ? () {
                HapticFeedback.lightImpact();
                onTap();
              }
            : null,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: AppDimensions.borderRadiusLg,
            boxShadow: [AppColors.cardShadow],
            border: Border.all(
              color: isEnabled ? AppColors.chipBorder : AppColors.divider,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                option.formattedAmount,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: isEnabled
                      ? AppColors.textPrimary
                      : AppColors.textLight,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  gradient: isEnabled ? AppColors.buttonGradient : null,
                  color: isEnabled ? null : AppColors.divider,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.monetization_on_rounded,
                      size: 14,
                      color:
                          isEnabled ? AppColors.white : AppColors.textLight,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      option.coinsRequired.toStringAsFixed(0),
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            isEnabled ? AppColors.white : AppColors.textLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// REFERRAL STEP CARD
// ═══════════════════════════════════════════════════════

class ReferralStepCard extends StatelessWidget {
  final int stepNumber;
  final String text;
  final IconData icon;
  final bool isLast;

  const ReferralStepCard({
    super.key,
    required this.stepNumber,
    required this.text,
    required this.icon,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $stepNumber: $text',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step number + connector
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: AppColors.buttonGradient,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$stepNumber',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 30,
                  color: AppColors.primary.withOpacity(0.3),
                ),
            ],
          ),
          const SizedBox(width: AppDimensions.md),

          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: isLast ? 0 : AppDimensions.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Text(
                      text,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// INPUT DIALOG (FIXED - Validator Required)
// ═══════════════════════════════════════════════════════

class InputDialog extends StatefulWidget {
  final String title;
  final String hint;
  final String? initialValue;
  final TextInputType keyboardType;
  final String? Function(String?) validator; // ✅ FIX: Now REQUIRED

  const InputDialog({
    super.key,
    required this.title,
    required this.hint,
    this.initialValue,
    this.keyboardType = TextInputType.text,
    required this.validator, // ✅ FIX: Now REQUIRED
  });

  /// Show input dialog with REQUIRED validator
  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String hint,
    String? initialValue,
    TextInputType keyboardType = TextInputType.text,
    required String? Function(String?) validator, // ✅ FIX: Now REQUIRED
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => InputDialog(
        title: title,
        hint: hint,
        initialValue: initialValue,
        keyboardType: keyboardType,
        validator: validator,
      ),
    );
  }

  @override
  State<InputDialog> createState() => _InputDialogState();
}

class _InputDialogState extends State<InputDialog> {
  late TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xl),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.title,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppDimensions.base),
              TextFormField(
                controller: _controller,
                keyboardType: widget.keyboardType,
                autofocus: true,
                validator: widget.validator, // ✅ FIX: Direct use, no null fallback
                decoration: InputDecoration(
                  hintText: widget.hint,
                ),
              ),
              const SizedBox(height: AppDimensions.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      child: const Text(AppStrings.cancel),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: GradientButton(
                      text: AppStrings.confirm,
                      height: 44,
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          Navigator.pop(context, _controller.text.trim());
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
  }
}

// ═══════════════════════════════════════════════════════
// SORT DROPDOWN
// ═══════════════════════════════════════════════════════

class SortDropdown extends ConsumerWidget {
  const SortDropdown({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentSort = ref.watch(sortSelectionProvider);

    return Semantics(
      label: 'Sort options. Current: $currentSort',
      button: true,
      child: PopupMenuButton<String>(
        onSelected: (value) {
          ref.read(sortSelectionProvider.notifier).state = value;
          ref.read(offersProvider.notifier).setSortBy(value);
        },
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        ),
        color: AppColors.white,
        offset: const Offset(0, 40),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            border: Border.all(color: AppColors.chipBorder, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.sort_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                AppStrings.sortBy,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        itemBuilder: (_) => [
          _buildSortItem('newest', AppStrings.newest, currentSort),
          _buildSortItem('highest_reward', AppStrings.highestReward, currentSort),
          _buildSortItem('fastest', AppStrings.fastest, currentSort),
        ],
      ),
    );
  }

  PopupMenuItem<String> _buildSortItem(
    String value,
    String label,
    String current,
  ) {
    final isSelected = current == value;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          if (isSelected)
            const Icon(Icons.check_rounded, size: 18, color: AppColors.primary)
          else
            const SizedBox(width: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}