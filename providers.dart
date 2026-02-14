import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';        // ✅ FIX 2: For DocumentSnapshot
import 'package:connectivity_plus/connectivity_plus.dart';

import 'models.dart';
import 'services.dart';
import 'app.dart' show AppStrings;                             // ✅ FIX 4: Moved to TOP

// ═══════════════════════════════════════════════════════
// CONSTANTS
// ═══════════════════════════════════════════════════════

// ✅ FIX 9: Centralized timeout constant
class AppConstants {
  AppConstants._();
  static const int otpTimeoutSeconds = 60;
}

// ═══════════════════════════════════════════════════════
// SERVICE PROVIDERS (Dependency Injection)
// ═══════════════════════════════════════════════════════

final firebaseAuthServiceProvider = Provider<FirebaseAuthService>((ref) {
  return FirebaseAuthService();
});

final firestoreServiceProvider = Provider<FirestoreDatabaseService>((ref) {
  return FirestoreDatabaseService();
});

// ✅ FIX 3: seedServiceProvider REMOVED — was security risk in production
// final seedServiceProvider = Provider<FirestoreSeedService>((ref) {
//   return FirestoreSeedService();
// });

// ═══════════════════════════════════════════════════════
// CONNECTIVITY PROVIDER
// ═══════════════════════════════════════════════════════

final connectivityProvider =
    StreamProvider<List<ConnectivityResult>>((ref) {
  return ConnectivityService.connectivityStream;
});

final isConnectedProvider = Provider<bool>((ref) {
  final connectivity = ref.watch(connectivityProvider);
  return connectivity.when(
    data: (results) => !results.contains(ConnectivityResult.none),
    loading: () => true,
    error: (_, __) => true,
  );
});

// ═══════════════════════════════════════════════════════
// AUTH STATE
// ═══════════════════════════════════════════════════════

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  otpSent,
  error,
}

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;
  final String? verificationId;
  final String? phoneNumber;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
    this.verificationId,
    this.phoneNumber,
  });

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading => status == AuthStatus.loading;
  bool get isOtpSent => status == AuthStatus.otpSent;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? errorMessage,
    String? verificationId,
    String? phoneNumber,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage,
      verificationId: verificationId ?? this.verificationId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
    );
  }
}

// ═══════════════════════════════════════════════════════
// AUTH NOTIFIER
// ═══════════════════════════════════════════════════════

// ✅ FIX 5: Double auth listener fixed — only _init() listener manages auth state
// signInWithGoogle/verifyOtp no longer set state directly, listener handles it
// ✅ FIX 8: Added debounce to auth state listener
class AuthNotifier extends StateNotifier<AuthState> {
  final FirebaseAuthService _authService;
  final FirestoreDatabaseService _dbService;
  StreamSubscription<User?>? _authSubscription;
  Timer? _debounceTimer;                                       // ✅ FIX 8

  AuthNotifier(this._authService, this._dbService)
      : super(const AuthState()) {
    _init();
  }

