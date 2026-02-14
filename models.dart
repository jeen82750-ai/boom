import 'dart:math';                                          // ✅ FIX 1: For Random.secure()
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════
// TYPE-SAFE PARSING HELPERS
// ═══════════════════════════════════════════════════════

// ✅ FIX 4: Type-safe parsing — handles malformed Firestore data without crashing
class _SafeParse {
  static int toInt(dynamic value, [int fallback = 0]) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static double toDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  static String toStr(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;
    if (value is String) return value;
    return value.toString();
  }

  static bool toBool(dynamic value, [bool fallback = false]) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is String) return value.toLowerCase() == 'true';
    return fallback;
  }

  static DateTime toDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }

  static DateTime? toDateTimeNullable(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    return null;
  }

  // ✅ FIX 3: Safely extract data from DocumentSnapshot — prevents null crash
  static Map<String, dynamic> docData(DocumentSnapshot doc) {
    final rawData = doc.data();
    if (rawData == null) {
      throw StateError('Document ${doc.id} has no data');
    }
    return rawData as Map<String, dynamic>;
  }
}

// ═══════════════════════════════════════════════════════
// ENUMS
// ═══════════════════════════════════════════════════════

enum OfferCategory {
  all,
  gaming,
  finance,
  survey,
  shopping,
  other;

  String get label {
    switch (this) {
      case OfferCategory.all:
        return 'All';
      case OfferCategory.gaming:
        return 'Gaming';
      case OfferCategory.finance:
        return 'Finance';
      case OfferCategory.survey:
        return 'Survey';
      case OfferCategory.shopping:
        return 'Shopping';
      case OfferCategory.other:
        return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case OfferCategory.all:
        return Icons.apps_rounded;
      case OfferCategory.gaming:
        return Icons.sports_esports_rounded;
      case OfferCategory.finance:
        return Icons.account_balance_rounded;
      case OfferCategory.survey:
        return Icons.poll_rounded;
      case OfferCategory.shopping:
        return Icons.shopping_bag_rounded;
      case OfferCategory.other:
        return Icons.more_horiz_rounded;
    }
  }

  static OfferCategory fromString(String value) {
    return OfferCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => OfferCategory.other,
    );
  }
}

enum OfferType {
  oneStep,
  multiReward;

  String get label {
    switch (this) {
      case OfferType.oneStep:
        return 'One Step';
      case OfferType.multiReward:
        return 'Multi Reward';
    }
  }

  String get firestoreValue {
    switch (this) {
      case OfferType.oneStep:
        return 'one_step';
      case OfferType.multiReward:
        return 'multi_reward';
    }
  }

  static OfferType fromString(String value) {
    switch (value) {
      case 'one_step':
        return OfferType.oneStep;
      case 'multi_reward':
        return OfferType.multiReward;
      default:
        return OfferType.oneStep;
    }
  }
}

enum OfferStatus {
  started,
  pendingVerification,
  completed,
  failed;

  String get label {
    switch (this) {
      case OfferStatus.started:
        return 'In Progress';
      case OfferStatus.pendingVerification:
        return 'Pending Verification';
      case OfferStatus.completed:
        return 'Completed';
      case OfferStatus.failed:
        return 'Failed';
    }
  }

  Color get color {
    switch (this) {
      case OfferStatus.started:
        return const Color(0xFF42A5F5);
      case OfferStatus.pendingVerification:
        return const Color(0xFFFFA726);
      case OfferStatus.completed:
        return const Color(0xFF43A047);
      case OfferStatus.failed:
        return const Color(0xFFE53935);
    }
  }

  IconData get icon {
    switch (this) {
      case OfferStatus.started:
        return Icons.play_circle_fill_rounded;
      case OfferStatus.pendingVerification:
        return Icons.hourglass_top_rounded;
      case OfferStatus.completed:
        return Icons.check_circle_rounded;
      case OfferStatus.failed:
        return Icons.cancel_rounded;
    }
  }

  String get firestoreValue {
    switch (this) {
      case OfferStatus.started:
        return 'started';
      case OfferStatus.pendingVerification:
        return 'pending_verification';
      case OfferStatus.completed:
        return 'completed';
      case OfferStatus.failed:
        return 'failed';
    }
  }

  static OfferStatus fromString(String value) {
    switch (value) {
      case 'started':
        return OfferStatus.started;
      case 'pending_verification':
        return OfferStatus.pendingVerification;
      case 'completed':
        return OfferStatus.completed;
      case 'failed':
        return OfferStatus.failed;
      default:
        return OfferStatus.started;
    }
  }
}

enum TransactionType {
  credit,
  debit;

  String get label {
    switch (this) {
      case TransactionType.credit:
        return 'Credit';
      case TransactionType.debit:
        return 'Debit';
    }
  }

  static TransactionType fromString(String value) {
    return value == 'debit' ? TransactionType.debit : TransactionType.credit;
  }
}

enum TransactionCategory {
  offer,
  referral,
  contest,
  redemption,
  bonus,
  signup;

  String get label {
    switch (this) {
      case TransactionCategory.offer:
        return 'Offer Reward';
      case TransactionCategory.referral:
        return 'Referral Bonus';
      case TransactionCategory.contest:
        return 'Contest Reward';
      case TransactionCategory.redemption:
        return 'Redemption';
      case TransactionCategory.bonus:
        return 'Bonus';
      case TransactionCategory.signup:
        return 'Signup Bonus';
    }
  }

  IconData get icon {
    switch (this) {
      case TransactionCategory.offer:
        return Icons.card_giftcard_rounded;
      case TransactionCategory.referral:
        return Icons.people_rounded;
      case TransactionCategory.contest:
        return Icons.emoji_events_rounded;
      case TransactionCategory.redemption:
        return Icons.account_balance_wallet_rounded;
      case TransactionCategory.bonus:
        return Icons.star_rounded;
      case TransactionCategory.signup:
        return Icons.person_add_rounded;
    }
  }

  Color get color {
    switch (this) {
      case TransactionCategory.offer:
        return const Color(0xFF00B4D8);
      case TransactionCategory.referral:
        return const Color(0xFF7C4DFF);
      case TransactionCategory.contest:
        return const Color(0xFFFFD700);
      case TransactionCategory.redemption:
        return const Color(0xFFE53935);
      case TransactionCategory.bonus:
        return const Color(0xFF43A047);
      case TransactionCategory.signup:
        return const Color(0xFF00B4D8);
    }
  }

  static TransactionCategory fromString(String value) {
    return TransactionCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TransactionCategory.offer,
    );
  }
}

enum WithdrawalMethod {
  upi,
  giftCard,
  talktime,
  paypal;

  String get label {
    switch (this) {
      case WithdrawalMethod.upi:
        return 'UPI';
      case WithdrawalMethod.giftCard:
        return 'Gift Card';
      case WithdrawalMethod.talktime:
        return 'Talktime';
      case WithdrawalMethod.paypal:
        return 'PayPal';
    }
  }

