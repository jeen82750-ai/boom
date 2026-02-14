import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens_auth.dart';
import 'screens_home.dart';
import 'screens_wallet_refer.dart';
import 'screens_settings.dart';
import 'providers.dart';
import 'widgets.dart';

// ═══════════════════════════════════════════════════════
// APP COLORS
// ═══════════════════════════════════════════════════════

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF00B4D8);
  static const Color primaryDark = Color(0xFF0077A8);
  static const Color secondary = Color(0xFF90E0EF);
  static const Color accent = Color(0xFFCAF0F8);
  static const Color background = Color(0xFFF0FBFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF0A2540);
  static const Color textSecondary = Color(0xFF4A6FA5);
  static const Color textLight = Color(0xFFA0B8C8);
  static const Color iconActive = Color(0xFF00B4D8);
  static const Color iconInactive = Color(0xFFA0B8C8);
  static const Color divider = Color(0xFFE0F4F8);
  static const Color error = Color(0xFFE53935);
  static const Color errorLight = Color(0xB3E53935);       // ✅ FIX 5: withOpacity(0.7) replacement
  static const Color success = Color(0xFF43A047);
  static const Color warning = Color(0xFFFFA726);
  static const Color creditGreen = Color(0xFF2E7D32);
  static const Color debitRed = Color(0xFFC62828);
  static const Color shimmerBase = Color(0xFFE0E0E0);
  static const Color shimmerHighlight = Color(0xFFF5F5F5);
  static const Color navBorder = Color(0xFFE0F4F8);
  static const Color cardShadowColor = Color(0x1A00B4D8);
  static const Color buttonShadowColor = Color(0x3300B4D8);
  static const Color overlay = Color(0x80000000);
  static const Color chipBorder = Color(0xFFB2EBF2);
  static const Color badgeNew = Color(0xFFFF6B6B);
  static const Color gold = Color(0xFFFFD700);
  static const Color pendingOrange = Color(0xFFFFA726);
  static const Color processingBlue = Color(0xFF42A5F5);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00B4D8), Color(0xFF0077A8)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFF00C6E0), Color(0xFF0096C7)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient splashGradient = LinearGradient(
    colors: [Color(0xFF00B4D8), Color(0xFF0077A8)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient coinChipGradient = LinearGradient(
    colors: [Color(0xFF00C6E0), Color(0xFF0096C7)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFCAF0F8), Color(0xFFFFFFFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxShadow get cardShadow => const BoxShadow(
        color: Color(0x1A00B4D8),
        blurRadius: 12,
        offset: Offset(0, 4),
      );

  static BoxShadow get buttonShadow => const BoxShadow(
        color: Color(0x3300B4D8),
        blurRadius: 16,
        offset: Offset(0, 6),
      );

  static BoxShadow get softShadow => const BoxShadow(
        color: Color(0x0D000000),
        blurRadius: 8,
        offset: Offset(0, 2),
      );

  static BoxShadow get navShadow => const BoxShadow(
        color: Color(0x1A00B4D8),
        blurRadius: 8,
        offset: Offset(0, -2),
      );
}

// ═══════════════════════════════════════════════════════
// APP DIMENSIONS
// ═══════════════════════════════════════════════════════

class AppDimensions {
  AppDimensions._();

  // Spacing
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double base = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 40.0;
  static const double xxxxl = 48.0;

  // Border Radius
  static const double radiusXs = 4.0;
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
  static const double radiusRound = 50.0;

  // Component Sizes
  static const double buttonHeight = 52.0;
  static const double buttonHeightSm = 40.0;
  static const double appBarHeight = 60.0;
  static const double bottomNavHeight = 72.0;
  static const double bannerHeight = 170.0;
  static const double chipHeight = 36.0;
  static const double iconSizeSm = 18.0;
  static const double iconSizeMd = 24.0;
  static const double iconSizeLg = 32.0;
  static const double iconSizeXl = 48.0;
  static const double avatarSize = 56.0;
  static const double coinChipHeight = 32.0;
  static const double settingsTileSize = 100.0;
  static const double offerCardHeight = 120.0;
  static const double logoSizeSplash = 100.0;
  static const double logoSizeLogin = 72.0;
  static const double otpFieldSize = 52.0;
  static const double statCardSize = 80.0;
  static const double redeemTileHeight = 90.0;

  // Paddings
  static const EdgeInsets screenPadding =
      EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0);
  static const EdgeInsets cardPadding = EdgeInsets.all(16.0);
  static const EdgeInsets chipPadding =
      EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0);
  static const EdgeInsets listItemPadding =
      EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0);
  static const EdgeInsets sectionPadding =
      EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0);

  // BorderRadius presets
  static BorderRadius get borderRadiusSm =>
      BorderRadius.circular(radiusSm);
  static BorderRadius get borderRadiusMd =>
      BorderRadius.circular(radiusMd);
  static BorderRadius get borderRadiusLg =>
      BorderRadius.circular(radiusLg);
  static BorderRadius get borderRadiusXl =>
      BorderRadius.circular(radiusXl);
  static BorderRadius get borderRadiusRound =>
      BorderRadius.circular(radiusRound);
}

