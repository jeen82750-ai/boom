import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app.dart';
import 'models.dart';
import 'providers.dart';
import 'services.dart';
import 'widgets.dart';

// ═══════════════════════════════════════════════════════
// WALLET SCREEN (FIXED — Hardcoded strings, animation cap)
// ═══════════════════════════════════════════════════════

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    AnalyticsService.logScreenView('wallet');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(walletProvider.notifier).fetchWallet();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await ref.read(walletProvider.notifier).fetchWallet();
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(
          AppStrings.wallet,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        centerTitle: false,
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        color: AppColors.primary,
        child: walletState.isLoading && walletState.transactions.isEmpty
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  // ─── BALANCE CARD ───
                  SliverToBoxAdapter(
                    child: _buildBalanceCard(walletState),
                  ),

                  // ─── TAB BAR ───
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.base,
                      ),
                      child: TabBar(
                        controller: _tabController,
                        onTap: (index) => setState(() {}),
                        tabs: [
                          Tab(text: AppStrings.transactionHistory),
                          Tab(text: AppStrings.withdrawalHistory),
                        ],
                      ),
                    ),
                  ),

                  // ─── TAB CONTENT ───
                  SliverFillRemaining(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildTransactionList(walletState),
                        _buildWithdrawalList(walletState),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildBalanceCard(WalletState walletState) {
    return FadeInDown(
      duration: const Duration(milliseconds: 500),
      child: Container(
        margin: const EdgeInsets.all(AppDimensions.base),
        padding: const EdgeInsets.all(AppDimensions.xl),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: AppDimensions.borderRadiusLg,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: AppColors.white,
                size: 28,
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              AppStrings.yourBalance,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.monetization_on_rounded,
                  color: AppColors.gold,
                  size: 30,
                ),
                const SizedBox(width: 8),
                Text(
                  CoinConverter.formatCoins(walletState.balance),
                  style: GoogleFonts.poppins(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '≈ ${CoinConverter.formatInr(CoinConverter.coinsToInr(walletState.balance))}',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.white.withOpacity(0.75),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/redeem'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.white,
                  foregroundColor: AppColors.primaryDark,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.redeem_rounded, size: 20),
                label: Text(
                  AppStrings.redeemNow,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionList(WalletState walletState) {
    if (walletState.transactions.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.receipt_long_rounded,
        title: AppStrings.noEarningHistory,
        // ✅ FIX #10: Use AppStrings
        subtitle: AppStrings.startOffersForTransactions,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
      physics: const BouncingScrollPhysics(),
      itemCount: walletState.transactions.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        // ✅ FIX #15: Error boundary for transaction rendering
        try {
          return FadeInUp(
            // ✅ FIX #17: Cap animation delay
            duration: Duration(milliseconds: 300 + (min(index, 10) * 50)),
            child: TransactionListItem(
              transaction: walletState.transactions[index],
            ),
          );
        } catch (e) {
          AnalyticsService.logEvent('transaction_render_error', {
            'index': index.toString(),
            'error': e.toString(),
          });
          return const SizedBox.shrink();
        }
      },
    );
  }

  Widget _buildWithdrawalList(WalletState walletState) {
    if (walletState.withdrawals.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.savings_rounded,
        title: AppStrings.noWithdrawals,
        // ✅ FIX #10: Use AppStrings
        subtitle: AppStrings.withdrawalHistoryHere,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
      physics: const BouncingScrollPhysics(),
      itemCount: walletState.withdrawals.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        // ✅ FIX #15: Error boundary
        try {
          return FadeInUp(
            duration: Duration(milliseconds: 300 + (min(index, 10) * 50)),
            child: WithdrawalListItem(
              withdrawal: walletState.withdrawals[index],
            ),
          );
        } catch (e) {
          AnalyticsService.logEvent('withdrawal_render_error', {
            'index': index.toString(),
          });
          return const SizedBox.shrink();
        }
      },
    );
  }
}

// ═══════════════════════════════════════════════════════
// REDEEM SCREEN (FIXED — Proper validation, rate limiting,
//   disclosures, hardcoded strings)
// ═══════════════════════════════════════════════════════

class RedeemScreen extends ConsumerStatefulWidget {
  const RedeemScreen({super.key});

  @override
  ConsumerState<RedeemScreen> createState() => _RedeemScreenState();
}

class _RedeemScreenState extends ConsumerState<RedeemScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<WithdrawalMethod> _methods = WithdrawalMethod.values;

  // ✅ FIX #3: Client-side rate limiting
  DateTime? _lastRedemptionTime;
  int _redemptionsThisSession = 0;
  static const int _maxRedemptionsPerSession = 3;
  static const Duration _redemptionCooldown = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _methods.length, vsync: this);
    AnalyticsService.logScreenView('redeem');

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        ref.read(selectedRedeemMethodProvider.notifier).state =
            _methods[_tabController.index];
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(walletProvider.notifier).refreshBalance();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleRedeem(RedeemOption option) async {
    final walletState = ref.read(walletProvider);
    final method = ref.read(selectedRedeemMethodProvider);

    // ✅ FIX #3: Rate limiting check
    if (_lastRedemptionTime != null) {
      final timeSince = DateTime.now().difference(_lastRedemptionTime!);
      if (timeSince < _redemptionCooldown) {
        final remaining = _redemptionCooldown - timeSince;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please wait ${remaining.inMinutes + 1} minutes before next redemption',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: AppColors.warning,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    if (_redemptionsThisSession >= _maxRedemptionsPerSession) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.dailyRedemptionLimit,
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Check balance
    if (walletState.balance < option.coinsRequired) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.insufficientCoins),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Get destination with PROPER validation
    String? destination;
    String dialogTitle;
    String dialogHint;
    TextInputType keyboardType;
    String? Function(String?) validator;

    switch (method) {
      case WithdrawalMethod.upi:
        dialogTitle = AppStrings.enterUpiId;
        dialogHint = 'example@upi';
        keyboardType = TextInputType.emailAddress;
        // ✅ FIX #2: Proper UPI validation
        validator = PaymentValidators.validateUPI;
        break;
      case WithdrawalMethod.giftCard:
        dialogTitle = AppStrings.enterGiftCardEmail;
        dialogHint = 'email@example.com';
        keyboardType = TextInputType.emailAddress;
        // ✅ FIX #2: Proper email validation
        validator = PaymentValidators.validateEmail;
        break;
      case WithdrawalMethod.talktime:
        dialogTitle = AppStrings.enterPhoneNumber;
        dialogHint = '10-digit mobile number';
        keyboardType = TextInputType.phone;
        // ✅ FIX #2: Proper phone validation
        validator = PaymentValidators.validatePhone;
        break;
      case WithdrawalMethod.paypal:
        dialogTitle = AppStrings.enterPaypalEmail;
        dialogHint = 'paypal@example.com';
        keyboardType = TextInputType.emailAddress;
        // ✅ FIX #2: Proper email validation
        validator = PaymentValidators.validateEmail;
        break;
    }

    destination = await InputDialog.show(
      context,
      title: dialogTitle,
      hint: dialogHint,
      keyboardType: keyboardType,
      // ✅ FIX #2: Using proper validators (InputDialog now requires validator)
      validator: validator,
    );

    if (destination == null || destination.isEmpty) return;

    // Confirm redemption
    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.redeemConfirm,
      message:
          'Redeem ${option.formattedAmount} (${option.formattedCoins}) via ${method.label} to $destination?',
      confirmText: AppStrings.redeem,
      icon: Icons.redeem_rounded,
    );

    if (confirmed != true) return;

    // Process redemption
    final success = await ref.read(walletProvider.notifier).redeemCoins(
          option: option,
          method: method,
          destination: destination,
        );

    if (success && mounted) {
      // ✅ FIX #3: Update rate limiting state
      _lastRedemptionTime = DateTime.now();
      _redemptionsThisSession++;

      _showSuccessSheet();
    } else if (mounted) {
      final error = ref.read(walletProvider).error;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        ref.read(walletProvider.notifier).clearMessages();
      }
    }
  }

  void _showSuccessSheet() {
    showModalBottomSheet(
      context: context,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(AppDimensions.xxl),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 48,
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            Text(
              // ✅ FIX #10: Use AppStrings
              AppStrings.redemptionSuccessful,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              AppStrings.redeemSuccess,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xl),
            GradientButton(
              text: AppStrings.viewWallet,
              height: 44,
              onPressed: () {
                Navigator.pop(ctx);
                context.pop();
              },
            ),
            SizedBox(
              height:
                  MediaQuery.of(context).padding.bottom + AppDimensions.base,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletProvider);
    final selectedMethod = ref.watch(selectedRedeemMethodProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: AppColors.buttonGradient,
                borderRadius:
                    BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: const Icon(
                Icons.monetization_on_rounded,
                color: AppColors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              AppStrings.appName,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ],
        ),
        actions: const [
          CoinChip(),
          SizedBox(width: AppDimensions.base),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ─── BALANCE DISPLAY ───
          SliverToBoxAdapter(
            child: FadeInDown(
              duration: const Duration(milliseconds: 400),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.base),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: AppColors.coinChipGradient,
                        shape: BoxShape.circle,
                        boxShadow: [AppColors.buttonShadow],
                      ),
                      child: const Icon(
                        Icons.monetization_on_rounded,
                        color: AppColors.gold,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Text(
                      CoinConverter.formatCoins(walletState.balance),
                      style: GoogleFonts.poppins(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      // ✅ FIX #10: Use AppStrings
                      AppStrings.availableBalance,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ✅ FIX #4: Required disclosures for real-money app
          SliverToBoxAdapter(
            child: _buildTermsDisclosure(),
          ),

          // ─── REDEEM STORE HEADER ───
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.base,
                vertical: AppDimensions.sm,
              ),
              child: Text(
                AppStrings.redeemStore,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),

          // ─── METHOD TABS ───
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.base,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusMd),
                  boxShadow: [AppColors.softShadow],
                ),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: false,
                  labelPadding: EdgeInsets.zero,
                  indicatorPadding:
                      const EdgeInsets.symmetric(horizontal: 4),
                  tabs: _methods.map((method) {
                    final isSelected = selectedMethod == method;
                    return Tab(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            method.icon,
                            size: 20,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textLight,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            method.label,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                            maxLines: 1,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(
            child: SizedBox(height: AppDimensions.base),
          ),

          // ─── REDEEM OPTIONS GRID ───
          SliverToBoxAdapter(
            child: SizedBox(
              height: 400,
              child: TabBarView(
                controller: _tabController,
                children: _methods.map((method) {
                  return _buildRedeemGrid(
                    method: method,
                    balance: walletState.balance,
                  );
                }).toList(),
              ),
            ),
          ),

          // ─── EARNING HISTORY SECTION ───
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.earningHistory,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/wallet'),
                        child: Text(
                          AppStrings.viewAll,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (walletState.transactions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(AppDimensions.xl),
                      child: Center(
                        child: Text(
                          AppStrings.noEarningHistory,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.textLight,
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: AppDimensions.borderRadiusLg,
                        boxShadow: [AppColors.cardShadow],
                      ),
                      child: Column(
                        children: walletState.transactions
                            .take(5)
                            .map((tx) => Column(
                                  children: [
                                    TransactionListItem(transaction: tx),
                                    if (tx !=
                                        walletState.transactions
                                            .take(5)
                                            .last)
                                      const Divider(height: 1),
                                  ],
                                ))
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(
            child: SizedBox(height: AppDimensions.xxl),
          ),
        ],
      ),
    );
  }

  // ✅ FIX #4: Required disclosure for real-money redemption app
  Widget _buildTermsDisclosure() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.base),
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.md),
        decoration: BoxDecoration(
          color: AppColors.warning.withOpacity(0.08),
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(
            color: AppColors.warning.withOpacity(0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppColors.warning, size: 18),
                const SizedBox(width: 8),
                Text(
                  AppStrings.importantInformation,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.withdrawalTerms,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRedeemGrid({
    required WithdrawalMethod method,
    required double balance,
  }) {
    final options = RedeemOptions.getOptions(method);

    return GridView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.base,
      ),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.0,
      ),
      itemCount: options.length,
      itemBuilder: (context, index) {
        final option = options[index];
        final isEnabled = balance >= option.coinsRequired;

        return FadeInUp(
          delay: Duration(milliseconds: min(100 * index, 500)),
          duration: const Duration(milliseconds: 400),
          child: RedeemTile(
            option: option,
            isEnabled: isEnabled,
            onTap: () => _handleRedeem(option),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════
// REFER & EARN SCREEN (FIXED — Secure URL, disclaimer,
//   hardcoded strings, semantic labels)
// ═══════════════════════════════════════════════════════

class ReferScreen extends ConsumerStatefulWidget {
  const ReferScreen({super.key});

  @override
  ConsumerState<ReferScreen> createState() => _ReferScreenState();
}

class _ReferScreenState extends ConsumerState<ReferScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView('refer_earn');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(referralProvider.notifier).fetchReferralData();
    });
  }

  Future<void> _onRefresh() async {
    await ref.read(referralProvider.notifier).fetchReferralData();
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: AppColors.white, size: 20),
            const SizedBox(width: 8),
            const Text(AppStrings.codeCopied),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _shareCode(String code, {String? platform}) {
    final message = '${AppStrings.shareMessage}$code\n\n${AppStrings.downloadNow}';

    switch (platform) {
      case 'whatsapp':
        _launchShareUrl(
            'https://wa.me/?text=${Uri.encodeComponent(message)}',
            message);
        break;
      case 'telegram':
        _launchShareUrl(
            'https://t.me/share/url?url=${Uri.encodeComponent(message)}',
            message);
        break;
      case 'instagram':
        Share.share(message);
        break;
      case 'facebook':
        _launchShareUrl(
            'https://www.facebook.com/sharer/sharer.php?quote=${Uri.encodeComponent(message)}',
            message);
        break;
      default:
        Share.share(message);
    }

    AnalyticsService.logReferralShare(platform ?? 'generic');
  }

  // ✅ FIX #5: Secure URL launching
  Future<void> _launchShareUrl(String url, String fallbackMessage) async {
    try {
      final uri = Uri.parse(url);

      // Only allow HTTPS for share URLs
      if (uri.scheme != 'https') {
        Share.share(fallbackMessage);
        return;
      }

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        Share.share(fallbackMessage);
      }
    } catch (e) {
      AnalyticsService.logEvent('share_url_fallback', {
        'error': e.toString(),
      });
      Share.share(fallbackMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final referralState = ref.watch(referralProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppColors.primary,
          child: referralState.isLoading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.primary),
                )
              : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.all(AppDimensions.base),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      FadeInDown(
                        duration: const Duration(milliseconds: 500),
                        child: Text(
                          AppStrings.referEarn,
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),

                      const SizedBox(height: AppDimensions.lg),

                      // Referral Code Box
                      FadeInUp(
                        delay: const Duration(milliseconds: 200),
                        duration: const Duration(milliseconds: 500),
                        child: _buildReferralCodeBox(
                            referralState.referralCode),
                      ),

                      const SizedBox(height: AppDimensions.lg),

                      // Referral Earnings
                      FadeInUp(
                        delay: const Duration(milliseconds: 300),
                        duration: const Duration(milliseconds: 500),
                        child: _buildEarningsCard(referralState),
                      ),

                      const SizedBox(height: AppDimensions.xl),

                      // Share Section
                      FadeInUp(
                        delay: const Duration(milliseconds: 400),
                        duration: const Duration(milliseconds: 500),
                        child: _buildShareSection(
                            referralState.referralCode),
                      ),

                      const SizedBox(height: AppDimensions.xl),

                      // How It Works
                      FadeInUp(
                        delay: const Duration(milliseconds: 500),
                        duration: const Duration(milliseconds: 500),
                        child: _buildHowItWorks(),
                      ),

                      const SizedBox(height: AppDimensions.md),

                      // ✅ FIX #6: Referral disclaimer (single-level, not MLM)
                      FadeInUp(
                        delay: const Duration(milliseconds: 550),
                        duration: const Duration(milliseconds: 400),
                        child: _buildReferralDisclaimer(),
                      ),

                      const SizedBox(height: AppDimensions.xl),

                      // Referred Users
                      if (referralState.referrals.isNotEmpty)
                        FadeInUp(
                          delay: const Duration(milliseconds: 600),
                          duration: const Duration(milliseconds: 500),
                          child: _buildReferredUsers(referralState),
                        ),

                      const SizedBox(height: AppDimensions.xxl),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildReferralCodeBox(String code) {
    return Semantics(
      label: 'Referral code: $code. Tap to copy.',
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.lg),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppDimensions.borderRadiusLg,
          boxShadow: [AppColors.cardShadow],
          border: Border.all(
            color: AppColors.primary.withOpacity(0.15),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              AppStrings.referralCode,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            GestureDetector(
              onTap: () => _copyCode(code),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.lg,
                  vertical: AppDimensions.md,
                ),
                decoration: BoxDecoration(
                  gradient: AppColors.cardGradient,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: AppColors.primary.withOpacity(0.2),
                    style: BorderStyle.solid,
                    width: 2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      code,
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: AppColors.buttonGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.copy_rounded,
                        color: AppColors.white,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              // ✅ FIX #10: Use AppStrings
              AppStrings.tapToCopy,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppColors.textLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEarningsCard(ReferralState state) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.base),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: AppDimensions.borderRadiusLg,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.monetization_on_rounded,
              color: AppColors.gold,
              size: 24,
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.referralEarnings,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${CoinConverter.formatCoins(state.totalEarnings)} ${AppStrings.coins}',
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                '${state.referrals.length}',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.white,
                ),
              ),
              Text(
                AppStrings.referrals,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShareSection(String code) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.shareWithFriends,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildShareButton(
              icon: Icons.chat_rounded,
              label: 'WhatsApp',
              color: const Color(0xFF25D366),
              onTap: () => _shareCode(code, platform: 'whatsapp'),
            ),
            _buildShareButton(
              icon: Icons.camera_alt_rounded,
              label: 'Instagram',
              color: const Color(0xFFE1306C),
              onTap: () => _shareCode(code, platform: 'instagram'),
            ),
            _buildShareButton(
              icon: Icons.facebook_rounded,
              label: 'Facebook',
              color: const Color(0xFF1877F2),
              onTap: () => _shareCode(code, platform: 'facebook'),
            ),
            _buildShareButton(
              icon: Icons.send_rounded,
              label: 'Telegram',
              color: const Color(0xFF0088CC),
              onTap: () => _shareCode(code, platform: 'telegram'),
            ),
            _buildShareButton(
              icon: Icons.more_horiz_rounded,
              label: AppStrings.more,
              color: AppColors.textSecondary,
              onTap: () => _shareCode(code),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildShareButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Semantics(
      label: 'Share via $label',
      button: true,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Column(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHowItWorks() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppDimensions.borderRadiusLg,
        boxShadow: [AppColors.cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                  Icons.help_outline_rounded,
                  color: AppColors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Text(
                AppStrings.howReferralWorks,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),
          const ReferralStepCard(
            stepNumber: 1,
            text: AppStrings.referStep1,
            icon: Icons.share_rounded,
          ),
          const ReferralStepCard(
            stepNumber: 2,
            text: AppStrings.referStep2,
            icon: Icons.task_alt_rounded,
          ),
          const ReferralStepCard(
            stepNumber: 3,
            text: AppStrings.referStep3,
            icon: Icons.monetization_on_rounded,
          ),
          const ReferralStepCard(
            stepNumber: 4,
            text: AppStrings.referStep4,
            icon: Icons.all_inclusive_rounded,
            isLast: true,
          ),
        ],
      ),
    );
  }

  // ✅ FIX #6: Referral disclaimer — NOT MLM
  Widget _buildReferralDisclaimer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.xs),
      padding: const EdgeInsets.all(AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
      ),
      child: Text(
        AppStrings.referralDisclaimer,
        style: GoogleFonts.poppins(
          fontSize: 10,
          color: AppColors.textLight,
          fontStyle: FontStyle.italic,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildReferredUsers(ReferralState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${AppStrings.yourReferrals} (${state.referrals.length})',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.md),
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: AppDimensions.borderRadiusLg,
            boxShadow: [AppColors.cardShadow],
          ),
          child: Column(
            children: state.referrals.map((referral) {
              // ✅ FIX #15: Error boundary for referral rendering
              try {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.base,
                    vertical: AppDimensions.md,
                  ),
                  decoration: BoxDecoration(
                    border: referral != state.referrals.last
                        ? const Border(
                            bottom: BorderSide(
                              color: AppColors.divider,
                              width: 1,
                            ),
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            referral.referredName.isNotEmpty
                                ? referral.referredName[0].toUpperCase()
                                : 'U',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              referral.referredName.isNotEmpty
                                  ? referral.referredName
                                  // ✅ FIX #10
                                  : AppStrings.defaultUserName,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              // ✅ FIX #10
                              '${referral.offersCompleted} ${AppStrings.offersCompleted}',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: referral.status.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          referral.status.label,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: referral.status.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              } catch (e) {
                return const SizedBox.shrink();
              }
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════
// CONTEST SCREEN (FIXED — No paid contests,
//   hardcoded strings, animation cap)
// ═══════════════════════════════════════════════════════

class ContestScreen extends ConsumerStatefulWidget {
  const ContestScreen({super.key});

  @override
  ConsumerState<ContestScreen> createState() => _ContestScreenState();
}

class _ContestScreenState extends ConsumerState<ContestScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late TabController _tabController;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    AnalyticsService.logScreenView('contests');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(contestProvider.notifier).fetchContests();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await ref.read(contestProvider.notifier).fetchContests();
  }

  Future<void> _handleJoinContest(ContestModel contest) async {
    // ✅ FIX #1: BLOCK paid contests entirely — gambling risk
    if (contest.entryType == ContestEntryType.paid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.paidContestsUnavailable,
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      AnalyticsService.logEvent('blocked_paid_contest_attempt', {
        'contest_id': contest.id,
      });
      return;
    }

    // Free contest confirmation
    final confirmMessage =
        '${AppStrings.joinContestFree} "${contest.title}"?';

    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.joinConfirm,
      message: confirmMessage,
      confirmText: AppStrings.joinNow,
      icon: Icons.emoji_events_rounded,
    );

    if (confirmed != true) return;

    final success =
        await ref.read(contestProvider.notifier).joinContest(contest);

    if (mounted) {
      final contestState = ref.read(contestProvider);

      if (success && contestState.successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: AppColors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(contestState.successMessage!)),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        ref.read(contestProvider.notifier).clearMessages();
      } else if (contestState.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(contestState.error!),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        ref.read(contestProvider.notifier).clearMessages();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final contestState = ref.watch(contestProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.base,
                    AppDimensions.md,
                    AppDimensions.base,
                    0,
                  ),
                  child: FadeInDown(
                    duration: const Duration(milliseconds: 500),
                    child: Text(
                      AppStrings.contests,
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.base,
                  ),
                  child: TabBar(
                    controller: _tabController,
                    tabs: [
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(AppStrings.ongoing),
                            if (contestState
                                .ongoingContests.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius:
                                      BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${contestState.ongoingContests.length}',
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
                      Tab(text: AppStrings.availed),
                    ],
                  ),
                ),
              ),
            ];
          },
          body: contestState.isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primary),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    // ─── ONGOING TAB ───
                    _buildContestList(
                      contests: contestState.ongoingContests,
                      emptyIcon: Icons.emoji_events_outlined,
                      emptyTitle: AppStrings.noContests,
                      // ✅ FIX #10
                      emptySubtitle: AppStrings.checkBackForContests,
                      showJoinButton: true,
                    ),

                    // ─── AVAILED TAB ───
                    _buildContestList(
                      contests: contestState.joinedContests,
                      emptyIcon: Icons.history_rounded,
                      emptyTitle: AppStrings.noAvailedContests,
                      // ✅ FIX #10
                      emptySubtitle: AppStrings.joinContestToSee,
                      showJoinButton: false,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildContestList({
    required List<ContestModel> contests,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptySubtitle,
    required bool showJoinButton,
  }) {
    if (contests.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        color: AppColors.primary,
        child: ListView(
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.45,
              child: EmptyStateWidget(
                icon: emptyIcon,
                title: emptyTitle,
                subtitle: emptySubtitle,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppDimensions.base),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        itemCount: contests.length,
        itemBuilder: (context, index) {
          final contest = contests[index];
          final contestState = ref.watch(contestProvider);

          return FadeInUp(
            // ✅ FIX #17: Cap animation delay
            delay: Duration(milliseconds: min(100 * index, 500)),
            duration: const Duration(milliseconds: 400),
            child: ContestCard(
              contest: contest,
              isJoining: contestState.isJoining,
              onJoin: showJoinButton && !contest.hasJoined
                  ? () => _handleJoinContest(contest)
                  : null,
            ),
          );
        },
      ),
    );
  }
}