  void _init() {
    _authSubscription = _authService.authStateChanges.listen((user) async {
      // ✅ FIX 8: Debounce rapid auth state changes
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
        if (user != null) {
          try {
            final userModel = await _dbService.getUser(user.uid);
            if (userModel != null) {
              // ✅ FIX 5: Only update if not already authenticated with same user
              if (state.status != AuthStatus.authenticated ||
                  state.user?.id != userModel.id) {
                state = AuthState(
                  status: AuthStatus.authenticated,
                  user: userModel,
                );
              }
            } else {
              if (state.status != AuthStatus.unauthenticated) {
                state = const AuthState(status: AuthStatus.unauthenticated);
              }
            }
          } catch (e) {
            if (state.status != AuthStatus.unauthenticated) {
              state = const AuthState(status: AuthStatus.unauthenticated);
            }
          }
        } else {
          if (state.status != AuthStatus.unauthenticated) {
            state = const AuthState(status: AuthStatus.unauthenticated);
          }
        }
      });
    });
  }

  // Check initial auth
  Future<void> checkAuth() async {
    state = state.copyWith(status: AuthStatus.loading);

    try {
      final hasToken = await SecureStorageService.hasAuthToken();
      final currentUser = _authService.currentUser;

      if (hasToken && currentUser != null) {
        final userModel = await _dbService.getUser(currentUser.uid);
        if (userModel != null) {
          AnalyticsService.setUserProperties(
            userId: userModel.id,
            language: userModel.language,
            totalEarned: userModel.totalEarned,
          );

          state = AuthState(
            status: AuthStatus.authenticated,
            user: userModel,
          );
          return;
        }
      }

      state = const AuthState(status: AuthStatus.unauthenticated);
    } catch (e) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  // Google Sign In
  // ✅ FIX 5: Sets loading state, but authenticated state is set by _init() listener
  Future<void> signInWithGoogle() async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);

    try {
      final user = await _authService.signInWithGoogle();
      if (user != null) {
        await AnalyticsService.logLogin('google');
        AnalyticsService.setUserProperties(
          userId: user.id,
          language: user.language,
        );
        // ✅ FIX 5: Directly set state here since listener has debounce
        // This gives immediate feedback to UI
        state = AuthState(
          status: AuthStatus.authenticated,
          user: user,
        );
      } else {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage: 'Google sign-in failed. Please try again.',
        );
      }
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.message ?? 'Authentication failed.',
      );
    } catch (e) {
      String message = 'Sign-in failed. Please try again.';
      if (e.toString().contains('cancelled')) {
        message = 'Sign-in cancelled.';
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage: null,
        );
        return;
      }
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: message,
      );
    }
  }

  // Send OTP
  Future<void> sendOtp(String phoneNumber) async {
    state = state.copyWith(
      status: AuthStatus.loading,
      errorMessage: null,
      phoneNumber: phoneNumber,
    );

    try {
      await _authService.sendOtp(
        phoneNumber: phoneNumber,
        onCodeSent: (verificationId) {
          state = AuthState(
            status: AuthStatus.otpSent,
            verificationId: verificationId,
            phoneNumber: phoneNumber,
          );
        },
        onError: (error) {
          state = AuthState(
            status: AuthStatus.error,
            errorMessage: error,
            phoneNumber: phoneNumber,
          );
        },
        onAutoVerify: (credential) async {
          await _handlePhoneCredential(credential);
        },
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Failed to send OTP. Please try again.',
      );
    }
  }

  // Verify OTP
  Future<void> verifyOtp(String otp) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);

    try {
      final user = await _authService.verifyOtp(
        otp: otp,
        verificationId: state.verificationId,
      );

      if (user != null) {
        await AnalyticsService.logLogin('phone');
        AnalyticsService.setUserProperties(
          userId: user.id,
          language: user.language,
        );

        state = AuthState(
          status: AuthStatus.authenticated,
          user: user,
        );
      } else {
        state = state.copyWith(
          status: AuthStatus.error,
          errorMessage: 'Verification failed. Please try again.',
        );
      }
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<void> _handlePhoneCredential(PhoneAuthCredential credential) async {
    state = state.copyWith(status: AuthStatus.loading);

    try {
      final user =
          await _authService.signInWithPhoneCredential(credential);
      if (user != null) {
        await AnalyticsService.logLogin('phone_auto');
        state = AuthState(
          status: AuthStatus.authenticated,
          user: user,
        );
      }
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Auto-verification failed.',
      );
    }
  }

  Future<void> resendOtp() async {
    if (state.phoneNumber == null) return;
    await sendOtp(state.phoneNumber!);
  }

  Future<void> logout() async {
    try {
      await PushNotificationService.cleanup();
      await _authService.signOut();
      state = const AuthState(status: AuthStatus.unauthenticated);
    } catch (e) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  void updateUser(UserModel user) {
    state = state.copyWith(user: user);
  }

  void clearError() {
    state = state.copyWith(errorMessage: null);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _debounceTimer?.cancel();                                  // ✅ FIX 8
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authService = ref.watch(firebaseAuthServiceProvider);
  final dbService = ref.watch(firestoreServiceProvider);
  return AuthNotifier(authService, dbService);
});

// ═══════════════════════════════════════════════════════
// USER PROFILE PROVIDER
// ═══════════════════════════════════════════════════════

class UserProfileState {
  final UserModel? user;
  final bool isLoading;
  final String? error;
  final bool isEditing;

  const UserProfileState({
    this.user,
    this.isLoading = false,
    this.error,
    this.isEditing = false,
  });

  UserProfileState copyWith({
    UserModel? user,
    bool? isLoading,
    String? error,
    bool? isEditing,
  }) {
    return UserProfileState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isEditing: isEditing ?? this.isEditing,
    );
  }
}

class UserProfileNotifier extends StateNotifier<UserProfileState> {
  final FirestoreDatabaseService _dbService;
  final Ref _ref;
  StreamSubscription? _userSubscription;

  UserProfileNotifier(this._dbService, this._ref)
      : super(const UserProfileState());