// ═══════════════════════════════════════════════════════
// APP STRINGS
// ═══════════════════════════════════════════════════════

class AppStrings {
  AppStrings._();

  // App Info
  static const String appName = 'EarnPro';
  static const String appTagline = 'Earn Rewards, Get Real Cash!';
  static const String appVersion = '1.0.0';

  // ✅ FIX 4: Earnings Disclaimer — Play Store Policy required
  static const String earningsDisclaimer =
      'Earnings vary based on task availability and completion. Results may vary. No guaranteed income.';

  // Auth
  static const String welcome = 'Welcome!';
  static const String signInSignUp = 'Sign In / Sign Up';
  static const String chooseMethod = 'Choose your preferred method to begin';
  static const String continueWithGoogle = 'Continue with Google';
  static const String useMobileNumber = 'Use Mobile Number';
  static const String privacyAgree = 'I agree to the ';
  static const String privacyPolicy = 'Privacy Policy';
  static const String termsConditions = 'Terms & Conditions';
  static const String verifyNumber = 'Verify Your Number';
  static const String enterOtp = 'Enter the 6-digit code sent to';
  static const String verify = 'Verify';
  static const String resendOtp = 'Resend OTP';
  static const String resendIn = 'Resend OTP in';
  static const String changeNumber = 'Change Number';
  static const String enterPhone = 'Enter Mobile Number';
  static const String phoneHint = 'Enter your 10-digit mobile number';
  static const String sendOtp = 'Send OTP';
  static const String logout = 'Logout';
  static const String logoutConfirm = 'Are you sure you want to logout?';

  // Onboarding
  static const String onboardTitle1 = 'Complete Easy Tasks';
  static const String onboardDesc1 =
      'Browse hundreds of offers and complete simple tasks like app installs, surveys and registrations.';
  static const String onboardTitle2 = 'Earn Coins Instantly';
  static const String onboardDesc2 =
      'Get rewarded with coins for every task you complete. Track your earnings in real-time.';
  static const String onboardTitle3 = 'Redeem Real Money';
  static const String onboardDesc3 =
      'Convert your coins to real cash via UPI, PayPal, gift cards or mobile recharge.';
  static const String skip = 'Skip';
  static const String next = 'Next';
  static const String getStarted = 'Get Started';

  // Home
  static const String hello = 'Hello';
  static const String sortBy = 'Sort By';
  static const String filter = 'Filter';
  static const String newest = 'Newest';
  static const String highestReward = 'Highest Reward';
  static const String fastest = 'Fastest';
  static const String downloadAndEarn = 'Download & Earn';
  static const String startTask = 'Start Task';
  static const String oneStep = 'One Step';
  static const String multiReward = 'Multi Reward';

  // Categories
  static const String playtime = 'Playtime';
  static const String earnMore = 'Earn More';
  static const String playAndEarn = 'Play & Earn';
  static const String surveyRewards = 'Survey Rewards';
  static const String speed = 'Speed';
  static const String all = 'All';

  // Offers
  static const String offers = 'Offers';
  static const String myOffers = 'My Offers';
  static const String ongoing = 'Ongoing';
  static const String completed = 'Completed';
  static const String details = 'Details';
  static const String tasks = 'Tasks';
  static const String totalReward = 'Total Reward';
  static const String registrationNote =
      'Registration is mandatory to claim reward';
  static const String noOffersFound = 'No offers found';
  static const String comeBackLater = 'Come back later for new offers!';
  static const String noOngoingOffers = 'No ongoing offers';
  static const String noCompletedOffers = 'No completed offers yet';
  static const String inProgress = 'In Progress';
  static const String pendingVerification = 'Pending Verification';
  static const String taskCompleted = 'Completed';
  static const String taskFailed = 'Failed';

