import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app.dart';
import 'models.dart';
import 'providers.dart';
import 'services.dart';
import 'widgets.dart';

// ═══════════════════════════════════════════════════════
// MAIN SHELL SCREEN (Bottom Navigation Host)
// (FIXED — Safe null handling, stream cleanup)
// ═══════════════════════════════════════════════════════

class MainShellScreen extends ConsumerStatefulWidget {
  final Widget child;

  const MainShellScreen({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final authState = ref.read(authProvider);
    // ✅ FIX #4: Safe null handling — no force unwrap
    final user = authState.user;

    if (authState.isAuthenticated && user != null) {
      // Start listening to real-time user updates
      ref.read(userProfileProvider.notifier).listenToUser(user.id);

      // Fetch offers
      ref.read(offersProvider.notifier).fetchOffers();

      // Fetch notifications for badge count
      ref.read(notificationProvider.notifier).fetchNotifications();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Offline Bar
          const OfflineBar(),

          // Content
          Expanded(child: widget.child),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(),
    );
  }
}

// ═══════════════════════════════════════════════════════
// HOME SCREEN
// (FIXED — Relative scroll threshold)
// ═══════════════════════════════════════════════════════

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView('home');

    // Infinite scroll listener
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    // ✅ FIX #10: Use relative threshold instead of fixed 200px
    final position = _scrollController.position;
    final threshold = MediaQuery.of(context).size.height * 0.3;