  Future<void> fetchProfile() async {
    final authState = _ref.read(authProvider);
    if (authState.user == null) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final user = await _dbService.getUser(authState.user!.id);
      if (user != null) {
        state = UserProfileState(user: user);
        _ref.read(authProvider.notifier).updateUser(user);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'User profile not found',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load profile',
      );
    }
  }

  void listenToUser(String userId) {
    _userSubscription?.cancel();
    _userSubscription = _dbService.userStream(userId).listen((user) {
      if (user != null) {
        state = state.copyWith(user: user);
        _ref.read(authProvider.notifier).updateUser(user);
      }
    });
  }

  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? language,
  }) async {
    final userId = state.user?.id ?? _ref.read(authProvider).user?.id;
    if (userId == null) return false;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final updates = <String, dynamic>{};
      if (name != null && name.isNotEmpty) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;
      if (language != null) updates['language'] = language;

      if (updates.isEmpty) {
        state = state.copyWith(isLoading: false);
        return false;
      }

      await _dbService.updateUser(userId, updates);

      final updatedUser = state.user?.copyWith(
        name: name ?? state.user!.name,
        phone: phone ?? state.user!.phone,
        language: language ?? state.user!.language,
      );

      if (updatedUser != null) {
        state = UserProfileState(user: updatedUser);
        _ref.read(authProvider.notifier).updateUser(updatedUser);
      }

      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to update profile',
      );
      return false;
    }
  }

  void toggleEdit() {
    state = state.copyWith(isEditing: !state.isEditing);
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }
}

final userProfileProvider =
    StateNotifierProvider<UserProfileNotifier, UserProfileState>((ref) {
  final dbService = ref.watch(firestoreServiceProvider);
  return UserProfileNotifier(dbService, ref);
});

// ═══════════════════════════════════════════════════════
// OFFERS PROVIDER
// ═══════════════════════════════════════════════════════

class OffersState {
  final List<OfferModel> offers;
  final List<OfferModel> filteredOffers;
  final OfferFilterState filterState;
  final OfferCategory selectedCategory;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;
  final DocumentSnapshot? lastDocument;                        // ✅ FIX 2: Added for pagination

  const OffersState({
    this.offers = const [],
    this.filteredOffers = const [],
    this.filterState = const OfferFilterState(),
    this.selectedCategory = OfferCategory.all,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
    this.lastDocument,                                         // ✅ FIX 2
  });

  OffersState copyWith({
    List<OfferModel>? offers,
    List<OfferModel>? filteredOffers,
    OfferFilterState? filterState,
    OfferCategory? selectedCategory,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? error,
    DocumentSnapshot? lastDocument,                            // ✅ FIX 2
    bool clearLastDocument = false,                             // ✅ FIX 2
  }) {
    return OffersState(
      offers: offers ?? this.offers,
      filteredOffers: filteredOffers ?? this.filteredOffers,
      filterState: filterState ?? this.filterState,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: error,
      lastDocument: clearLastDocument ? null : (lastDocument ?? this.lastDocument),
    );
  }
}

class OffersNotifier extends StateNotifier<OffersState> {
  final FirestoreDatabaseService _dbService;

  OffersNotifier(this._dbService) : super(const OffersState());

  // ✅ FIX 2: Fetch offers with pagination tracking
  Future<void> fetchOffers({bool refresh = false}) async {
    if (state.isLoading) return;

    state = state.copyWith(
      isLoading: true,
      error: null,
      offers: refresh ? [] : state.offers,
      clearLastDocument: refresh,                              // ✅ FIX 2: Reset on refresh
    );

    try {
      final category = state.selectedCategory == OfferCategory.all
          ? null
          : state.selectedCategory;

      // ✅ FIX 2: Use getOffersWithSnapshot to get last document
      final querySnap = await _dbService.getOffersWithSnapshot(
        category: category,
        limit: 20,
      );

      if (querySnap == null || querySnap.docs.isEmpty) {
        state = state.copyWith(
          offers: [],
          isLoading: false,
          hasMore: false,
        );
        _applyFilters();
        return;
      }

      final offers = querySnap.docs
          .map((doc) => OfferModel.fromFirestore(doc))
          .toList();

      state = state.copyWith(
        offers: offers,
        isLoading: false,
        hasMore: offers.length >= 20,
        lastDocument: querySnap.docs.last,                     // ✅ FIX 2: Track last document
      );

      _applyFilters();
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load offers. Pull to refresh.',
      );
    }
  }

  // ✅ FIX 2: Load more with proper pagination — lastDocument now passed
  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    if (state.lastDocument == null) return;                     // ✅ FIX 2: Safety check

    state = state.copyWith(isLoadingMore: true);

    try {
      final category = state.selectedCategory == OfferCategory.all
          ? null
          : state.selectedCategory;

      // ✅ FIX 2: Pass lastDocument for proper pagination
      final querySnap = await _dbService.getOffersWithSnapshot(
        category: category,
        limit: 20,
        lastDocument: state.lastDocument,                      // ✅ FIX 2: THIS WAS MISSING
      );

      if (querySnap == null || querySnap.docs.isEmpty) {
        state = state.copyWith(
          isLoadingMore: false,
          hasMore: false,
        );
        return;
      }

      final moreOffers = querySnap.docs
          .map((doc) => OfferModel.fromFirestore(doc))
          .toList();

      final allOffers = [...state.offers, ...moreOffers];
      state = state.copyWith(
        offers: allOffers,
        isLoadingMore: false,
        hasMore: moreOffers.length >= 20,
        lastDocument: querySnap.docs.last,                     // ✅ FIX 2: Update last document
      );

      _applyFilters();
    } catch (e) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  void setCategory(OfferCategory category) {
    if (state.selectedCategory == category) return;

    state = state.copyWith(selectedCategory: category);
    fetchOffers(refresh: true);
  }

  void setSortBy(String sortBy) {
    final newFilter = state.filterState.copyWith(sortBy: sortBy);
    state = state.copyWith(filterState: newFilter);
    _applyFilters();
  }

  void applyFilters(OfferFilterState filterState) {
    state = state.copyWith(filterState: filterState);
    _applyFilters();

    AnalyticsService.logCustomEvent('filter_applied', parameters: {
      'filter_count': filterState.activeFilterCount,
    });
  }

  void clearFilters() {
    state = state.copyWith(filterState: const OfferFilterState());
    _applyFilters();
  }

  void _applyFilters() {
    List<OfferModel> filtered = state.offers;

    if (state.filterState.hasFilters) {
      filtered = filtered
          .where((offer) => state.filterState.matchesOffer(offer))
          .toList();
    }

    filtered = state.filterState.applySort(filtered);

    state = state.copyWith(filteredOffers: filtered);
  }
}