  // Wallet
  static const String wallet = 'Wallet';
  static const String yourBalance = 'Your Balance';
  static const String redeemNow = 'Redeem Now';
  static const String redeemStore = 'Redeem Store';
  static const String transactionHistory = 'Transaction History';
  static const String withdrawalHistory = 'Withdrawal History';
  static const String noEarningHistory = 'No earning history found';
  static const String noWithdrawals = 'No withdrawals yet';
  static const String insufficientCoins =
      'Insufficient coins for this redemption';
  static const String redeemConfirm = 'Confirm Redemption';
  static const String redeemConfirmMsg =
      'Are you sure you want to redeem? This action cannot be undone.';
  static const String redeemSuccess = 'Redemption request submitted!';
  static const String upi = 'UPI';
  static const String giftCard = 'Gift Card';
  static const String talktime = 'Talktime';
  static const String paypal = 'PayPal';
  static const String enterUpiId = 'Enter UPI ID';
  static const String enterPaypalEmail = 'Enter PayPal Email';
  static const String enterPhoneNumber = 'Enter Phone Number';
  static const String coins = 'coins';
  static const String earningHistory = 'Earning History';

  // Refer
  static const String referEarn = 'Refer & Earn';
  static const String referralCode = 'Referral Code';
  static const String referralEarnings = 'Referral Earnings';
  static const String shareWithFriends = 'Share with friends';
  static const String howReferralWorks = 'How Referral Works';
  static const String referStep1 = 'Invite friends using Referral Code';
  static const String referStep2 = 'If they complete 3 offers';
  // ✅ FIX 4: Reworded — removed MLM/pyramid scheme language
  static const String referStep3 = 'Earn bonus coins when your friends complete tasks';
  static const String referStep4 = 'Refer Unlimited Friends!';
  static const String codeCopied = 'Referral code copied!';
  static const String shareMessage =
      'Hey! Join EarnPro and earn real money by completing simple tasks. Use my referral code: ';

  // Contest
  static const String contests = 'Contests';
  static const String availed = 'Availed';
  static const String joinNow = 'Join Now';
  static const String free = 'FREE';
  static const String participants = 'participants';
  static const String maxReward = 'Max Reward';
  static const String endsIn = 'Ends in';
  static const String noContests = 'No ongoing contests';
  static const String noAvailedContests = 'You haven\'t joined any contests';
  static const String joinConfirm = 'Join this contest?';

  // Settings
  static const String settings = 'Settings';
  static const String profile = 'Profile';
  static const String tutorial = 'Tutorial';
  static const String help = 'Help';
  static const String language = 'Language';
  static const String contactUs = 'Contact Us';
  static const String privacy = 'Privacy';
  static const String termsShort = 'T&C';

  // Profile
  static const String earningSince = 'Earning since';
  static const String profileStats = 'Profile Statistics';
  static const String coinsEarned = 'Coins Earned';
  static const String redeemedAmount = 'Redeemed';
  static const String offersTried = 'Offers Tried';
  static const String referrals = 'Referrals';

  // Language
  static const String chooseLanguage = 'Choose Your Language';
  static const String languageSubtitle =
      'Language settings can be changed in Settings';
  static const String applySave = 'Apply & Save';
  static const String english = 'English';
  static const String hindi = 'हिंदी';
  static const String gujarati = 'ગુજરાતી';
  static const String marathi = 'मराठी';
  static const String indonesian = 'Indonesian';

  // Contact
  static const String tellUsIssue = 'Tell us where you are facing issues';
  static const String issueOffers = 'Issue with offers';
  static const String issueReferrals = 'Issue with referrals';
  static const String issueWithdrawal = 'Problem with withdrawal';
  static const String issueOther = 'Other app related issues';
  static const String subject = 'Subject';
  static const String description = 'Description';
  static const String submit = 'Submit';
  static const String ticketSubmitted = 'Support ticket submitted!';

  // Help
  static const String helpFaq = 'Help & FAQ';
  static const String searchFaq = 'Search FAQ...';
  static const String stillNeedHelp = 'Still need help?';