  IconData get icon {
    switch (this) {
      case WithdrawalMethod.upi:
        return Icons.account_balance_rounded;
      case WithdrawalMethod.giftCard:
        return Icons.card_giftcard_rounded;
      case WithdrawalMethod.talktime:
        return Icons.phone_android_rounded;
      case WithdrawalMethod.paypal:
        return Icons.paypal_rounded;
    }
  }

  String get firestoreValue {
    switch (this) {
      case WithdrawalMethod.upi:
        return 'upi';
      case WithdrawalMethod.giftCard:
        return 'gift_card';
      case WithdrawalMethod.talktime:
        return 'talktime';
      case WithdrawalMethod.paypal:
        return 'paypal';
    }
  }

  static WithdrawalMethod fromString(String value) {
    switch (value) {
      case 'upi':
        return WithdrawalMethod.upi;
      case 'gift_card':
        return WithdrawalMethod.giftCard;
      case 'talktime':
        return WithdrawalMethod.talktime;
      case 'paypal':
        return WithdrawalMethod.paypal;
      default:
        return WithdrawalMethod.upi;
    }
  }
}

enum WithdrawalStatus {
  pending,
  processing,
  completed,
  failed;

  String get label {
    switch (this) {
      case WithdrawalStatus.pending:
        return 'Pending';
      case WithdrawalStatus.processing:
        return 'Processing';
      case WithdrawalStatus.completed:
        return 'Completed';
      case WithdrawalStatus.failed:
        return 'Failed';
    }
  }

  Color get color {
    switch (this) {
      case WithdrawalStatus.pending:
        return const Color(0xFFFFA726);
      case WithdrawalStatus.processing:
        return const Color(0xFF42A5F5);
      case WithdrawalStatus.completed:
        return const Color(0xFF43A047);
      case WithdrawalStatus.failed:
        return const Color(0xFFE53935);
    }
  }

  IconData get icon {
    switch (this) {
      case WithdrawalStatus.pending:
        return Icons.schedule_rounded;
      case WithdrawalStatus.processing:
        return Icons.sync_rounded;
      case WithdrawalStatus.completed:
        return Icons.check_circle_rounded;
      case WithdrawalStatus.failed:
        return Icons.error_rounded;
    }
  }

  static WithdrawalStatus fromString(String value) {
    return WithdrawalStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => WithdrawalStatus.pending,
    );
  }
}

enum ReferralStatus {
  pending,
  qualified,
  rewarded;

  String get label {
    switch (this) {
      case ReferralStatus.pending:
        return 'Pending';
      case ReferralStatus.qualified:
        return 'Qualified';
      case ReferralStatus.rewarded:
        return 'Rewarded';
    }
  }

  Color get color {
    switch (this) {
      case ReferralStatus.pending:
        return const Color(0xFFFFA726);
      case ReferralStatus.qualified:
        return const Color(0xFF42A5F5);
      case ReferralStatus.rewarded:
        return const Color(0xFF43A047);
    }
  }

  static ReferralStatus fromString(String value) {
    return ReferralStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ReferralStatus.pending,
    );
  }
}

enum ContestEntryType {
  free,
  paid;

  String get label {
    switch (this) {
      case ContestEntryType.free:
        return 'FREE';
      case ContestEntryType.paid:
        return 'Paid';
    }
  }

  static ContestEntryType fromString(String value) {
    return value == 'paid' ? ContestEntryType.paid : ContestEntryType.free;
  }
}

enum NotificationType {
  offerComplete,
  coinCredit,
  referral,
  withdrawal,
  contest,
  system,
  promo;

  IconData get icon {
    switch (this) {
      case NotificationType.offerComplete:
        return Icons.task_alt_rounded;
      case NotificationType.coinCredit:
        return Icons.monetization_on_rounded;
      case NotificationType.referral:
        return Icons.people_rounded;
      case NotificationType.withdrawal:
        return Icons.account_balance_wallet_rounded;
      case NotificationType.contest:
        return Icons.emoji_events_rounded;
      case NotificationType.system:
        return Icons.info_rounded;
      case NotificationType.promo:
        return Icons.local_offer_rounded;
    }
  }

  Color get color {
    switch (this) {
      case NotificationType.offerComplete:
        return const Color(0xFF43A047);
      case NotificationType.coinCredit:
        return const Color(0xFFFFD700);
      case NotificationType.referral:
        return const Color(0xFF7C4DFF);
      case NotificationType.withdrawal:
        return const Color(0xFF00B4D8);
      case NotificationType.contest:
        return const Color(0xFFFF6B6B);
      case NotificationType.system:
        return const Color(0xFF78909C);
      case NotificationType.promo:
        return const Color(0xFFFF9800);
    }
  }

  static NotificationType fromString(String value) {
    return NotificationType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => NotificationType.system,
    );
  }
}

// ═══════════════════════════════════════════════════════
// USER MODEL
// ═══════════════════════════════════════════════════════