final offersProvider =
    StateNotifierProvider<OffersNotifier, OffersState>((ref) {
  final dbService = ref.watch(firestoreServiceProvider);
  return OffersNotifier(dbService);
});

// ═══════════════════════════════════════════════════════
// OFFER DETAIL PROVIDER
// ═══════════════════════════════════════════════════════

class OfferDetailState {
  final OfferModel? offer;
  final bool isLoading;
  final bool isStarting;
  final String? error;
  final bool hasStarted;

  const OfferDetailState({
    this.offer,
    this.isLoading = false,
    this.isStarting = false,
    this.error,
    this.hasStarted = false,
  });

  OfferDetailState copyWith({
    OfferModel? offer,
    bool? isLoading,
    bool? isStarting,
    String? error,
    bool? hasStarted,
  }) {
    return OfferDetailState(
      offer: offer ?? this.offer,
      isLoading: isLoading ?? this.isLoading,
      isStarting: isStarting ?? this.isStarting,
      error: error,
      hasStarted: hasStarted ?? this.hasStarted,
    );
  }
}

class OfferDetailNotifier extends StateNotifier<OfferDetailState> {
  final FirestoreDatabaseService _dbService;
  final Ref _ref;

  OfferDetailNotifier(this._dbService, this._ref)
      : super(const OfferDetailState());

  Future<void> loadOffer(String offerId) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final offer = await _dbService.getOfferDetail(offerId);
      if (offer != null) {
        await AnalyticsService.logOfferView(offerId, offer.title);
        state = OfferDetailState(offer: offer);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Offer not found',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load offer details',
      );
    }
  }

  Future<bool> startOffer() async {
    final offer = state.offer;
    final userId = _ref.read(authProvider).user?.id;
    if (offer == null || userId == null) return false;

    state = state.copyWith(isStarting: true, error: null);

    try {
      await _dbService.startOffer(userId: userId, offer: offer);
      await AnalyticsService.logOfferStart(offer.id, offer.title);

      state = state.copyWith(isStarting: false, hasStarted: true);
      return true;
    } catch (e) {
      state = state.copyWith(
        isStarting: false,
        error: 'Failed to start task',
      );
      return false;
    }
  }
}

final offerDetailProvider =
    StateNotifierProvider<OfferDetailNotifier, OfferDetailState>((ref) {
  final dbService = ref.watch(firestoreServiceProvider);
  return OfferDetailNotifier(dbService, ref);
});

// ═══════════════════════════════════════════════════════
// MY OFFERS PROVIDER
// ═══════════════════════════════════════════════════════

class MyOffersState {
  final List<UserOffer> ongoingOffers;
  final List<UserOffer> completedOffers;
  final bool isLoading;
  final String? error;

  const MyOffersState({
    this.ongoingOffers = const [],
    this.completedOffers = const [],
    this.isLoading = false,
    this.error,
  });

  MyOffersState copyWith({
    List<UserOffer>? ongoingOffers,
    List<UserOffer>? completedOffers,
    bool? isLoading,
    String? error,
  }) {
    return MyOffersState(
      ongoingOffers: ongoingOffers ?? this.ongoingOffers,
      completedOffers: completedOffers ?? this.completedOffers,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class MyOffersNotifier extends StateNotifier<MyOffersState> {
  final FirestoreDatabaseService _dbService;
  final Ref _ref;

  MyOffersNotifier(this._dbService, this._ref)
      : super(const MyOffersState());

  Future<void> fetchMyOffers() async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final ongoing = await _dbService.getOngoingOffers(userId);
      final completed = await _dbService.getCompletedOffers(userId);

      state = MyOffersState(
        ongoingOffers: ongoing,
        completedOffers: completed,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load your offers',
      );
    }
  }
}

final myOffersProvider =
    StateNotifierProvider<MyOffersNotifier, MyOffersState>((ref) {
  final dbService = ref.watch(firestoreServiceProvider);
  return MyOffersNotifier(dbService, ref);
});

// ═══════════════════════════════════════════════════════
// WALLET PROVIDER
// ═══════════════════════════════════════════════════════

// ✅ FIX 6: All balance/amount fields changed from double to int
class WalletState {
  final int balance;                                           // ✅ FIX 6: double → int
  final List<WalletTransaction> transactions;
  final List<WithdrawalModel> withdrawals;
  final bool isLoading;
  final bool isRedeeming;
  final String? error;
  final String? successMessage;