  // Tutorial
  static const String howToUse = 'How to Use';
  static const String startEarning = 'Start Earning Now';
  static const String tutStep1Title = 'Browse Offers';
  static const String tutStep1Desc =
      'Explore hundreds of available offers from top brands on the home screen.';
  static const String tutStep2Title = 'Start a Task';
  static const String tutStep2Desc =
      'Tap on any offer to see details and tap Start Task to begin earning.';
  static const String tutStep3Title = 'Complete the Task';
  static const String tutStep3Desc =
      'Follow the step-by-step instructions to complete the task successfully.';
  static const String tutStep4Title = 'Earn Coins';
  static const String tutStep4Desc =
      'Once verified, coins are instantly credited to your wallet.';
  static const String tutStep5Title = 'Redeem for Cash';
  static const String tutStep5Desc =
      'Convert coins to real money via UPI, PayPal, gift cards or recharge.';

  // Notifications
  static const String notifications = 'Notifications';
  static const String markAllRead = 'Mark all read';
  static const String noNotifications = 'No notifications yet';

  // General
  static const String ok = 'OK';
  static const String cancel = 'Cancel';
  static const String confirm = 'Confirm';
  static const String retry = 'Retry';
  static const String save = 'Save';
  static const String edit = 'Edit';
  static const String delete = 'Delete';
  static const String close = 'Close';
  static const String apply = 'Apply';
  static const String clearAll = 'Clear All';
  static const String selected = 'Selected';
  static const String loading = 'Loading...';
  static const String error = 'Something went wrong';
  static const String noInternet = 'No internet connection';
  static const String pullToRefresh = 'Pull to refresh';
  static const String newBadge = 'New';
  static const String viewAll = 'View All';
  static const String search = 'Search';
  static const String home = 'Home';
  static const String refer = 'Refer';
  static const String contest = 'Contest';

  // Filter
  static const String offerType = 'Offer Type';
  static const String offerCategory = 'Offer Category';
  static const String offerFeature = 'Offer Feature';
  static const String gaming = 'Gaming';
  static const String finance = 'Finance';
  static const String survey = 'Survey';
  static const String shopping = 'Shopping';
  static const String other = 'Other';
  static const String needDeposit = 'Need Deposit';

  // ✅ FIX 6: Privacy Policy — Updated with app-specific data practices
  static const String privacyContent = '''
Privacy Policy for EarnPro

Last Updated: January 2025

1. Information We Collect
We collect the following information:
- Phone number and OTP for account verification
- Google account details (name, email) when you sign in with Google
- Payment details (UPI ID, PayPal email, phone number) for processing redemptions
- Device information and app usage data through Firebase Analytics
- Crash reports through Firebase Crashlytics to improve app stability

2. How We Use Your Information
- To create and manage your account
- To verify task completion and credit coins
- To process redemption and withdrawal requests
- To send notifications about offers, rewards, and account activity
- To detect and prevent fraudulent activity
- To improve app performance and user experience

3. Information Sharing
We do not sell, trade, or rent your personal information to third parties. We share data only with:
- Firebase (Google) for authentication, analytics, and crash reporting
- Payment processors to complete your redemption requests

4. Data Security
We use Firebase Authentication and Flutter Secure Storage to protect your credentials. All data transmission is encrypted. Payment details are used only for processing your requested transactions.

5. Data Retention
Your account data is retained as long as your account is active. You may request account deletion by contacting us through the app.

6. Your Rights
You have the right to access, update, or delete your personal information at any time through the app settings or by contacting support.

7. Children's Privacy
This app is intended for users aged 18 and above. We do not knowingly collect data from children under 18.

8. Changes to This Policy
We may update this policy from time to time. Continued use of the app after changes constitutes acceptance.

9. Contact Us
If you have questions about this Privacy Policy, please contact us through the app's Contact Us section.
  ''';

  // Terms Content
  static const String termsContent = '''
Terms & Conditions for EarnPro

Last Updated: January 2025

1. Acceptance of Terms
By using EarnPro, you agree to these Terms & Conditions. If you do not agree, please do not use the app.

2. Eligibility
You must be at least 18 years old to use this app. By using the app, you confirm that you meet this requirement.

3. User Accounts
You are responsible for maintaining the confidentiality of your account. You agree to accept responsibility for all activities under your account.

4. Earning & Redemption
Coins earned through tasks are subject to verification. We reserve the right to withhold or reverse coins if fraudulent activity is detected. Earnings vary based on task availability and completion. Results may vary and no income is guaranteed.

5. Prohibited Activities
Users must not engage in fraudulent activities, use bots or automated systems, create multiple accounts, or manipulate the referral system.

6. Modifications
We reserve the right to modify these terms at any time. Continued use of the app constitutes acceptance of modified terms.

7. Limitation of Liability
EarnPro shall not be liable for any indirect, incidental, or consequential damages arising from your use of the app.

8. Contact
For questions regarding these terms, please contact us through the app.
  ''';

