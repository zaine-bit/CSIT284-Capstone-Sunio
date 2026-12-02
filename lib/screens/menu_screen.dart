import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../data/menu_data.dart';
import '../models/canteen_order.dart';
import '../models/food_item.dart';
import '../services/firestore_service.dart';
import '../services/session_service.dart';
import '../theme/app_colors.dart';
import '../utils/order_rules.dart';
import '../widgets/food_card.dart';
import 'cart_screen.dart';
import 'opening_screen.dart';
import 'order_status_screen.dart';

/// Category chips, animated list (from Firestore), add/remove, floating cart bar.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, required this.studentId});

  final String studentId;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String _category = 'All';
  final Map<String, int> _cart = {}; // item id -> quantity
  bool _cartLoaded = false; // true once the saved cart has been read

  // ----- "your order is ready" alert -----
  StreamSubscription<List<CanteenOrder>>? _ordersSub;
  Set<String>? _lastReady; // null until the first snapshot arrives
  final Set<String> _seenReady = {}; // ready orders the student already saw
  int _unseenReady = 0; // number shown on the badge

  late final Stream<List<FoodItem>> _menuStream =
      FirestoreService.instance.menuStream();

  @override
  void initState() {
    super.initState();
    // First run only: uploads the sample menu if Firestore has no menu yet.
    FirestoreService.instance.seedMenuIfEmpty().catchError((Object e) {
      debugPrint('Menu seed failed: $e');
    });
    _restoreCart();
    _listenForReadyOrders();
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    super.dispose();
  }

  int get _cartCount => _cart.values.fold<int>(0, (a, b) => a + b);

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------- ready-order alert ----------

  void _listenForReadyOrders() {
    _ordersSub = FirestoreService.instance
        .ordersForStudent(widget.studentId)
        .listen((orders) {
      final ready = {for (final o in orders) if (o.isReady) o.id};
      final isFirstLoad = _lastReady == null;
      final newlyReady = ready.difference(_lastReady ?? <String>{});
      _lastReady = ready;

      if (!mounted) return;
      setState(() => _unseenReady = ready.difference(_seenReady).length);

      // Pop up only for orders that became Ready while the app is open
      if (!isFirstLoad && newlyReady.isNotEmpty) {
        _showReadyAlert(newlyReady.length);
      }
    }, onError: (Object e) => debugPrint('Order listener failed: $e'));
  }

  void _showReadyAlert(int count) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentMaterialBanner()
      ..showMaterialBanner(
        MaterialBanner(
          backgroundColor: const Color(0xFF2E9E6B),
          leading: const Icon(Icons.notifications_active_rounded,
              color: Colors.white),
          content: Text(
            count == 1
                ? 'Your order is ready! Pick it up at the counter.'
                : '$count orders are ready! Pick them up at the counter.',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700),
          ),
          actions: [
            TextButton(
              onPressed: () {
                messenger.hideCurrentMaterialBanner();
                _openOrders();
              },
              child:
                  const Text('VIEW', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: messenger.hideCurrentMaterialBanner,
              child: const Text('DISMISS',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
  }

  // ---------- saved cart ----------

  Future<void> _restoreCart() async {
    final saved = await SessionService.loadCart(widget.studentId);
    if (!mounted) return;
    setState(() {
      for (final e in saved.entries) {
        _cart.putIfAbsent(e.key, () => e.value);
      }
      _cartLoaded = true;
    });
  }

  void _persistCart() => SessionService.saveCart(widget.studentId, _cart);

  /// Drops cart items that were deleted or sold out, and trims anything
  /// over the order limits. Runs whenever the menu updates.
  void _pruneCart(List<FoodItem> menu) {
    if (!mounted || _cart.isEmpty || menu.isEmpty) return;
    final sellable = {for (final i in menu) if (i.available) i.id};
    var total = 0;
    final cleaned = <String, int>{};
    for (final e in _cart.entries) {
      if (!sellable.contains(e.key)) continue;
      var qty =
          e.value > OrderRules.maxPerItem ? OrderRules.maxPerItem : e.value;
      final room = OrderRules.maxItemsPerOrder - total;
      if (qty > room) qty = room;
      if (qty <= 0) continue;
      cleaned[e.key] = qty;
      total += qty;
    }
    final same = cleaned.length == _cart.length &&
        cleaned.entries.every((e) => _cart[e.key] == e.value);
    if (same) return;
    setState(() {
      _cart
        ..clear()
        ..addAll(cleaned);
    });
    _persistCart();
    _toast('Some items in your cart are no longer available.');
  }

  // ---------- add / remove ----------

  void _add(FoodItem item) {
    if (!item.available) {
      _toast('${item.name} is sold out.');
      return;
    }
    if (_cartCount >= OrderRules.maxItemsPerOrder) {
      _toast('Max ${OrderRules.maxItemsPerOrder} items per order. '
          'Place this order first, then order again.');
      return;
    }
    if ((_cart[item.id] ?? 0) >= OrderRules.maxPerItem) {
      _toast('You can order up to ${OrderRules.maxPerItem} of the same item.');
      return;
    }
    setState(() => _cart[item.id] = (_cart[item.id] ?? 0) + 1);
    _persistCart();
    if (_cartCount == OrderRules.largeOrderFrom) {
      _toast('Large order: it will take longer to prepare.');
    }
  }

  void _remove(FoodItem item) {
    setState(() {
      final qty = (_cart[item.id] ?? 0) - 1;
      if (qty <= 0) {
        _cart.remove(item.id);
      } else {
        _cart[item.id] = qty;
      }
    });
    _persistCart();
  }

  Future<void> _logout() async {
    ScaffoldMessenger.of(context).clearMaterialBanners();
    await SessionService.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OpeningScreen()),
      (route) => false,
    );
  }

  Future<void> _openCart(List<FoodItem> menu) async {
    final placed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CartScreen(
          studentId: widget.studentId,
          menu: menu,
          cart: _cart, // shared map: edits in the cart show up here too
          onChanged: () {
            setState(() {});
            _persistCart();
          },
        ),
      ),
    );
    if (placed == true && mounted) {
      setState(() => _cart.clear());
      _persistCart();
    }
  }

  Future<void> _openOrders() async {
    ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
    setState(() {
      _seenReady.addAll(_lastReady ?? <String>{});
      _unseenReady = 0;
    });
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderStatusScreen(studentId: widget.studentId),
      ),
    );
    // anything that turned Ready while they were looking counts as seen
    if (!mounted) return;
    setState(() {
      _seenReady.addAll(_lastReady ?? <String>{});
      _unseenReady = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<FoodItem>>(
          stream: _menuStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Could not load the menu.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final menu = snapshot.data!;
            if (_cartLoaded) {
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => _pruneCart(menu));
            }
            final items = _category == 'All'
                ? menu
                : menu.where((i) => i.category == _category).toList();

            return Stack(
              children: [
                Column(
                  children: [
                    _buildHeader(),
                    _buildPickupBanner(),
                    const SizedBox(height: 16),
                    _buildCategoryChips(),
                    const SizedBox(height: 8),
                    Expanded(
                      child: items.isEmpty
                          ? const Center(
                              child: Text(
                                'No items here yet.',
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            )
                          : AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: ListView.builder(
                                // new key = list re-animates on category change
                                key: ValueKey(_category),
                                padding:
                                    const EdgeInsets.fromLTRB(20, 8, 20, 120),
                                itemCount: items.length,
                                itemBuilder: (context, index) {
                                  final item = items[index];
                                  return TweenAnimationBuilder<double>(
                                    tween: Tween<double>(begin: 0, end: 1),
                                    duration: Duration(
                                        milliseconds:
                                            350 + math.min(index, 6) * 70),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, value, child) =>
                                        Opacity(
                                      opacity: value,
                                      child: Transform.translate(
                                        offset: Offset(0, 24 * (1 - value)),
                                        child: child,
                                      ),
                                    ),
                                    child: FoodCard(
                                      item: item,
                                      qty: _cart[item.id] ?? 0,
                                      onAdd: () => _add(item),
                                      onRemove: () => _remove(item),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
                _buildCartBar(menu),
              ],
            );
          },
        ),
      ),
    );
  }

  // ----- greeting + my orders + back button -----
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Student ${widget.studentId}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'What are you\neating today?',
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          Badge(
            isLabelVisible: _unseenReady > 0,
            label: Text('$_unseenReady'),
            backgroundColor: const Color(0xFF2E9E6B),
            child: IconButton.filledTonal(
              onPressed: _openOrders,
              tooltip: 'My orders',
              icon: const Icon(Icons.receipt_long_rounded),
            ),
          ),
          IconButton.filledTonal(
            onPressed: _logout,
            tooltip: 'Change student ID',
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
    );
  }

  // ----- "cash on pickup" reminder -----
  Widget _buildPickupBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(Icons.payments_outlined, color: AppColors.accent),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Pick up at the counter and pay with cash.',
              style: TextStyle(color: AppColors.onPrimary, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  // ----- category chips -----
  Widget _buildCategoryChips() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final name = categories[index];
          final selected = name == _category;
          return GestureDetector(
            onTap: () => setState(() => _category = name),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.card,
                borderRadius: BorderRadius.circular(22),
              ),
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.onPrimary : AppColors.text,
                ),
                child: Text(name),
              ),
            ),
          );
        },
      ),
    );
  }

  // ----- floating cart bar (slides up when cart has items) -----
  Widget _buildCartBar(List<FoodItem> menu) {
    final count = menu.fold<int>(0, (s, i) => s + (_cart[i.id] ?? 0));
    final total =
        menu.fold<int>(0, (s, i) => s + i.price * (_cart[i.id] ?? 0));
    final hasItems = count > 0;

    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: IgnorePointer(
        ignoring: !hasItems,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutBack,
          offset: hasItems ? Offset.zero : const Offset(0, 2),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: hasItems ? 1 : 0,
            child: Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => _openCart(menu),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(scale: anim, child: child),
                          child: Text(
                            '$count',
                            key: ValueKey(count),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'View cart',
                          style: TextStyle(
                            color: AppColors.onPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '₱$total',
                        style: const TextStyle(
                          color: AppColors.onPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}