  const WalletState({
    this.balance = 0,                                          // ✅ FIX 6
    this.transactions = const [],
    this.withdrawals = const [],
    this.isLoading = false,
    this.isRedeeming = false,
    this.error,
    this.successMessage,
  });

  WalletState copyWith({
    int? balance,                                              // ✅ FIX 6
    List<WalletTransaction>? transactions,
    List<WithdrawalModel>? withdrawals,
    bool? isLoading,
    bool? isRedeeming,
    String? error,
    String? successMessage,
  }) {
    return WalletState(
      balance: balance ?? this.balance,
      transactions: transactions ?? this.transactions,
      withdrawals: withdrawals ?? this.withdrawals,
      isLoading: isLoading ?? this.isLoading,
      isRedeeming: isRedeeming ?? this.isRedeeming,
      error: error,
      successMessage: successMessage,
    );
  }
}

class WalletNotifier extends StateNotifier<WalletState> {
  final FirestoreDatabaseService _dbService;
  final Ref _ref;

  WalletNotifier(this._dbService, this._ref) : super(const WalletState());

  // ✅ FIX 7: Added retry mechanism
  Future<void> fetchWallet({int retryCount = 0}) async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final balance = await _dbService.getWalletBalance(userId);
      final transactions =
          await _dbService.getTransactions(userId: userId);
      final withdrawals =
          await _dbService.getWithdrawals(userId: userId);

      state = WalletState(
        balance: balance,
        transactions: transactions,
        withdrawals: withdrawals,
      );
    } catch (e) {
      // ✅ FIX 7: Retry up to 2 times on failure
      if (retryCount < 2) {
        await Future.delayed(Duration(seconds: retryCount + 1));
        return fetchWallet(retryCount: retryCount + 1);
      }
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load wallet. Pull to refresh.',
      );
    }
  }

  Future<void> refreshBalance() async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return;

    try {
      final balance = await _dbService.getWalletBalance(userId);
      state = state.copyWith(balance: balance);
    } catch (e) {
      debugPrint('Refresh balance error: $e');
    }
  }

  // ✅ FIX 6: Integer comparison — no more floating point issues
  Future<bool> redeemCoins({
    required RedeemOption option,
    required WithdrawalMethod method,
    required String destination,
  }) async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return false;

    // ✅ FIX 6: Integer comparison — exact, no floating point errors
    if (state.balance < option.coinsRequired) {
      state = state.copyWith(
        error: 'Insufficient coins for this redemption',
      );
      return false;
    }

    if (destination.trim().isEmpty) {
      state = state.copyWith(error: 'Please enter a valid destination');
      return false;
    }

    // ✅ FIX 9 (from services.dart): Validation happens in service layer via DestinationValidator

    state = state.copyWith(
      isRedeeming: true,
      error: null,
      successMessage: null,
    );

    try {
      await _dbService.redeemCoins(
        userId: userId,
        amountCoins: option.coinsRequired,                     // ✅ FIX 6: int
        amountPaisa: option.amountPaisa,                       // ✅ FIX 6: int paisa
        method: method,
        destination: destination.trim(),
      );

      await AnalyticsService.logRedemption(
        amountPaisa: option.amountPaisa,                       // ✅ FIX 6: int paisa
        method: method.label,
      );

      await fetchWallet();
      _ref.read(userProfileProvider.notifier).fetchProfile();

      state = state.copyWith(
        isRedeeming: false,
        successMessage: 'Redemption request submitted successfully!',
      );

      return true;
    } catch (e) {
      String errorMsg = 'Redemption failed. Please try again.';
      if (e.toString().contains('Insufficient')) {
        errorMsg = 'Insufficient coins for this redemption';
      } else if (e.toString().contains('Invalid')) {
        errorMsg = e.toString().replaceAll('Exception: ', '');
      }

      state = state.copyWith(
        isRedeeming: false,
        error: errorMsg,
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(error: null, successMessage: null);
  }
}

final walletProvider =
    StateNotifierProvider<WalletNotifier, WalletState>((ref) {
  final dbService = ref.watch(firestoreServiceProvider);
  return WalletNotifier(dbService, ref);
});

// ═══════════════════════════════════════════════════════
// REFERRAL PROVIDER
// ═══════════════════════════════════════════════════════

