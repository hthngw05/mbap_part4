enum SubscriptionTier {
  monthly,
  yearly;

  // Helper methods for the enum
  String get displayName {
    switch (this) {
      case SubscriptionTier.monthly:
        return 'Monthly';
      case SubscriptionTier.yearly:
        return 'Yearly';
    }
  }

  double get price {
    switch (this) {
      case SubscriptionTier.monthly:
        return 2.99;
      case SubscriptionTier.yearly:
        return 26.99;
    }
  }

  String get priceString => '\$${price.toStringAsFixed(2)}';

  String get period {
    switch (this) {
      case SubscriptionTier.monthly:
        return 'per month';
      case SubscriptionTier.yearly:
        return 'per year';
    }
  }

  String get description {
    switch (this) {
      case SubscriptionTier.monthly:
        return 'eFit Premium - 1 Month Subscription (\$2.99)';
      case SubscriptionTier.yearly:
        return 'eFit Premium - 12 Month Subscription (\$26.99)';
    }
  }

  int get durationInDays {
    switch (this) {
      case SubscriptionTier.monthly:
        return 30;
      case SubscriptionTier.yearly:
        return 365;
    }
  }
}