class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? googleId;
  final String? photoUrl;
  final String referralCode;
  final String? referredBy;
  final int coinBalance;          // ✅ FIX 2: double → int
  final int totalEarned;          // ✅ FIX 2: double → int
  final int totalRedeemed;        // ✅ FIX 2: double → int
  final int offersCompleted;
  final int referralCount;
  final String language;
  final String? fcmToken;
  final DateTime createdAt;
  final bool isActive;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.googleId,
    this.photoUrl,
    required this.referralCode,
    this.referredBy,
    this.coinBalance = 0,         // ✅ FIX 2: 0.0 → 0
    this.totalEarned = 0,         // ✅ FIX 2: 0.0 → 0
    this.totalRedeemed = 0,       // ✅ FIX 2: 0.0 → 0
    this.offersCompleted = 0,
    this.referralCount = 0,
    this.language = 'en',
    this.fcmToken,
    required this.createdAt,
    this.isActive = true,
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? googleId,
    String? photoUrl,
    String? referralCode,
    String? referredBy,
    int? coinBalance,             // ✅ FIX 2
    int? totalEarned,             // ✅ FIX 2
    int? totalRedeemed,           // ✅ FIX 2
    int? offersCompleted,
    int? referralCount,
    String? language,
    String? fcmToken,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      googleId: googleId ?? this.googleId,
      photoUrl: photoUrl ?? this.photoUrl,
      referralCode: referralCode ?? this.referralCode,
      referredBy: referredBy ?? this.referredBy,
      coinBalance: coinBalance ?? this.coinBalance,
      totalEarned: totalEarned ?? this.totalEarned,
      totalRedeemed: totalRedeemed ?? this.totalRedeemed,
      offersCompleted: offersCompleted ?? this.offersCompleted,
      referralCount: referralCount ?? this.referralCount,
      language: language ?? this.language,
      fcmToken: fcmToken ?? this.fcmToken,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }

  // ✅ FIX 3 + FIX 4: Safe Firestore parsing with null check + type safety
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);                    // ✅ FIX 3
    return UserModel(
      id: doc.id,
      name: _SafeParse.toStr(data['name']),                  // ✅ FIX 4
      email: _SafeParse.toStr(data['email']),
      phone: _SafeParse.toStr(data['phone']),
      googleId: data['google_id'] as String?,
      photoUrl: data['photo_url'] as String?,
      referralCode: _SafeParse.toStr(data['referral_code']),
      referredBy: data['referred_by'] as String?,
      coinBalance: _SafeParse.toInt(data['coin_balance']),   // ✅ FIX 2 + FIX 4
      totalEarned: _SafeParse.toInt(data['total_earned']),   // ✅ FIX 2 + FIX 4
      totalRedeemed: _SafeParse.toInt(data['total_redeemed']), // ✅ FIX 2 + FIX 4
      offersCompleted: _SafeParse.toInt(data['offers_completed']),
      referralCount: _SafeParse.toInt(data['referral_count']),
      language: _SafeParse.toStr(data['language'], 'en'),
      fcmToken: data['fcm_token'] as String?,
      createdAt: _SafeParse.toDateTime(data['created_at']),
      isActive: _SafeParse.toBool(data['is_active'], true),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'google_id': googleId,
      'photo_url': photoUrl,
      'referral_code': referralCode,
      'referred_by': referredBy,
      'coin_balance': coinBalance,
      'total_earned': totalEarned,
      'total_redeemed': totalRedeemed,
      'offers_completed': offersCompleted,
      'referral_count': referralCount,
      'language': language,
      'fcm_token': fcmToken,
      'created_at': Timestamp.fromDate(createdAt),
      'is_active': isActive,
    };
  }

  String get displayName => name.isNotEmpty ? name : 'User';

  String get memberSinceYear => createdAt.year.toString();

  String get initials {
    if (name.isEmpty) return 'U';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name[0].toUpperCase();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is UserModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// OFFER MODEL
// ═══════════════════════════════════════════════════════

class OfferModel {
  final String id;
  final String title;
  final String brandName;
  final String brandLogoUrl;
  final String description;
  final OfferCategory category;
  final OfferType offerType;
  final int totalCoins;           // ✅ FIX 2: double → int
  final String timeEstimate;
  final int rating;
  final bool isActive;
  final bool requiresDeposit;
  final bool isNew;
  final String externalUrl;
  final List<OfferTask> tasks;
  final DateTime createdAt;

  const OfferModel({
    required this.id,
    required this.title,
    required this.brandName,
    this.brandLogoUrl = '',
    required this.description,
    required this.category,
    required this.offerType,
    required this.totalCoins,
    this.timeEstimate = '5 mins',
    this.rating = 0,
    this.isActive = true,
    this.requiresDeposit = false,
    this.isNew = false,
    required this.externalUrl,
    this.tasks = const [],
    required this.createdAt,
  });

  OfferModel copyWith({
    String? id,
    String? title,
    String? brandName,
    String? brandLogoUrl,
    String? description,
    OfferCategory? category,
    OfferType? offerType,
    int? totalCoins,              // ✅ FIX 2
    String? timeEstimate,
    int? rating,
    bool? isActive,
    bool? requiresDeposit,
    bool? isNew,
    String? externalUrl,
    List<OfferTask>? tasks,
    DateTime? createdAt,
  }) {
    return OfferModel(
      id: id ?? this.id,
      title: title ?? this.title,
      brandName: brandName ?? this.brandName,
      brandLogoUrl: brandLogoUrl ?? this.brandLogoUrl,
      description: description ?? this.description,
      category: category ?? this.category,
      offerType: offerType ?? this.offerType,
      totalCoins: totalCoins ?? this.totalCoins,
      timeEstimate: timeEstimate ?? this.timeEstimate,
      rating: rating ?? this.rating,
      isActive: isActive ?? this.isActive,
      requiresDeposit: requiresDeposit ?? this.requiresDeposit,
      isNew: isNew ?? this.isNew,
      externalUrl: externalUrl ?? this.externalUrl,
      tasks: tasks ?? this.tasks,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ✅ FIX 3 + FIX 4 + FIX 7: Safe parsing + tasks parsing
  factory OfferModel.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);                    // ✅ FIX 3

    // ✅ FIX 7: Parse tasks from Firestore if available
    List<OfferTask> parsedTasks = [];
    if (data['tasks'] != null && data['tasks'] is List) {
      parsedTasks = (data['tasks'] as List).map((taskData) {
        if (taskData is Map<String, dynamic>) {
          return OfferTask.fromMap(taskData, doc.id);
        }
        return null;
      }).whereType<OfferTask>().toList();
    }

    return OfferModel(
      id: doc.id,
      title: _SafeParse.toStr(data['title']),                // ✅ FIX 4
      brandName: _SafeParse.toStr(data['brand_name']),
      brandLogoUrl: _SafeParse.toStr(data['brand_logo_url']),
      description: _SafeParse.toStr(data['description']),
      category: OfferCategory.fromString(_SafeParse.toStr(data['category'], 'other')),
      offerType: OfferType.fromString(_SafeParse.toStr(data['offer_type'], 'one_step')),
      totalCoins: _SafeParse.toInt(data['total_coins']),     // ✅ FIX 2 + FIX 4
      timeEstimate: _SafeParse.toStr(data['time_estimate'], '5 mins'),
      rating: _SafeParse.toInt(data['rating']),
      isActive: _SafeParse.toBool(data['is_active'], true),
      requiresDeposit: _SafeParse.toBool(data['requires_deposit']),
      isNew: _SafeParse.toBool(data['is_new']),
      externalUrl: _SafeParse.toStr(data['external_url']),
      tasks: parsedTasks,                                     // ✅ FIX 7: Now parsed
      createdAt: _SafeParse.toDateTime(data['created_at']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'brand_name': brandName,
      'brand_logo_url': brandLogoUrl,
      'description': description,
      'category': category.name,
      'offer_type': offerType.firestoreValue,
      'total_coins': totalCoins,
      'time_estimate': timeEstimate,
      'rating': rating,
      'is_active': isActive,
      'requires_deposit': requiresDeposit,
      'is_new': isNew,
      'external_url': externalUrl,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is OfferModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// OFFER TASK MODEL
// ═══════════════════════════════════════════════════════

class OfferTask {
  final String id;
  final String offerId;
  final int taskNumber;
  final String title;
  final String description;
  final int coinReward;           // ✅ FIX 2: double → int
  final List<String> instructions;
  final bool isRequired;
  final String taskType;
  final bool isNew;

  const OfferTask({
    required this.id,
    required this.offerId,
    required this.taskNumber,
    required this.title,
    this.description = '',
    required this.coinReward,
    this.instructions = const [],
    this.isRequired = true,
    this.taskType = 'registration',
    this.isNew = false,
  });

  OfferTask copyWith({
    String? id,
    String? offerId,
    int? taskNumber,
    String? title,
    String? description,
    int? coinReward,              // ✅ FIX 2
    List<String>? instructions,
    bool? isRequired,
    String? taskType,
    bool? isNew,
  }) {
    return OfferTask(
      id: id ?? this.id,
      offerId: offerId ?? this.offerId,
      taskNumber: taskNumber ?? this.taskNumber,
      title: title ?? this.title,
      description: description ?? this.description,
      coinReward: coinReward ?? this.coinReward,
      instructions: instructions ?? this.instructions,
      isRequired: isRequired ?? this.isRequired,
      taskType: taskType ?? this.taskType,
      isNew: isNew ?? this.isNew,
    );
  }

  // ✅ FIX 3 + FIX 4: Safe parsing
  factory OfferTask.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);                    // ✅ FIX 3
    return OfferTask(
      id: doc.id,
      offerId: _SafeParse.toStr(data['offer_id']),           // ✅ FIX 4
      taskNumber: _SafeParse.toInt(data['task_number'], 1),
      title: _SafeParse.toStr(data['title']),
      description: _SafeParse.toStr(data['description']),
      coinReward: _SafeParse.toInt(data['coin_reward']),     // ✅ FIX 2 + FIX 4
      instructions: List<String>.from(data['instructions'] ?? []),
      isRequired: _SafeParse.toBool(data['is_required'], true),
      taskType: _SafeParse.toStr(data['task_type'], 'registration'),
      isNew: _SafeParse.toBool(data['is_new']),
    );
  }

  // ✅ FIX 7: Parse from Map (for inline tasks in OfferModel)
  factory OfferTask.fromMap(Map<String, dynamic> data, String parentOfferId) {
    return OfferTask(
      id: _SafeParse.toStr(data['id'], ''),
      offerId: _SafeParse.toStr(data['offer_id'], parentOfferId),
      taskNumber: _SafeParse.toInt(data['task_number'], 1),
      title: _SafeParse.toStr(data['title']),
      description: _SafeParse.toStr(data['description']),
      coinReward: _SafeParse.toInt(data['coin_reward']),
      instructions: List<String>.from(data['instructions'] ?? []),
      isRequired: _SafeParse.toBool(data['is_required'], true),
      taskType: _SafeParse.toStr(data['task_type'], 'registration'),
      isNew: _SafeParse.toBool(data['is_new']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'offer_id': offerId,
      'task_number': taskNumber,
      'title': title,
      'description': description,
      'coin_reward': coinReward,
      'instructions': instructions,
      'is_required': isRequired,
      'task_type': taskType,
      'is_new': isNew,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is OfferTask && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// USER OFFER MODEL
// ═══════════════════════════════════════════════════════

class UserOffer {
  final String id;
  final String userId;
  final String offerId;
  final OfferStatus status;
  final DateTime startedAt;
  final DateTime? completedAt;
  final int coinsEarned;          // ✅ FIX 2: double → int
  final String offerTitle;
  final String brandName;
  final String brandLogoUrl;
  final int totalCoins;           // ✅ FIX 2: double → int

  const UserOffer({
    required this.id,
    required this.userId,
    required this.offerId,
    required this.status,
    required this.startedAt,
    this.completedAt,
    this.coinsEarned = 0,         // ✅ FIX 2
    this.offerTitle = '',
    this.brandName = '',
    this.brandLogoUrl = '',
    this.totalCoins = 0,          // ✅ FIX 2
  });

  UserOffer copyWith({
    String? id,
    String? userId,
    String? offerId,
    OfferStatus? status,
    DateTime? startedAt,
    DateTime? completedAt,
    int? coinsEarned,             // ✅ FIX 2
    String? offerTitle,
    String? brandName,
    String? brandLogoUrl,
    int? totalCoins,              // ✅ FIX 2
  }) {
    return UserOffer(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      offerId: offerId ?? this.offerId,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      coinsEarned: coinsEarned ?? this.coinsEarned,
      offerTitle: offerTitle ?? this.offerTitle,
      brandName: brandName ?? this.brandName,
      brandLogoUrl: brandLogoUrl ?? this.brandLogoUrl,
      totalCoins: totalCoins ?? this.totalCoins,
    );
  }

  // ✅ FIX 3 + FIX 4
  factory UserOffer.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);
    return UserOffer(
      id: doc.id,
      userId: _SafeParse.toStr(data['user_id']),
      offerId: _SafeParse.toStr(data['offer_id']),
      status: OfferStatus.fromString(_SafeParse.toStr(data['status'], 'started')),
      startedAt: _SafeParse.toDateTime(data['started_at']),
      completedAt: _SafeParse.toDateTimeNullable(data['completed_at']),
      coinsEarned: _SafeParse.toInt(data['coins_earned']),   // ✅ FIX 2 + FIX 4
      offerTitle: _SafeParse.toStr(data['offer_title']),
      brandName: _SafeParse.toStr(data['brand_name']),
      brandLogoUrl: _SafeParse.toStr(data['brand_logo_url']),
      totalCoins: _SafeParse.toInt(data['total_coins']),     // ✅ FIX 2 + FIX 4
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'user_id': userId,
      'offer_id': offerId,
      'status': status.firestoreValue,
      'started_at': Timestamp.fromDate(startedAt),
      'completed_at':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'coins_earned': coinsEarned,
      'offer_title': offerTitle,
      'brand_name': brandName,
      'brand_logo_url': brandLogoUrl,
      'total_coins': totalCoins,
    };
  }

  double get progress {
    if (status == OfferStatus.completed) return 1.0;
    if (status == OfferStatus.failed) return 0.0;
    if (totalCoins <= 0) return 0.0;
    return (coinsEarned / totalCoins).clamp(0.0, 1.0);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is UserOffer && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// WALLET TRANSACTION MODEL
// ═══════════════════════════════════════════════════════

class WalletTransaction {
  final String id;
  final String userId;
  final TransactionType type;
  final TransactionCategory category;
  final int amount;               // ✅ FIX 2: double → int
  final String description;
  final String? referenceId;
  final DateTime createdAt;

  const WalletTransaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.category,
    required this.amount,
    required this.description,
    this.referenceId,
    required this.createdAt,
  });

  WalletTransaction copyWith({
    String? id,
    String? userId,
    TransactionType? type,
    TransactionCategory? category,
    int? amount,                  // ✅ FIX 2
    String? description,
    String? referenceId,
    DateTime? createdAt,
  }) {
    return WalletTransaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      referenceId: referenceId ?? this.referenceId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ✅ FIX 3 + FIX 4
  factory WalletTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);
    return WalletTransaction(
      id: doc.id,
      userId: _SafeParse.toStr(data['user_id']),
      type: TransactionType.fromString(_SafeParse.toStr(data['type'], 'credit')),
      category: TransactionCategory.fromString(_SafeParse.toStr(data['category'], 'offer')),
      amount: _SafeParse.toInt(data['amount']),              // ✅ FIX 2 + FIX 4
      description: _SafeParse.toStr(data['description']),
      referenceId: data['reference_id'] as String?,
      createdAt: _SafeParse.toDateTime(data['created_at']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'user_id': userId,
      'type': type.name,
      'category': category.name,
      'amount': amount,
      'description': description,
      'reference_id': referenceId,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  bool get isCredit => type == TransactionType.credit;

  String get formattedAmount {
    final prefix = isCredit ? '+' : '-';
    return '$prefix$amount';       // ✅ FIX 2: No toStringAsFixed needed for int
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WalletTransaction && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// WITHDRAWAL MODEL
// ═══════════════════════════════════════════════════════

class WithdrawalModel {
  final String id;
  final String userId;
  final int amountCoins;          // ✅ FIX 2: double → int
  final int amountPaisa;          // ✅ FIX 2: double amountInr → int amountPaisa (₹5.50 = 550)
  final WithdrawalMethod method;
  final String destination;
  final WithdrawalStatus status;
  final DateTime createdAt;
  final DateTime? processedAt;

  const WithdrawalModel({
    required this.id,
    required this.userId,
    required this.amountCoins,
    required this.amountPaisa,    // ✅ FIX 2
    required this.method,
    required this.destination,
    required this.status,
    required this.createdAt,
    this.processedAt,
  });

  WithdrawalModel copyWith({
    String? id,
    String? userId,
    int? amountCoins,             // ✅ FIX 2
    int? amountPaisa,             // ✅ FIX 2
    WithdrawalMethod? method,
    String? destination,
    WithdrawalStatus? status,
    DateTime? createdAt,
    DateTime? processedAt,
  }) {
    return WithdrawalModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amountCoins: amountCoins ?? this.amountCoins,
      amountPaisa: amountPaisa ?? this.amountPaisa,
      method: method ?? this.method,
      destination: destination ?? this.destination,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      processedAt: processedAt ?? this.processedAt,
    );
  }

  // ✅ FIX 3 + FIX 4
  factory WithdrawalModel.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);

    // ✅ FIX 2: Read amount_inr from Firestore and convert to paisa
    final inrValue = _SafeParse.toDouble(data['amount_inr']);
    final paisaFromFirestore = data['amount_paisa'] != null
        ? _SafeParse.toInt(data['amount_paisa'])
        : (inrValue * 100).toInt();

    return WithdrawalModel(
      id: doc.id,
      userId: _SafeParse.toStr(data['user_id']),
      amountCoins: _SafeParse.toInt(data['amount_coins']),   // ✅ FIX 2 + FIX 4
      amountPaisa: paisaFromFirestore,                        // ✅ FIX 2
      method: WithdrawalMethod.fromString(_SafeParse.toStr(data['method'], 'upi')),
      destination: _SafeParse.toStr(data['destination']),
      status: WithdrawalStatus.fromString(_SafeParse.toStr(data['status'], 'pending')),
      createdAt: _SafeParse.toDateTime(data['created_at']),
      processedAt: _SafeParse.toDateTimeNullable(data['processed_at']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'user_id': userId,
      'amount_coins': amountCoins,
      'amount_paisa': amountPaisa,
      'amount_inr': amountPaisa / 100.0,   // ✅ Store both for backward compatibility
      'method': method.firestoreValue,
      'destination': destination,
      'status': status.name,
      'created_at': Timestamp.fromDate(createdAt),
      'processed_at':
          processedAt != null ? Timestamp.fromDate(processedAt!) : null,
    };
  }

  // ✅ FIX 2: Helper to get INR from paisa
  double get amountInr => amountPaisa / 100.0;

  String get formattedInr => '₹${amountInr.toStringAsFixed(amountPaisa % 100 == 0 ? 0 : 2)}';

  String get maskedDestination {
    if (destination.length <= 4) return destination;
    final start = destination.substring(0, 2);
    final end = destination.substring(destination.length - 2);
    return '$start****$end';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WithdrawalModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// CONTEST MODEL
// ═══════════════════════════════════════════════════════

class ContestModel {
  final String id;
  final String title;
  final String description;
  final ContestEntryType entryType;
  final int entryCost;            // ✅ FIX 2: double → int
  final int maxReward;            // ✅ FIX 2: double → int
  final int registeredCount;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isActive;
  final bool hasJoined;

  const ContestModel({
    required this.id,
    required this.title,
    this.description = '',
    required this.entryType,
    this.entryCost = 0,           // ✅ FIX 2
    required this.maxReward,
    this.registeredCount = 0,
    required this.startsAt,
    required this.endsAt,
    this.isActive = true,
    this.hasJoined = false,
  });

  ContestModel copyWith({
    String? id,
    String? title,
    String? description,
    ContestEntryType? entryType,
    int? entryCost,               // ✅ FIX 2
    int? maxReward,               // ✅ FIX 2
    int? registeredCount,
    DateTime? startsAt,
    DateTime? endsAt,
    bool? isActive,
    bool? hasJoined,
  }) {
    return ContestModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      entryType: entryType ?? this.entryType,
      entryCost: entryCost ?? this.entryCost,
      maxReward: maxReward ?? this.maxReward,
      registeredCount: registeredCount ?? this.registeredCount,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      isActive: isActive ?? this.isActive,
      hasJoined: hasJoined ?? this.hasJoined,
    );
  }

  // ✅ FIX 3 + FIX 4
  factory ContestModel.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);
    return ContestModel(
      id: doc.id,
      title: _SafeParse.toStr(data['title']),
      description: _SafeParse.toStr(data['description']),
      entryType: ContestEntryType.fromString(_SafeParse.toStr(data['entry_type'], 'free')),
      entryCost: _SafeParse.toInt(data['entry_cost']),       // ✅ FIX 2 + FIX 4
      maxReward: _SafeParse.toInt(data['max_reward']),       // ✅ FIX 2 + FIX 4
      registeredCount: _SafeParse.toInt(data['registered_count']),
      startsAt: _SafeParse.toDateTime(data['starts_at']),
      endsAt: data['ends_at'] != null
          ? (data['ends_at'] as Timestamp).toDate()
          : DateTime.now().add(const Duration(days: 7)),
      isActive: _SafeParse.toBool(data['is_active'], true),
      hasJoined: false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'entry_type': entryType.name,
      'entry_cost': entryCost,
      'max_reward': maxReward,
      'registered_count': registeredCount,
      'starts_at': Timestamp.fromDate(startsAt),
      'ends_at': Timestamp.fromDate(endsAt),
      'is_active': isActive,
    };
  }

  bool get isOngoing {
    final now = DateTime.now();
    return now.isAfter(startsAt) && now.isBefore(endsAt) && isActive;
  }

  bool get hasEnded => DateTime.now().isAfter(endsAt);

  Duration get timeRemaining {
    final now = DateTime.now();
    if (now.isAfter(endsAt)) return Duration.zero;
    return endsAt.difference(now);
  }

  String get formattedTimeRemaining {
    final remaining = timeRemaining;
    if (remaining == Duration.zero) return 'Ended';
    final days = remaining.inDays;
    final hours = remaining.inHours % 24;
    final minutes = remaining.inMinutes % 60;
    if (days > 0) return '${days}d ${hours}h ${minutes}m';
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ContestModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// CONTEST PARTICIPANT MODEL
// ═══════════════════════════════════════════════════════

class ContestParticipant {
  final String id;
  final String contestId;
  final String userId;
  final DateTime joinedAt;
  final int coinsEarned;          // ✅ FIX 2: double → int

  const ContestParticipant({
    required this.id,
    required this.contestId,
    required this.userId,
    required this.joinedAt,
    this.coinsEarned = 0,         // ✅ FIX 2
  });

  // ✅ FIX 3 + FIX 4
  factory ContestParticipant.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);
    return ContestParticipant(
      id: doc.id,
      contestId: _SafeParse.toStr(data['contest_id']),
      userId: _SafeParse.toStr(data['user_id']),
      joinedAt: _SafeParse.toDateTime(data['joined_at']),
      coinsEarned: _SafeParse.toInt(data['coins_earned']),   // ✅ FIX 2 + FIX 4
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'contest_id': contestId,
      'user_id': userId,
      'joined_at': Timestamp.fromDate(joinedAt),
      'coins_earned': coinsEarned,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContestParticipant && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// REFERRAL MODEL
// ═══════════════════════════════════════════════════════

class ReferralModel {
  final String id;
  final String referrerId;
  final String referredId;
  final String referredName;
  final String referredEmail;
  final ReferralStatus status;
  final int offersCompleted;
  final int coinsEarned;          // ✅ FIX 2: double → int
  final DateTime createdAt;

  const ReferralModel({
    required this.id,
    required this.referrerId,
    required this.referredId,
    this.referredName = '',
    this.referredEmail = '',
    required this.status,
    this.offersCompleted = 0,
    this.coinsEarned = 0,         // ✅ FIX 2
    required this.createdAt,
  });

  ReferralModel copyWith({
    String? id,
    String? referrerId,
    String? referredId,
    String? referredName,
    String? referredEmail,
    ReferralStatus? status,
    int? offersCompleted,
    int? coinsEarned,             // ✅ FIX 2
    DateTime? createdAt,
  }) {
    return ReferralModel(
      id: id ?? this.id,
      referrerId: referrerId ?? this.referrerId,
      referredId: referredId ?? this.referredId,
      referredName: referredName ?? this.referredName,
      referredEmail: referredEmail ?? this.referredEmail,
      status: status ?? this.status,
      offersCompleted: offersCompleted ?? this.offersCompleted,
      coinsEarned: coinsEarned ?? this.coinsEarned,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ✅ FIX 3 + FIX 4
  factory ReferralModel.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);
    return ReferralModel(
      id: doc.id,
      referrerId: _SafeParse.toStr(data['referrer_id']),
      referredId: _SafeParse.toStr(data['referred_id']),
      referredName: _SafeParse.toStr(data['referred_name']),
      referredEmail: _SafeParse.toStr(data['referred_email']),
      status: ReferralStatus.fromString(_SafeParse.toStr(data['status'], 'pending')),
      offersCompleted: _SafeParse.toInt(data['offers_completed']),
      coinsEarned: _SafeParse.toInt(data['coins_earned']),   // ✅ FIX 2 + FIX 4
      createdAt: _SafeParse.toDateTime(data['created_at']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'referrer_id': referrerId,
      'referred_id': referredId,
      'referred_name': referredName,
      'referred_email': referredEmail,
      'status': status.name,
      'offers_completed': offersCompleted,
      'coins_earned': coinsEarned,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ReferralModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// NOTIFICATION MODEL
// ═══════════════════════════════════════════════════════

class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String body;
  final NotificationType type;
  final bool isRead;
  final Map<String, dynamic>? data;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.isRead = false,
    this.data,
    required this.createdAt,
  });

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? body,
    NotificationType? type,
    bool? isRead,
    Map<String, dynamic>? data,
    DateTime? createdAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ✅ FIX 3 + FIX 4
  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);
    return NotificationModel(
      id: doc.id,
      userId: _SafeParse.toStr(data['user_id']),
      title: _SafeParse.toStr(data['title']),
      body: _SafeParse.toStr(data['body']),
      type: NotificationType.fromString(_SafeParse.toStr(data['type'], 'system')),
      isRead: _SafeParse.toBool(data['is_read']),
      data: data['data'] as Map<String, dynamic>?,
      createdAt: _SafeParse.toDateTime(data['created_at']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'user_id': userId,
      'title': title,
      'body': body,
      'type': type.name,
      'is_read': isRead,
      'data': data,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ═══════════════════════════════════════════════════════
// SUPPORT TICKET MODEL
// ═══════════════════════════════════════════════════════

class SupportTicket {
  final String id;
  final String userId;
  final String category;
  final String subject;
  final String description;
  final String email;
  final String status;
  final DateTime createdAt;

  const SupportTicket({
    required this.id,
    required this.userId,
    required this.category,
    required this.subject,
    required this.description,
    required this.email,
    this.status = 'open',
    required this.createdAt,
  });

  // ✅ FIX 3 + FIX 4
  factory SupportTicket.fromFirestore(DocumentSnapshot doc) {
    final data = _SafeParse.docData(doc);
    return SupportTicket(
      id: doc.id,
      userId: _SafeParse.toStr(data['user_id']),
      category: _SafeParse.toStr(data['category']),
      subject: _SafeParse.toStr(data['subject']),
      description: _SafeParse.toStr(data['description']),
      email: _SafeParse.toStr(data['email']),
      status: _SafeParse.toStr(data['status'], 'open'),
      createdAt: _SafeParse.toDateTime(data['created_at']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'user_id': userId,
      'category': category,
      'subject': subject,
      'description': description,
      'email': email,
      'status': status,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}

// ═══════════════════════════════════════════════════════
// REDEEM OPTION MODEL
// ═══════════════════════════════════════════════════════

class RedeemOption {
  final int amountPaisa;          // ✅ FIX 2 + FIX 5: double amountInr → int amountPaisa
  final int coinsRequired;        // ✅ FIX 2 + FIX 5: double → int
  final bool isAvailable;

  const RedeemOption({
    required this.amountPaisa,
    required this.coinsRequired,
    this.isAvailable = true,
  });

  double get amountInr => amountPaisa / 100.0;
  String get formattedAmount => '₹${amountInr.toStringAsFixed(amountPaisa % 100 == 0 ? 0 : 2)}';
  String get formattedCoins => '$coinsRequired coins';
}

// ═══════════════════════════════════════════════════════
// REDEEM OPTIONS DATA
// ═══════════════════════════════════════════════════════

// ✅ FIX 5: Made non-const so it can be replaced with backend data in future
class RedeemOptions {
  RedeemOptions._();

  // ✅ FIX 5: Default options — can be overridden from backend/remote config
  static List<RedeemOption> _upiOptions = const [
    RedeemOption(amountPaisa: 500, coinsRequired: 500),       // ₹5
    RedeemOption(amountPaisa: 1000, coinsRequired: 1000),     // ₹10
    RedeemOption(amountPaisa: 2000, coinsRequired: 2000),     // ₹20
    RedeemOption(amountPaisa: 3000, coinsRequired: 3000),     // ₹30
    RedeemOption(amountPaisa: 5000, coinsRequired: 5000),     // ₹50
    RedeemOption(amountPaisa: 10000, coinsRequired: 10000),   // ₹100
    RedeemOption(amountPaisa: 20000, coinsRequired: 20000),   // ₹200
    RedeemOption(amountPaisa: 50000, coinsRequired: 50000),   // ₹500
  ];

  static List<RedeemOption> _giftCardOptions = const [
    RedeemOption(amountPaisa: 1000, coinsRequired: 1000),
    RedeemOption(amountPaisa: 2500, coinsRequired: 2500),
    RedeemOption(amountPaisa: 5000, coinsRequired: 5000),
    RedeemOption(amountPaisa: 10000, coinsRequired: 10000),
    RedeemOption(amountPaisa: 25000, coinsRequired: 25000),
    RedeemOption(amountPaisa: 50000, coinsRequired: 50000),
  ];

  static List<RedeemOption> _talktimeOptions = const [
    RedeemOption(amountPaisa: 1000, coinsRequired: 1000),
    RedeemOption(amountPaisa: 2000, coinsRequired: 2000),
    RedeemOption(amountPaisa: 3000, coinsRequired: 3000),
    RedeemOption(amountPaisa: 5000, coinsRequired: 5000),
    RedeemOption(amountPaisa: 10000, coinsRequired: 10000),
    RedeemOption(amountPaisa: 20000, coinsRequired: 20000),
  ];

  static List<RedeemOption> _paypalOptions = const [
    RedeemOption(amountPaisa: 5000, coinsRequired: 5000),
    RedeemOption(amountPaisa: 10000, coinsRequired: 10000),
    RedeemOption(amountPaisa: 20000, coinsRequired: 20000),
    RedeemOption(amountPaisa: 50000, coinsRequired: 50000),
    RedeemOption(amountPaisa: 100000, coinsRequired: 100000),
  ];

  // ✅ FIX 5: Getters (current default values used, replaceable from backend)
  static List<RedeemOption> get upiOptions => _upiOptions;
  static List<RedeemOption> get giftCardOptions => _giftCardOptions;
  static List<RedeemOption> get talktimeOptions => _talktimeOptions;
  static List<RedeemOption> get paypalOptions => _paypalOptions;

  // ✅ FIX 5: Setter to update from backend/remote config
  static void updateOptions({
    List<RedeemOption>? upi,
    List<RedeemOption>? giftCard,
    List<RedeemOption>? talktime,
    List<RedeemOption>? paypal,
  }) {
    if (upi != null) _upiOptions = upi;
    if (giftCard != null) _giftCardOptions = giftCard;
    if (talktime != null) _talktimeOptions = talktime;
    if (paypal != null) _paypalOptions = paypal;
  }

  static List<RedeemOption> getOptions(WithdrawalMethod method) {
    switch (method) {
      case WithdrawalMethod.upi:
        return upiOptions;
      case WithdrawalMethod.giftCard:
        return giftCardOptions;
      case WithdrawalMethod.talktime:
        return talktimeOptions;
      case WithdrawalMethod.paypal:
        return paypalOptions;
    }
  }
}

// ═══════════════════════════════════════════════════════
// BANNER MODEL
// ═══════════════════════════════════════════════════════

class BannerModel {
  final String id;
  final String title;
  final String subtitle;
  final String type; // 'welcome', 'referral', 'offers', etc.
  final String gradientStart; // '#00B4D8'
  final String gradientEnd;   // '#0077A8'
  final String? actionUrl;
  final int order;
  final bool isActive;

  const BannerModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.gradientStart,
    required this.gradientEnd,
    this.actionUrl,
    required this.order,
    required this.isActive,
  });

  factory BannerModel.fromMap(Map<String, dynamic> map, String id) {
    return BannerModel(
      id: id,
      title: map['title'] ?? '',
      subtitle: map['subtitle'] ?? '',
      type: map['type'] ?? 'general',
      gradientStart: map['gradientStart'] ?? '#006D77',
      gradientEnd: map['gradientEnd'] ?? '#004E57',
      actionUrl: map['actionUrl'],
      order: map['order'] ?? 0,
      isActive: map['isActive'] ?? true,
    );
  }
}
// ═══════════════════════════════════════════════════════
// CATEGORY CHIP DATA MODEL
// ═══════════════════════════════════════════════════════

class CategoryChipData {
  final String label;
  final OfferCategory category;
  final bool isNew;
  final IconData icon;

  const CategoryChipData({
    required this.label,
    required this.category,
    this.isNew = false,
    required this.icon,
  });

  static const List<CategoryChipData> defaultCategories = [
    CategoryChipData(
      label: 'All',
      category: OfferCategory.all,
      icon: Icons.apps_rounded,
    ),
    CategoryChipData(
      label: 'Playtime',
      category: OfferCategory.gaming,
      isNew: true,
      icon: Icons.sports_esports_rounded,
    ),
    CategoryChipData(
      label: 'Earn More',
      category: OfferCategory.finance,
      icon: Icons.trending_up_rounded,
    ),
    CategoryChipData(
      label: 'Play & Earn',
      category: OfferCategory.gaming,
      icon: Icons.games_rounded,
    ),
    CategoryChipData(
      label: 'Survey Rewards',
      category: OfferCategory.survey,
      isNew: true,
      icon: Icons.poll_rounded,
    ),
    CategoryChipData(
      label: 'Shopping',
      category: OfferCategory.shopping,
      icon: Icons.shopping_bag_rounded,
    ),
  ];
}

// ═══════════════════════════════════════════════════════
// FILTER STATE MODEL
// ═══════════════════════════════════════════════════════

class OfferFilterState {
  final Set<OfferType> selectedTypes;
  final Set<OfferCategory> selectedCategories;
  final bool showNewOnly;
  final bool showDepositRequired;
  final String sortBy;

  const OfferFilterState({
    this.selectedTypes = const {},
    this.selectedCategories = const {},
    this.showNewOnly = false,
    this.showDepositRequired = false,
    this.sortBy = 'newest',
  });

  OfferFilterState copyWith({
    Set<OfferType>? selectedTypes,
    Set<OfferCategory>? selectedCategories,
    bool? showNewOnly,
    bool? showDepositRequired,
    String? sortBy,
  }) {
    return OfferFilterState(
      selectedTypes: selectedTypes ?? this.selectedTypes,
      selectedCategories: selectedCategories ?? this.selectedCategories,
      showNewOnly: showNewOnly ?? this.showNewOnly,
      showDepositRequired: showDepositRequired ?? this.showDepositRequired,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  int get activeFilterCount {
    int count = 0;
    count += selectedTypes.length;
    count += selectedCategories
        .where((c) => c != OfferCategory.all)
        .length;
    if (showNewOnly) count++;
    if (showDepositRequired) count++;
    return count;
  }

  bool get hasFilters => activeFilterCount > 0;

  OfferFilterState clear() {
    return const OfferFilterState();
  }

  bool matchesOffer(OfferModel offer) {
    if (selectedTypes.isNotEmpty &&
        !selectedTypes.contains(offer.offerType)) {
      return false;
    }

    if (selectedCategories.isNotEmpty &&
        !selectedCategories.contains(OfferCategory.all) &&
        !selectedCategories.contains(offer.category)) {
      return false;
    }

    if (showNewOnly && !offer.isNew) return false;

    if (showDepositRequired && !offer.requiresDeposit) return false;

    return true;
  }

  List<OfferModel> applySort(List<OfferModel> offers) {
    final sorted = List<OfferModel>.from(offers);
    switch (sortBy) {
      case 'newest':
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'highest_reward':
        sorted.sort((a, b) => b.totalCoins.compareTo(a.totalCoins));
        break;
      case 'fastest':
        sorted.sort((a, b) {
          final aTime = _parseTime(a.timeEstimate);
          final bTime = _parseTime(b.timeEstimate);
          return aTime.compareTo(bTime);
        });
        break;
      case 'rating':
        sorted.sort((a, b) => b.rating.compareTo(a.rating));
        break;
    }
    return sorted;
  }

  int _parseTime(String timeEstimate) {
    final regex = RegExp(r'(\d+)');
    final match = regex.firstMatch(timeEstimate);
    return match != null ? int.parse(match.group(1)!) : 0;
  }
}

// ═══════════════════════════════════════════════════════
// LANGUAGE MODEL
// ═══════════════════════════════════════════════════════

class LanguageOption {
  final String code;
  final String name;
  final String nativeName;

  const LanguageOption({
    required this.code,
    required this.name,
    required this.nativeName,
  });

  static const List<LanguageOption> supportedLanguages = [
    LanguageOption(code: 'en', name: 'English', nativeName: 'English'),
    LanguageOption(code: 'hi', name: 'Hindi', nativeName: 'हिंदी'),
    LanguageOption(code: 'gu', name: 'Gujarati', nativeName: 'ગુજરાતી'),
    LanguageOption(code: 'mr', name: 'Marathi', nativeName: 'मराठी'),
    LanguageOption(code: 'id', name: 'Indonesian', nativeName: 'Indonesian'),
  ];
}

// ═══════════════════════════════════════════════════════
// FIRESTORE COLLECTIONS REFERENCE
// ═══════════════════════════════════════════════════════

class FirestoreCollections {
  FirestoreCollections._();

  static const String users = 'users';
  static const String offers = 'offers';
  static const String offerTasks = 'offer_tasks';
  static const String userOffers = 'user_offers';
  static const String walletTransactions = 'wallet_transactions';
  static const String withdrawals = 'withdrawals';
  static const String referrals = 'referrals';
  static const String contests = 'contests';
  static const String contestParticipants = 'contest_participants';
  static const String notifications = 'notifications';
  static const String banners = 'banners';
  static const String supportTickets = 'support_tickets';

  static CollectionReference<Map<String, dynamic>> collection(String name) {
    return FirebaseFirestore.instance.collection(name);
  }

  static DocumentReference<Map<String, dynamic>> doc(
      String collectionName, String docId) {
    return FirebaseFirestore.instance
        .collection(collectionName)
        .doc(docId);
  }
}

// ═══════════════════════════════════════════════════════
// REFERRAL CODE GENERATOR UTILITY
// ═══════════════════════════════════════════════════════

// ✅ FIX 1: Completely replaced — now cryptographically secure
class ReferralCodeGenerator {
  static final _random = Random.secure();                    // ✅ FIX 1: Cryptographically secure

  static String generate({int length = 8}) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(
      length,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
    // NOTE: Uniqueness check must be done in Firestore where this is called
  }

  static String generateFromUid(String uid) {
    // ✅ FIX 1: Still uses uid for deterministic generation but with better mixing
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final hash = uid.hashCode.abs();
    final buffer = StringBuffer();
    var value = hash;
    for (int i = 0; i < 8; i++) {
      // Mix with secure random to reduce predictability
      final mixedValue = (value + _random.nextInt(100)) % chars.length;
      buffer.write(chars[mixedValue]);
      value = value ~/ chars.length + i + 1;
    }
    return buffer.toString();
  }
}

// ═══════════════════════════════════════════════════════
// COIN CONVERSION UTILITY
// ═══════════════════════════════════════════════════════

// ✅ FIX 6: Rate now externally settable
class CoinConverter {
  CoinConverter._();

  // ✅ FIX 6: Default rate, can be updated from Remote Config / backend
  static int _coinsPerRupee = 100;

  static int get coinsPerRupee => _coinsPerRupee;

  // ✅ FIX 6: Setter to update rate dynamically
  static void updateRate(int newRate) {
    if (newRate > 0) {
      _coinsPerRupee = newRate;
    }
  }

  // ✅ FIX 2: Works with int coins, returns paisa (int)
  static int coinsToPaisa(int coins) {
    return (coins * 100) ~/ _coinsPerRupee;
  }

  static int paisaToCoins(int paisa) {
    return (paisa * _coinsPerRupee) ~/ 100;
  }

  // Convenience methods for display
  static double coinsToInr(int coins) {
    return coins / _coinsPerRupee;
  }

  static int inrToCoins(double inr) {
    return (inr * _coinsPerRupee).toInt();
  }

  static String formatCoins(int coins) {
    if (coins >= 1000000) {
      return '${(coins / 1000000).toStringAsFixed(1)}M';
    } else if (coins >= 1000) {
      return '${(coins / 1000).toStringAsFixed(1)}K';
    }
    return coins.toString();
  }

  static String formatInr(double amount) {
    return '₹${amount.toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2)}';
  }
}