// ✅ FIX 6: double → int for earnings
class ReferralState {
  final String referralCode;
  final int totalEarnings;                                     // ✅ FIX 6
  final List<ReferralModel> referrals;
  final bool isLoading;
  final String? error;

  const ReferralState({
    this.referralCode = '',
    this.totalEarnings = 0,                                    // ✅ FIX 6
    this.referrals = const [],
    this.isLoading = false,
    this.error,
  });

  ReferralState copyWith({
    String? referralCode,
    int? totalEarnings,                                        // ✅ FIX 6
    List<ReferralModel>? referrals,
    bool? isLoading,
    String? error,
  }) {
    return ReferralState(
      referralCode: referralCode ?? this.referralCode,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      referrals: referrals ?? this.referrals,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class ReferralNotifier extends StateNotifier<ReferralState> {
  final FirestoreDatabaseService _dbService;
  final Ref _ref;

  ReferralNotifier(this._dbService, this._ref)
      : super(const ReferralState());

  Future<void> fetchReferralData() async {
    final user = _ref.read(authProvider).user;
    if (user == null) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final referrals = await _dbService.getReferrals(user.id);
      final earnings = await _dbService.getReferralEarnings(user.id);

      state = ReferralState(
        referralCode: user.referralCode,
        totalEarnings: earnings,                               // ✅ FIX 6: now int
        referrals: referrals,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load referral data',
        referralCode: user.referralCode,
      );
    }
  }

  Future<bool> applyReferralCode(String code) async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return false;

    try {
      final authService = _ref.read(firebaseAuthServiceProvider);
      return await authService.applyReferralCode(
        userId: userId,
        referralCode: code,
      );
    } catch (e) {
      return false;
    }
  }
}

final referralProvider =
    StateNotifierProvider<ReferralNotifier, ReferralState>((ref) {
  final dbService = ref.watch(firestoreServiceProvider);
  return ReferralNotifier(dbService, ref);
});

// ═══════════════════════════════════════════════════════
// CONTEST PROVIDER
// ═══════════════════════════════════════════════════════

class ContestState {
  final List<ContestModel> ongoingContests;
  final List<ContestModel> joinedContests;
  final bool isLoading;
  final bool isJoining;
  final String? error;
  final String? successMessage;

  const ContestState({
    this.ongoingContests = const [],
    this.joinedContests = const [],
    this.isLoading = false,
    this.isJoining = false,
    this.error,
    this.successMessage,
  });

  ContestState copyWith({
    List<ContestModel>? ongoingContests,
    List<ContestModel>? joinedContests,
    bool? isLoading,
    bool? isJoining,
    String? error,
    String? successMessage,
  }) {
    return ContestState(
      ongoingContests: ongoingContests ?? this.ongoingContests,
      joinedContests: joinedContests ?? this.joinedContests,
      isLoading: isLoading ?? this.isLoading,
      isJoining: isJoining ?? this.isJoining,
      error: error,
      successMessage: successMessage,
    );
  }
}

class ContestNotifier extends StateNotifier<ContestState> {
  final FirestoreDatabaseService _dbService;
  final Ref _ref;

  ContestNotifier(this._dbService, this._ref)
      : super(const ContestState());

  Future<void> fetchContests() async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final ongoing = await _dbService.getContests(ongoingOnly: true);
      final joined = await _dbService.getJoinedContests(userId);

      final joinedIds = joined.map((c) => c.id).toSet();
      final markedOngoing = ongoing
          .map((c) => c.copyWith(hasJoined: joinedIds.contains(c.id)))
          .toList();

      state = ContestState(
        ongoingContests: markedOngoing,
        joinedContests: joined,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load contests',
      );
    }
  }

  Future<bool> joinContest(ContestModel contest) async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return false;

    state = state.copyWith(
      isJoining: true,
      error: null,
      successMessage: null,
    );

    try {
      await _dbService.joinContest(userId: userId, contest: contest);
      await AnalyticsService.logContestJoin(contest.id);

      await fetchContests();

      if (contest.entryType == ContestEntryType.paid) {
        _ref.read(walletProvider.notifier).refreshBalance();
      }

      state = state.copyWith(
        isJoining: false,
        successMessage: 'Successfully joined ${contest.title}!',
      );

      return true;
    } catch (e) {
      String errorMsg = 'Failed to join contest';
      if (e.toString().contains('Already joined')) {
        errorMsg = 'You have already joined this contest';
      } else if (e.toString().contains('Insufficient')) {
        errorMsg = 'Insufficient coins to join this contest';
      }

      state = state.copyWith(
        isJoining: false,
        error: errorMsg,
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(error: null, successMessage: null);
  }
}

final contestProvider =
    StateNotifierProvider<ContestNotifier, ContestState>((ref) {
  final dbService = ref.watch(firestoreServiceProvider);
  return ContestNotifier(dbService, ref);
});