  // FAQ Data
  static const List<Map<String, String>> faqData = [
    {
      'q': 'How do I earn coins?',
      'a':
          'You can earn coins by completing tasks such as app installations, surveys, registrations, and purchases. Browse available offers on the home screen and tap on any offer to get started.'
    },
    {
      'q': 'How to redeem my earnings?',
      'a':
          'Go to the Wallet section and tap Redeem Now. Choose your preferred method (UPI, Gift Card, Talktime, or PayPal) and select the amount you want to redeem.'
    },
    {
      'q': 'How does the referral program work?',
      'a':
          // ✅ FIX 4: FAQ also updated — removed MLM language for consistency
          'Share your unique referral code with friends. When they sign up and complete tasks, you earn bonus coins as a referral reward. There is no limit on referrals!'
    },
    {
      'q': 'When will I receive my payment?',
      'a':
          'UPI payments are typically processed within 24-48 hours. Gift cards are delivered instantly via email. Talktime recharges are processed within 1 hour.'
    },
    {
      'q': 'Why was my offer not tracked?',
      'a':
          'Make sure you complete all required steps as mentioned in the offer details. Use the same device throughout the process and ensure your internet connection is stable.'
    },
    {
      'q': 'Can I use multiple accounts?',
      'a':
          'No. Each user is allowed only one account. Multiple accounts will result in permanent ban and forfeiture of all earnings.'
    },
    {
      'q': 'Is this app safe to use?',
      'a':
          'Yes! We use industry-standard encryption and security measures to protect your data. We never share your personal information with third parties without consent.'
    },
    {
      'q': 'How to contact support?',
      'a':
          'Go to Settings and tap Contact Us. Select the category that best describes your issue and submit a support ticket. Our team typically responds within 24 hours.'
    },
    {
      'q': 'What is the minimum redemption amount?',
      'a':
          'The minimum redemption varies by method. UPI starts from ₹5, Gift Cards from ₹10, and Talktime from ₹10.'
    },
    {
      'q': 'How do contests work?',
      'a':
          'Join free or paid contests from the Contest tab. Earn maximum coins during the contest period to win rewards. Check the leaderboard for your ranking.'
    },
  ];
}

// ═══════════════════════════════════════════════════════
// APP THEME
// ═══════════════════════════════════════════════════════

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: GoogleFonts.poppins().fontFamily,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.white,
        primaryContainer: AppColors.secondary,
        onPrimaryContainer: AppColors.primaryDark,
        secondary: AppColors.primaryDark,
        onSecondary: AppColors.white,
        secondaryContainer: AppColors.accent,
        onSecondaryContainer: AppColors.primaryDark,
        tertiary: AppColors.secondary,
        onTertiary: AppColors.textPrimary,
        error: AppColors.error,
        onError: AppColors.white,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        onSurfaceVariant: AppColors.textSecondary,
        outline: AppColors.divider,
        shadow: AppColors.cardShadowColor,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        iconTheme: const IconThemeData(
          color: AppColors.textPrimary,
          size: 24,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize:
              const Size(double.infinity, AppDimensions.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(AppDimensions.radiusMd),
          ),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize:
              const Size(double.infinity, AppDimensions.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(AppDimensions.radiusMd),
          ),
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          foregroundColor: AppColors.primary,
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusMd),
          borderSide:
              const BorderSide(color: AppColors.divider, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusMd),
          borderSide:
              const BorderSide(color: AppColors.divider, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusMd),
          borderSide:
              const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusMd),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusMd),
          borderSide:
              const BorderSide(color: AppColors.error, width: 2),
        ),
        hintStyle: GoogleFonts.poppins(
          color: AppColors.textLight,
          fontSize: 14,
        ),
        labelStyle: GoogleFonts.poppins(
          color: AppColors.textSecondary,
          fontSize: 14,
        ),
        errorStyle: GoogleFonts.poppins(
          color: AppColors.error,
          fontSize: 12,
        ),
      ),
      tabBarTheme: TabBarTheme(
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorColor: AppColors.primary,
        labelStyle: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.divider,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.white,
        selectedColor: AppColors.primary,
        disabledColor: AppColors.divider,
        labelStyle: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusRound),
          side: const BorderSide(color: AppColors.chipBorder),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.iconActive,
        unselectedItemColor: AppColors.iconInactive,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showUnselectedLabels: true,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: GoogleFonts.poppins(
          color: AppColors.white,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusSm),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogTheme(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusLg),
        ),
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        contentTextStyle: GoogleFonts.poppins(
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        showDragHandle: true,
        dragHandleColor: AppColors.divider,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        backgroundColor: AppColors.white,
        collapsedBackgroundColor: AppColors.white,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding:
            const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusMd),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.radiusMd),
        ),
        iconColor: AppColors.textSecondary,
        collapsedIconColor: AppColors.textSecondary,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        circularTrackColor: AppColors.divider,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// APP ROUTER
