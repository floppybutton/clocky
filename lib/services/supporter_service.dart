import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SupporterTier {
  const SupporterTier({
    required this.productId,
    required this.label,
    required this.fallbackPrice,
    this.isDefault = false,
    this.productDetails,
  });

  final String productId;
  final String label;
  final String fallbackPrice;
  final bool isDefault;
  final ProductDetails? productDetails;

  /// Displays the live localized store price once available, falling back to
  /// [fallbackPrice] when offline or before store products are published.
  String get displayPrice => productDetails?.price ?? fallbackPrice;

  SupporterTier copyWith({ProductDetails? productDetails}) {
    return SupporterTier(
      productId: productId,
      label: label,
      fallbackPrice: fallbackPrice,
      isDefault: isDefault,
      productDetails: productDetails ?? this.productDetails,
    );
  }
}

abstract class ClockyBillingService {
  static const List<SupporterTier> defaultTiers = [
    SupporterTier(
      productId: 'clocky_supporter_tier_1',
      label: 'Standard',
      fallbackPrice: '\$2.99',
      isDefault: true,
    ),
    SupporterTier(
      productId: 'clocky_supporter_tier_2',
      label: 'Kind',
      fallbackPrice: '\$5.00',
    ),
    SupporterTier(
      productId: 'clocky_supporter_tier_3',
      label: 'Generous',
      fallbackPrice: '\$10.00',
    ),
    SupporterTier(
      productId: 'clocky_supporter_tier_4',
      label: 'Champion',
      fallbackPrice: '\$15.00',
    ),
  ];

  static Set<String> get allProductIds =>
      defaultTiers.map((t) => t.productId).toSet();

  bool get isStoreAvailable;
  bool get isPurchasePending;
  List<SupporterTier> get tiers;

  Future<bool> loadCachedUnlock();
  Future<void> init({
    required ValueChanged<bool> onUnlockedChanged,
    required ValueChanged<String?> onStatusMessage,
    required VoidCallback onStateChanged,
  });
  Future<void> buyTier(String productId);
  Future<void> restorePurchases();
  void dispose();
}

class StoreClockyBillingService implements ClockyBillingService {
  static const String _kSupporterUnlocked = 'is_supporter_unlocked';

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;

  bool _isStoreAvailable = false;
  bool _isPurchasePending = false;
  List<SupporterTier> _tiers = ClockyBillingService.defaultTiers;

  ValueChanged<bool>? _onUnlockedChanged;
  ValueChanged<String?>? _onStatusMessage;
  VoidCallback? _onStateChanged;

  @override
  bool get isStoreAvailable => _isStoreAvailable;

  @override
  bool get isPurchasePending => _isPurchasePending;

  @override
  List<SupporterTier> get tiers => List.unmodifiable(_tiers);