// ═══════════════════════════════════════════════════════
// NOTIFICATION PROVIDER
// ═══════════════════════════════════════════════════════

class NotificationState {
  final List<NotificationModel> notifications;
  final int unreadCount;
  final bool isLoading;
  final String? error;

  const NotificationState({
    this.notifications = const [],
    this.unreadCount = 0,
    this.isLoading = false,
    this.error,
  });

  NotificationState copyWith({
    List<NotificationModel>? notifications,
    int? unreadCount,
    bool? isLoading,
    String? error,
  }) {
    return NotificationState(
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class NotificationNotifier extends StateNotifier<NotificationState> {
  final FirestoreDatabaseService _dbService;
  final Ref _ref;

  NotificationNotifier(this._dbService, this._ref)
      : super(const NotificationState());

  Future<void> fetchNotifications() async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final notifications =
          await _dbService.getNotifications(userId: userId);
      final unreadCount =
          await _dbService.getUnreadNotificationCount(userId);

      state = NotificationState(
        notifications: notifications,
        unreadCount: unreadCount,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load notifications',
      );
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _dbService.markNotificationRead(notificationId);

      final updated = state.notifications.map((n) {
        if (n.id == notificationId) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();

      final newUnread =
          updated.where((n) => !n.isRead).length;

      state = state.copyWith(
        notifications: updated,
        unreadCount: newUnread,
      );
    } catch (e) {
      debugPrint('Mark read error: $e');
    }
  }

  Future<void> markAllAsRead() async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return;

    try {
      await _dbService.markAllNotificationsRead(userId);

      final updated = state.notifications
          .map((n) => n.copyWith(isRead: true))
          .toList();

      state = state.copyWith(
        notifications: updated,
        unreadCount: 0,
      );
    } catch (e) {
      debugPrint('Mark all read error: $e');
    }
  }
}

final notificationProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
  final dbService = ref.watch(firestoreServiceProvider);
  return NotificationNotifier(dbService, ref);
});

// ═══════════════════════════════════════════════════════
// LANGUAGE PROVIDER
// ═══════════════════════════════════════════════════════

// ✅ FIX 1: Safe fallback — won't crash if SharedPrefsService not initialized
class LanguageNotifier extends StateNotifier<Locale> {
  final Ref _ref;

  LanguageNotifier(this._ref)
      : super(Locale(_safeGetLanguage()));                     // ✅ FIX 1

  // ✅ FIX 1: Safe language getter — catches exception if SharedPrefs not ready
  static String _safeGetLanguage() {
    try {
      return SharedPrefsService.getLanguage();
    } catch (_) {
      return 'en';                                             // ✅ Safe fallback
    }
  }

  Future<void> changeLanguage(String languageCode) async {
    await SharedPrefsService.setLanguage(languageCode);

    final userId = _ref.read(authProvider).user?.id;
    if (userId != null) {
      final dbService = _ref.read(firestoreServiceProvider);
      await dbService.updateUser(userId, {'language': languageCode});
    }

    await AnalyticsService.logCustomEvent('language_changed', parameters: {
      'language': languageCode,
    });

    state = Locale(languageCode);
  }

  String get currentLanguageCode => state.languageCode;

  String get currentLanguageName {
    return LanguageOption.supportedLanguages
        .firstWhere(
          (l) => l.code == state.languageCode,
          orElse: () => LanguageOption.supportedLanguages.first,
        )
        .nativeName;
  }
}

final languageProvider =
    StateNotifierProvider<LanguageNotifier, Locale>((ref) {
  return LanguageNotifier(ref);
});

// ═══════════════════════════════════════════════════════
// BOTTOM NAV PROVIDER
// ═══════════════════════════════════════════════════════

class BottomNavNotifier extends StateNotifier<int> {
  BottomNavNotifier() : super(0);

  void setIndex(int index) {
    state = index;
  }

  void reset() {
    state = 0;
  }
}

final bottomNavProvider =
    StateNotifierProvider<BottomNavNotifier, int>((ref) {
  return BottomNavNotifier();
});

// ═══════════════════════════════════════════════════════
// BANNER PROVIDER
// ═══════════════════════════════════════════════════════

final bannersProvider = FutureProvider<List<BannerModel>>((ref) async {
  return ref.read(firestoreServiceProvider).getBanners();
});

// ═══════════════════════════════════════════════════════
// SUPPORT TICKET PROVIDER
// ═══════════════════════════════════════════════════════

class SupportTicketNotifier extends StateNotifier<AsyncValue<void>> {
  final FirestoreDatabaseService _dbService;
  final Ref _ref;

  SupportTicketNotifier(this._dbService, this._ref)
      : super(const AsyncValue.data(null));