// ═══════════════════════════════════════════════════════

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'shell');

// ✅ FIX 2: GoRouter — ref.watch replaced with ref.listen + refreshListenable
// Router no longer recreated on every auth change
final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ValueNotifier<bool>(
    ref.read(authProvider).isAuthenticated,
  );

  ref.listen(authProvider, (prev, next) {
    authNotifier.value = next.isAuthenticated;
  });

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    debugLogDiagnostics: false,                             // ✅ FIX 1: Changed from true to false
    refreshListenable: authNotifier,                        // ✅ FIX 2: refreshListenable pattern
    redirect: (context, state) {
      final isLoggedIn = ref.read(authProvider).isAuthenticated;  // ✅ FIX 2: ref.read instead of watching
      final isAuthRoute = state.matchedLocation == '/splash' ||
          state.matchedLocation == '/onboarding' ||
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/otp';

      if (!isLoggedIn && !isAuthRoute) {
        return '/login';
      }

      // ✅ FIX 3: Authenticated user redirect — prevents logged-in user from seeing auth screens
      if (isLoggedIn && isAuthRoute) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const SplashScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const OnboardingScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const LoginScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/otp',
        pageBuilder: (context, state) {
          final phoneNumber = state.extra as String? ?? '';
          return CustomTransitionPage(
            key: state.pageKey,
            child: OtpScreen(phoneNumber: phoneNumber),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeInOut,
                )),
                child: child,
              );
            },
          );
        },
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return MainShellScreen(child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: HomeScreen(),
            ),
          ),
          GoRoute(
            path: '/offers',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: MyOffersScreen(),
            ),
          ),
          GoRoute(
            path: '/refer',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ReferScreen(),
            ),
          ),
          GoRoute(
            path: '/contest',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ContestScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/offer-detail/:id',
        pageBuilder: (context, state) {
          final offerId = state.pathParameters['id']!;
          return CustomTransitionPage(
            key: state.pageKey,
            child: OfferDetailScreen(offerId: offerId),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeInOut,
                )),
                child: child,
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/wallet',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const WalletScreen(),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/redeem',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const RedeemScreen(),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const ProfileScreen(),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/contact',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const ContactScreen(),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/help',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const HelpScreen(),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/tutorial',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const TutorialScreen(),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const NotificationScreen(),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            );
          },
        ),
      ),
    ],
    errorPageBuilder: (context, state) => MaterialPage(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(                                        // ✅ FIX 5: withOpacity removed
                Icons.error_outline_rounded,
                size: 64,
                color: AppColors.errorLight,                     // ✅ FIX 5: Using constant color
              ),
              const SizedBox(height: AppDimensions.base),
              Text(
                'Page Not Found',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              Text(
                'The page you are looking for does not exist.',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.xl),
              SizedBox(
                width: 200,
                child: ElevatedButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('Go Home'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
});

// ═══════════════════════════════════════════════════════
// EARNING APP - MAIN WIDGET
// ═══════════════════════════════════════════════════════

class EarningApp extends ConsumerWidget {
  const EarningApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(languageProvider);

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      locale: locale,
      supportedLocales: const [
        Locale('en'),
        Locale('hi'),
        Locale('gu'),
        Locale('mr'),
        Locale('id'),
      ],
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.0),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}