  @override
  Future<bool> loadCachedUnlock() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_kSupporterUnlocked) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> init({
    required ValueChanged<bool> onUnlockedChanged,
    required ValueChanged<String?> onStatusMessage,
    required VoidCallback onStateChanged,
  }) async {
    _onUnlockedChanged = onUnlockedChanged;
    _onStatusMessage = onStatusMessage;
    _onStateChanged = onStateChanged;

    if (kIsWeb) return;

    try {
      _purchaseSub = _iap.purchaseStream.listen(
        _handlePurchaseUpdates,
        onError: (_) {
          _isPurchasePending = false;
          _onStatusMessage?.call('Unable to reach the store right now.');
          _onStateChanged?.call();
        },
      );

      _isStoreAvailable = await _iap.isAvailable();
      if (_isStoreAvailable) {
        final response = await _iap.queryProductDetails(
          ClockyBillingService.allProductIds,
        );
        if (response.productDetails.isNotEmpty) {
          final byId = {
            for (final d in response.productDetails) d.id: d,
          };
          _tiers = ClockyBillingService.defaultTiers
              .map((t) => t.copyWith(productDetails: byId[t.productId]))
              .toList();
        }
      }
      _onStateChanged?.call();
    } catch (_) {
      // Safe fallback when running outside Google Play / App Store environments.
      _isStoreAvailable = false;
    }
  }

  @override
  Future<void> buyTier(String productId) async {
    if (!_isStoreAvailable) {
      _onStatusMessage?.call(
        'Store billing is unavailable right now. Make sure Clocky is installed via Google Play or the App Store.',
      );
      _onStateChanged?.call();
      return;
    }

    final tier = _tiers.firstWhere(
      (t) => t.productId == productId,
      orElse: () => _tiers.first,
    );
    final details = tier.productDetails;
    if (details == null) {
      _onStatusMessage?.call(
        'This supporter tier is not live in the store yet. Please check back shortly.',
      );
      _onStateChanged?.call();
      return;
    }

    _isPurchasePending = true;
    _onStatusMessage?.call(null);
    _onStateChanged?.call();

    try {
      final param = PurchaseParam(productDetails: details);
      await _iap.buyNonConsumable(purchaseParam: param);
    } catch (_) {
      _isPurchasePending = false;
      _onStatusMessage?.call('Could not start checkout. Please try again.');
      _onStateChanged?.call();
    }
  }

  @override
  Future<void> restorePurchases() async {
    if (!_isStoreAvailable) {
      _onStatusMessage?.call(
        'Store billing is unavailable right now.',
      );
      _onStateChanged?.call();
      return;
    }
    _isPurchasePending = true;
    _onStatusMessage?.call('Checking for previous purchases...');
    _onStateChanged?.call();
    try {
      await _iap.restorePurchases();
    } catch (_) {
      _isPurchasePending = false;
      _onStatusMessage?.call('Could not restore purchases. Please try again.');
      _onStateChanged?.call();
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> updates) async {
    for (final purchase in updates) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _isPurchasePending = true;
          _onStatusMessage?.call('Finishing your purchase...');
          _onStateChanged?.call();
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (ClockyBillingService.allProductIds.contains(purchase.productID)) {
            await _persistUnlock(true);
            _isPurchasePending = false;
            _onUnlockedChanged?.call(true);
            _onStatusMessage?.call(
              purchase.status == PurchaseStatus.restored
                  ? 'Welcome back! Supporter unlock & CSV export restored.'
                  : 'Thank you for supporting Clocky! CSV export is unlocked forever.',
            );
            _onStateChanged?.call();
          }
        case PurchaseStatus.error:
          _isPurchasePending = false;
          _onStatusMessage?.call(
            purchase.error?.message ?? 'Purchase did not complete.',
          );
          _onStateChanged?.call();
        case PurchaseStatus.canceled:
          _isPurchasePending = false;
          _onStatusMessage?.call(null);
          _onStateChanged?.call();
      }

      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
    }
  }

  Future<void> _persistUnlock(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSupporterUnlocked, value);
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
  }
}

/// Deterministic in-memory billing service for unit & widget tests.
class FakeClockyBillingService implements ClockyBillingService {
  FakeClockyBillingService({
    this.initiallyUnlocked = false,
    this.storeAvailable = true,
  });

  final bool initiallyUnlocked;
  final bool storeAvailable;

  bool _unlocked = false;
  bool _pending = false;
  ValueChanged<bool>? _onUnlockedChanged;
  ValueChanged<String?>? _onStatusMessage;
  VoidCallback? _onStateChanged;

  @override
  bool get isStoreAvailable => storeAvailable;

  @override
  bool get isPurchasePending => _pending;

  @override
  List<SupporterTier> get tiers => ClockyBillingService.defaultTiers;

  @override
  Future<bool> loadCachedUnlock() async {
    _unlocked = initiallyUnlocked;
    return _unlocked;
  }

  @override
  Future<void> init({
    required ValueChanged<bool> onUnlockedChanged,
    required ValueChanged<String?> onStatusMessage,
    required VoidCallback onStateChanged,
  }) async {
    _onUnlockedChanged = onUnlockedChanged;
    _onStatusMessage = onStatusMessage;
    _onStateChanged = onStateChanged;
  }

  @override
  Future<void> buyTier(String productId) async {
    _unlocked = true;
    _pending = false;
    _onUnlockedChanged?.call(true);
    _onStatusMessage?.call(
      'Thank you for supporting Clocky! CSV export is unlocked forever.',
    );
    _onStateChanged?.call();
  }

  @override
  Future<void> restorePurchases() async {
    if (_unlocked) {
      _onUnlockedChanged?.call(true);
      _onStatusMessage?.call(
        'Welcome back! Supporter unlock & CSV export restored.',
      );
    } else {
      _onStatusMessage?.call('No previous supporter purchase found.');
    }
    _onStateChanged?.call();
  }

  @override
  void dispose() {}
}
