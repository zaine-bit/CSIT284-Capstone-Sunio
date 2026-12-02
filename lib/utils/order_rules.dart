/// How big an order can be and how long it takes. Change the numbers here.
class OrderRules {
  static const int maxPerItem = 5; // max of the SAME dish
  static const int maxItemsPerOrder = 10; // hard limit for the whole order
  static const int largeOrderFrom = 6; // 6+ items = "large order" (slower)

  static const int baseMinutes = 5;
  static const int minutesPerItem = 2;
  static const int largeOrderExtraMinutes = 10;

  static bool isLarge(int itemCount) => itemCount >= largeOrderFrom;

  static int estimatedMinutes(int itemCount) {
    final base = baseMinutes + itemCount * minutesPerItem;
    return isLarge(itemCount) ? base + largeOrderExtraMinutes : base;
  }
}