    if (position.pixels >= position.maxScrollExtent - threshold) {
      ref.read(offersProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await ref.read(offersProvider.notifier).fetchOffers(refresh: true);
    ref.read(notificationProvider.notifier).fetchNotifications();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final authState = ref.watch(authProvider);
    final offersState = ref.watch(offersProvider);
    final notificationState = ref.watch(notificationProvider);
    final user = authState.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppColors.primary,
          backgroundColor: AppColors.white,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // ─── APP BAR ───
              SliverToBoxAdapter(
                child: _buildAppBar(user, notificationState.unreadCount),
              ),

              // ─── BANNER CAROUSEL ───
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: AppDimensions.base),
                  child: BannerCarousel(),
                ),
              ),

              // ─── CATEGORIES ───
              SliverToBoxAdapter(
                child: _buildCategories(offersState),
              ),

              // ─── SORT + FILTER ROW ───
              SliverToBoxAdapter(
                child: _buildSortFilterRow(offersState),
              ),

              // ─── OFFERS LIST ───
              if (offersState.isLoading && offersState.offers.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(top: AppDimensions.base),
                    child: LoadingShimmer(type: ShimmerType.offerList),
                  ),
                )
              else if (offersState.error != null &&
                  offersState.offers.isEmpty)
                SliverFillRemaining(
                  child: AppErrorWidget(
                    message: offersState.error!,
                    onRetry: () => ref
                        .read(offersProvider.notifier)
                        .fetchOffers(refresh: true),
                  ),
                )
              else if (offersState.filteredOffers.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateWidget(
                    icon: Icons.search_off_rounded,
                    title: AppStrings.noOffersFound,
                    subtitle: AppStrings.comeBackLater,
                    buttonText: AppStrings.clearAll,
                    onButtonTap: offersState.filterState.hasFilters
                        ? () =>
                            ref.read(offersProvider.notifier).clearFilters()
                        : null,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.base,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index < offersState.filteredOffers.length) {
                          return OfferCard(
                            offer: offersState.filteredOffers[index],
                            index: index,
                          );
                        }

                        // Loading more indicator
                        if (offersState.isLoadingMore) {
                          return const Padding(
                            padding: EdgeInsets.all(AppDimensions.xl),
                            child: Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          );
                        }

                        return const SizedBox.shrink();
                      },
                      childCount: offersState.filteredOffers.length +
                          (offersState.isLoadingMore ? 1 : 0),
                    ),
                  ),
                ),

              // Bottom padding
              const SliverToBoxAdapter(
                child: SizedBox(height: AppDimensions.xxl),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── APP BAR ───
  Widget _buildAppBar(UserModel? user, int unreadCount) {
    return FadeInDown(
      duration: const Duration(milliseconds: 500),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.base,
          AppDimensions.md,
          AppDimensions.base,
          0,
        ),
        child: Row(
          children: [
            // Greeting
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${AppStrings.hello}, 👋',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    // ✅ FIX #3: Use AppStrings constant
                    user?.displayName ?? AppStrings.defaultUserName,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Notification Bell
            Semantics(
              label: unreadCount > 0
                  ? 'Notifications, $unreadCount unread'
                  : 'Notifications',
              button: true,
              child: GestureDetector(
                onTap: () => context.push('/notifications'),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                    boxShadow: [AppColors.softShadow],
                  ),
                  child: Stack(
                    children: [
                      const Center(
                        child: Icon(
                          Icons.notifications_rounded,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: const BoxDecoration(
                              color: AppColors.badgeNew,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                unreadCount > 9 ? '9+' : '$unreadCount',
                                style: GoogleFonts.poppins(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(width: AppDimensions.sm),

            // Coin Chip
            const CoinChip(),
          ],
        ),
      ),
    );
  }

  // ─── CATEGORIES ───
  Widget _buildCategories(OffersState offersState) {
    return FadeInUp(
      delay: const Duration(milliseconds: 200),
      duration: const Duration(milliseconds: 500),
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppDimensions.lg,
          bottom: AppDimensions.md,
        ),
        child: SizedBox(
          height: AppDimensions.chipHeight + 4,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.base,
            ),
            itemCount: CategoryChipData.defaultCategories.length,
            itemBuilder: (context, index) {
              final chip = CategoryChipData.defaultCategories[index];
              final isSelected =
                  offersState.selectedCategory == chip.category;

              return CategoryChipWidget(
                label: chip.label,
                isSelected: isSelected,
                isNew: chip.isNew,
                onTap: () {
                  ref
                      .read(offersProvider.notifier)
                      .setCategory(chip.category);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  // ─── SORT + FILTER ROW ───
  Widget _buildSortFilterRow(OffersState offersState) {
    return FadeInUp(
      delay: const Duration(milliseconds: 300),
      duration: const Duration(milliseconds: 400),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.base,
          vertical: AppDimensions.sm,
        ),
        child: Row(
          children: [
            // Results count
            Expanded(
              child: Text(
                // ✅ FIX #3: Use AppStrings
                '${offersState.filteredOffers.length} ${AppStrings.offersFound}',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            // Sort Button
            const SortDropdown(),

            const SizedBox(width: AppDimensions.sm),

            // Filter Button
            Semantics(
              label: offersState.filterState.hasFilters
                  ? 'Filter, ${offersState.filterState.activeFilterCount} active'
                  : 'Filter offers',
              button: true,
              child: GestureDetector(
                onTap: () => FilterBottomSheet.show(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: offersState.filterState.hasFilters
                        ? AppColors.primary
                        : AppColors.white,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusSm),
                    border: Border.all(
                      color: offersState.filterState.hasFilters
                          ? AppColors.primary
                          : AppColors.chipBorder,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: offersState.filterState.hasFilters
                            ? AppColors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        offersState.filterState.hasFilters
                            ? '${AppStrings.filter} (${offersState.filterState.activeFilterCount})'
                            : AppStrings.filter,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: offersState.filterState.hasFilters
                              ? AppColors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// OFFER DETAIL SCREEN
// (FIXED — URL security, Play Store block, proper logging,
//          capped animation delays, hardcoded strings)
// ═══════════════════════════════════════════════════════

class OfferDetailScreen extends ConsumerStatefulWidget {
  final String offerId;

  const OfferDetailScreen({
    super.key,
    required this.offerId,
  });

  @override
  ConsumerState<OfferDetailScreen> createState() =>
      _OfferDetailScreenState();
}

class _OfferDetailScreenState extends ConsumerState<OfferDetailScreen> {
  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView('offer_detail');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(offerDetailProvider.notifier).loadOffer(widget.offerId);
    });
  }

  // ✅ FIX #1: Secure URL launching with validation
  Future<void> _launchUrl(String url) async {
    try {
      final uri = Uri.parse(url);

      // SECURITY: Only allow HTTPS URLs
      if (uri.scheme != 'https') {
        AnalyticsService.logEvent('security_blocked_non_https_url', {
          'attempted_scheme': uri.scheme,
        });
        _showError(AppStrings.invalidLink);
        return;
      }

      // SECURITY: Block known dangerous patterns
      if (_hasSuspiciousPatterns(url)) {
        AnalyticsService.logEvent('security_suspicious_url_blocked');
        _showError(AppStrings.invalidLink);
        return;
      }

      // ✅ FIX #2: Block Play Store links (incentivized install policy)
      if (_isPlayStoreLink(url)) {
        AnalyticsService.logEvent('blocked_playstore_incentive_attempt');
        _showError(AppStrings.offerUnavailable);
        return;
      }

      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        if (mounted) {
          _showError(AppStrings.couldNotOpenLink);
        }
      }
    } catch (e, stackTrace) {
      // ✅ FIX #8: Proper error logging instead of debugPrint
      AnalyticsService.logError('url_launch_failed', e, stackTrace);
      if (mounted) {
        _showError(AppStrings.couldNotOpenLink);
      }
    }
  }

  /// ✅ FIX #2: Check if URL points to Play Store (incentivized installs blocked)
  bool _isPlayStoreLink(String url) {
    final lowerUrl = url.toLowerCase();
    return lowerUrl.contains('play.google.com') ||
        lowerUrl.contains('market://') ||
        lowerUrl.contains('play.app.goo.gl');
  }

  /// ✅ FIX #1: Check for suspicious URL patterns
  bool _hasSuspiciousPatterns(String url) {
    final lowerUrl = url.toLowerCase();
    const suspiciousPatterns = [
      'javascript:',
      'data:',
      'vbscript:',
      '%3cscript',
      '<script',
      'file://',
    ];
    return suspiciousPatterns.any((p) => lowerUrl.contains(p));
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleStartTask() async {
    final offerState = ref.read(offerDetailProvider);
    final offer = offerState.offer;
    if (offer == null) return;

    // ✅ FIX #2: Block if offer leads to Play Store install
    if (offer.externalUrl.isNotEmpty && _isPlayStoreLink(offer.externalUrl)) {
      AnalyticsService.logEvent('blocked_playstore_incentive_attempt', {
        'offer_id': offer.id,
      });
      _showError(AppStrings.offerUnavailable);
      return;
    }

    // Show confirmation
    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.startTask,
      message: AppStrings.startTaskConfirmation,
      confirmText: AppStrings.startTask,
      icon: Icons.rocket_launch_rounded,
    );

    if (confirmed != true) return;

    // Start the offer
    final success =
        await ref.read(offerDetailProvider.notifier).startOffer();

    if (success && offer.externalUrl.isNotEmpty) {
      await _launchUrl(offer.externalUrl);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: AppColors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  // ✅ FIX #3: Use AppStrings
                  child: Text(
                    AppStrings.taskStartedSuccess,
                    style: GoogleFonts.poppins(),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailState = ref.watch(offerDetailProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: detailState.isLoading
          ? const _OfferDetailShimmer()
          : detailState.error != null
              ? Scaffold(
                  appBar: AppBar(
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_rounded),
                      onPressed: () => context.pop(),
                    ),
                  ),
                  body: AppErrorWidget(
                    message: detailState.error!,
                    onRetry: () => ref
                        .read(offerDetailProvider.notifier)
                        .loadOffer(widget.offerId),
                  ),
                )
              : detailState.offer != null
                  ? _buildContent(detailState.offer!)
                  : const SizedBox.shrink(),
      bottomNavigationBar: detailState.offer != null
          ? _buildStickyButton(detailState)
          : null,
    );
  }

  Widget _buildContent(OfferModel offer) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ─── APP BAR ───
        SliverAppBar(
          pinned: true,
          floating: false,
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          leading: IconButton(
            icon: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
                boxShadow: [AppColors.softShadow],
              ),
              child: const Icon(
                Icons.arrow_back_ios_rounded,
                size: 18,
                color: AppColors.textPrimary,
              ),
            ),
            onPressed: () => context.pop(),
          ),
          title: Row(
            children: [
              // Brand Logo
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Center(
                  child: Text(
                    offer.brandName.isNotEmpty
                        ? offer.brandName[0].toUpperCase()
                        : 'A',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text(
                  offer.brandName,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: const [
            CoinChip(),
            SizedBox(width: AppDimensions.base),
          ],
        ),

        // ─── DETAILS CARD ───
        SliverToBoxAdapter(
          child: FadeInUp(
            duration: const Duration(milliseconds: 400),
            child: Container(
              margin: const EdgeInsets.all(AppDimensions.base),
              padding: const EdgeInsets.all(AppDimensions.lg),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: AppDimensions.borderRadiusLg,
                boxShadow: [AppColors.cardShadow],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Offer Title
                  Text(
                    offer.title,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: AppDimensions.sm),

                  // Description
                  Text(
                    offer.description,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: AppDimensions.base),

                  // Total Reward
                  Container(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    decoration: BoxDecoration(
                      gradient: AppColors.cardGradient,
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusMd),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: AppColors.buttonGradient,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.monetization_on_rounded,
                            color: AppColors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.totalReward,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${offer.totalCoins.toStringAsFixed(0)} ${AppStrings.coins}',
                              style: GoogleFonts.poppins(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppDimensions.base),

                  // Tags
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildTag(
                        Icons.access_time_rounded,
                        offer.timeEstimate,
                        AppColors.processingBlue,
                      ),
                      _buildTag(
                        offer.offerType == OfferType.oneStep
                            ? Icons.flash_on_rounded
                            : Icons.layers_rounded,
                        offer.offerType.label,
                        AppColors.primary,
                      ),
                      _buildTag(
                        Icons.thumb_up_rounded,
                        '${offer.rating} ${AppStrings.likes}',
                        AppColors.success,
                      ),
                      if (offer.requiresDeposit)
                        _buildTag(
                          Icons.account_balance_wallet_rounded,
                          AppStrings.needDeposit,
                          AppColors.warning,
                        ),
                      if (offer.isNew)
                        _buildTag(
                          Icons.fiber_new_rounded,
                          AppStrings.newBadge,
                          AppColors.badgeNew,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        // ─── TASKS SECTION HEADER ───
        SliverToBoxAdapter(
          child: FadeInUp(
            delay: const Duration(milliseconds: 200),
            duration: const Duration(milliseconds: 400),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.base,
                vertical: AppDimensions.sm,
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusSm),
                    ),
                    child: const Icon(
                      Icons.format_list_numbered_rounded,
                      color: AppColors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    '${AppStrings.tasks} (${offer.tasks.length})',
                    style: GoogleFonts.poppins(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ─── TASK CARDS ───
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.base,
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index < offer.tasks.length) {
                  return FadeInUp(
                    // ✅ FIX #9: Cap animation delays at 500ms max
                    delay: Duration(
                      milliseconds: min(300 + (index * 50), 500),
                    ),
                    duration: const Duration(milliseconds: 300),
                    child: _buildTaskCard(offer.tasks[index]),
                  );
                }
                return null;
              },
              childCount: offer.tasks.length,
            ),
          ),
        ),

        // ─── REGISTRATION NOTE ───
        SliverToBoxAdapter(
          child: FadeInUp(
            delay: const Duration(milliseconds: 500),
            duration: const Duration(milliseconds: 400),
            child: Container(
              margin: const EdgeInsets.all(AppDimensions.base),
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.08),
                borderRadius:
                    BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(
                  color: AppColors.warning.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Text(
                      AppStrings.registrationNote,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Bottom spacing for sticky button
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.xxxxl),
        ),
      ],
    );
  }

  Widget _buildTag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(OfferTask task) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppDimensions.borderRadiusLg,
        boxShadow: [AppColors.cardShadow],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          initiallyExpanded: task.taskNumber == 1,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.base,
            vertical: AppDimensions.xs,
          ),
          childrenPadding: const EdgeInsets.only(
            left: AppDimensions.base,
            right: AppDimensions.base,
            bottom: AppDimensions.base,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusLg,
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusLg,
          ),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppColors.buttonGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${task.taskNumber}',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  task.title,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (task.isNew)
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.badgeNew,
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
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.monetization_on_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 3),
                Text(
                  '+${task.coinReward.toStringAsFixed(0)} ${AppStrings.coins}',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                if (task.isRequired) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      // ✅ FIX #3: Use AppStrings
                      AppStrings.required,
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          children: [
            // Description
            if (task.description.isNotEmpty) ...[
              Text(
                task.description,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppDimensions.md),
            ],

            // Instructions
            if (task.instructions.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppDimensions.md),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      // ✅ FIX #3: Use AppStrings
                      AppStrings.stepsToComplete,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    ...task.instructions.asMap().entries.map(
                      (entry) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppDimensions.sm,
                          ),
                          child: Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '${entry.key + 1}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppDimensions.sm),
                              Expanded(
                                child: Text(
                                  entry.value,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── STICKY BOTTOM BUTTON ───
  Widget _buildStickyButton(OfferDetailState detailState) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.base,
        AppDimensions.md,
        AppDimensions.base,
        MediaQuery.of(context).padding.bottom + AppDimensions.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadowColor,
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: GradientButton(
        text: detailState.hasStarted
            ? AppStrings.taskStarted
            : AppStrings.startTask,
        isLoading: detailState.isStarting,
        isEnabled: !detailState.hasStarted && !detailState.isStarting,
        onPressed: detailState.hasStarted ? null : _handleStartTask,
        icon: detailState.hasStarted
            ? Icons.check_circle_rounded
            : Icons.rocket_launch_rounded,
        gradient: detailState.hasStarted
            ? const LinearGradient(
                colors: [Color(0xFF43A047), Color(0xFF2E7D32)],
              )
            : null,
      ),
    );
  }
}

// ─── OFFER DETAIL SHIMMER ───
class _OfferDetailShimmer extends StatelessWidget {
  const _OfferDetailShimmer();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHighlight,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title card shimmer
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: AppDimensions.borderRadiusLg,
                ),
              ),
              const SizedBox(height: 20),
              Container(width: 120, height: 20, color: Colors.white),
              const SizedBox(height: 16),
              // Task cards shimmer
              ...List.generate(
                3,
                (index) => Container(
                  height: 80,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppDimensions.borderRadiusLg,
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
// MY OFFERS SCREEN
// (FIXED — Hardcoded strings, animation cap,
//          navigation action cleanup)
// ═══════════════════════════════════════════════════════

class MyOffersScreen extends ConsumerStatefulWidget {
  const MyOffersScreen({super.key});

  @override
  ConsumerState<MyOffersScreen> createState() => _MyOffersScreenState();
}

class _MyOffersScreenState extends ConsumerState<MyOffersScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late TabController _tabController;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    AnalyticsService.logScreenView('my_offers');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(myOffersProvider.notifier).fetchMyOffers();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await ref.read(myOffersProvider.notifier).fetchMyOffers();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final myOffers = ref.watch(myOffersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          AppStrings.myOffers,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppStrings.ongoing),
                  if (myOffers.ongoingOffers.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${myOffers.ongoingOffers.length}',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppStrings.completed),
                  if (myOffers.completedOffers.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${myOffers.completedOffers.length}',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      body: myOffers.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                // ─── ONGOING TAB ───
                _buildOffersList(
                  offers: myOffers.ongoingOffers,
                  emptyIcon: Icons.hourglass_empty_rounded,
                  emptyTitle: AppStrings.noOngoingOffers,
                  // ✅ FIX #3: Use AppStrings
                  emptySubtitle: AppStrings.startCompletingOffers,
                  onRefresh: _onRefresh,
                ),

                // ─── COMPLETED TAB ───
                _buildOffersList(
                  offers: myOffers.completedOffers,
                  emptyIcon: Icons.emoji_events_outlined,
                  emptyTitle: AppStrings.noCompletedOffers,
                  // ✅ FIX #3: Use AppStrings
                  emptySubtitle: AppStrings.completeFirstOffer,
                  onRefresh: _onRefresh,
                ),
              ],
            ),
    );
  }

  Widget _buildOffersList({
    required List<UserOffer> offers,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptySubtitle,
    required Future<void> Function() onRefresh,
  }) {
    if (offers.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.primary,
        child: ListView(
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.5,
              child: EmptyStateWidget(
                icon: emptyIcon,
                title: emptyTitle,
                subtitle: emptySubtitle,
                // ✅ FIX #3: Use AppStrings
                buttonText: AppStrings.browseOffers,
                onButtonTap: () {
                  // ✅ FIX #14: Single navigation action — let GoRouter handle tab
                  context.go('/home');
                },
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppDimensions.base),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        itemCount: offers.length,
        itemBuilder: (context, index) {
          return FadeInUp(
            // ✅ FIX #9: Cap animation duration
            duration: Duration(milliseconds: 400 + ((index % 10) * 80)),
            child: UserOfferCard(userOffer: offers[index]),
          );
        },
      ),
    );
  }
}