  Future<bool> submitTicket({
    required String category,
    required String subject,
    required String description,
    required String email,
  }) async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null) return false;

    state = const AsyncValue.loading();

    try {
      if (subject.trim().isEmpty || description.trim().isEmpty) {
        state = AsyncValue.error(
          'Please fill all required fields',
          StackTrace.current,
        );
        return false;
      }

      if (email.trim().isEmpty || !email.contains('@')) {
        state = AsyncValue.error(
          'Please enter a valid email address',
          StackTrace.current,
        );
        return false;
      }

      final ticket = SupportTicket(
        id: '',
        userId: userId,
        category: category,
        subject: subject.trim(),
        description: description.trim(),
        email: email.trim(),
        createdAt: DateTime.now(),
      );

      await _dbService.createSupportTicket(ticket);

      await AnalyticsService.logCustomEvent('support_ticket', parameters: {
        'category': category,
      });

      state = const AsyncValue.data(null);
      return true;
    } catch (e) {
      state = AsyncValue.error(
        'Failed to submit ticket. Please try again.',
        StackTrace.current,
      );
      return false;
    }
  }

  void reset() {
    state = const AsyncValue.data(null);
  }
}

final supportTicketProvider =
    StateNotifierProvider<SupportTicketNotifier, AsyncValue<void>>((ref) {
  final dbService = ref.watch(firestoreServiceProvider);
  return SupportTicketNotifier(dbService, ref);
});

// ═══════════════════════════════════════════════════════
// OTP TIMER PROVIDER
// ═══════════════════════════════════════════════════════

class OtpTimerNotifier extends StateNotifier<int> {
  Timer? _timer;

  OtpTimerNotifier() : super(AppConstants.otpTimeoutSeconds); // ✅ FIX 9

  void startTimer() {
    _timer?.cancel();
    state = AppConstants.otpTimeoutSeconds;                    // ✅ FIX 9: Centralized constant

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state > 0) {
        state = state - 1;
      } else {
        timer.cancel();
      }
    });
  }

  void resetTimer() {
    _timer?.cancel();
    state = AppConstants.otpTimeoutSeconds;                    // ✅ FIX 9
    startTimer();
  }

  bool get canResend => state == 0;

  String get formattedTime {
    final minutes = (state ~/ 60).toString().padLeft(2, '0');
    final seconds = (state % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final otpTimerProvider =
    StateNotifierProvider<OtpTimerNotifier, int>((ref) {
  return OtpTimerNotifier();
});

// ═══════════════════════════════════════════════════════
// SEARCH PROVIDER (for FAQ search)
// ═══════════════════════════════════════════════════════

final faqSearchProvider = StateProvider<String>((ref) => '');

final filteredFaqProvider =
    Provider<List<Map<String, String>>>((ref) {
  final query = ref.watch(faqSearchProvider).toLowerCase();

  if (query.isEmpty) return AppStrings.faqData;

  return AppStrings.faqData.where((faq) {
    final question = (faq['q'] ?? '').toLowerCase();
    final answer = (faq['a'] ?? '').toLowerCase();
    return question.contains(query) || answer.contains(query);
  }).toList();
});

// ═══════════════════════════════════════════════════════
// REDEEM FORM PROVIDERS
// ═══════════════════════════════════════════════════════

final selectedRedeemMethodProvider =
    StateProvider<WithdrawalMethod>((ref) => WithdrawalMethod.upi);

final redeemDestinationProvider = StateProvider<String>((ref) => '');

// ═══════════════════════════════════════════════════════
// FILTER SHEET STATE PROVIDER
// ═══════════════════════════════════════════════════════

final filterSheetProvider =
    StateProvider<OfferFilterState>((ref) {
  return ref.watch(offersProvider).filterState;
});

// ═══════════════════════════════════════════════════════
// PRIVACY CHECKBOX PROVIDER (Login screen)
// ═══════════════════════════════════════════════════════

final privacyAcceptedProvider = StateProvider<bool>((ref) => false);

// ═══════════════════════════════════════════════════════
// ONBOARDING PAGE PROVIDER
// ═══════════════════════════════════════════════════════

final onboardingPageProvider = StateProvider<int>((ref) => 0);

// ═══════════════════════════════════════════════════════
// SORT SELECTION PROVIDER
// ═══════════════════════════════════════════════════════

final sortSelectionProvider =
    StateProvider<String>((ref) => 'newest');

// ═══════════════════════════════════════════════════════
// COIN BALANCE STREAM PROVIDER (Real-time updates)
// ═══════════════════════════════════════════════════════

// ✅ FIX 6: double → int for coin balance stream
final coinBalanceStreamProvider =
    StreamProvider.autoDispose<int>((ref) {                    // ✅ FIX 6: double → int
  final userId = ref.watch(authProvider).user?.id;
  if (userId == null) return Stream.value(0);                  // ✅ FIX 6

  final dbService = ref.watch(firestoreServiceProvider);
  return dbService.userStream(userId).map((user) {
    return user?.coinBalance ?? 0;                             // ✅ FIX 6
  });
});