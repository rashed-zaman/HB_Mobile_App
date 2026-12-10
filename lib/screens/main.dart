import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/checkout_order.dart';
import '../models/product.dart';
import '../utils/express_than_qty.dart';
import 'payment_screen.dart';          // ← new
import 'quantity_bottom_sheet.dart';
import '../services/pos_shift_status_watcher.dart';
import 'profile_settings_sheet.dart';
import 'search_customer.dart';
import 'search_product.dart';

class CartItem {
  final int? itemId;
  final String name;
  final double price;
  final String? code;
  final String? subGroupName;
  int quantity;

  CartItem({
    this.itemId,
    required this.name,
    required this.price,
    this.code,
    this.subGroupName,
    this.quantity = 1,
  });

  CheckoutLineItem toCheckoutLineItem() => CheckoutLineItem(
        itemId: itemId,
        itemCode: code?.trim().isNotEmpty == true ? code!.trim() : name,
        itemName: name,
        quantity: quantity.toDouble(),
        rate: price,
        thanQty: computeExpressThanQty(
          quantity: quantity.toDouble(),
          subGroupName: subGroupName,
        ),
      );
}

String formatAmount(num value, {bool keepTwoDecimals = false}) {
  final isWhole = value % 1 == 0;
  final raw = keepTwoDecimals || !isWhole
      ? value.toStringAsFixed(2)
      : value.toStringAsFixed(0);
  final parts = raw.split('.');
  var intPart = parts.first;
  final sign = intPart.startsWith('-') ? '-' : '';
  if (sign.isNotEmpty) intPart = intPart.substring(1);

  if (intPart.length > 3) {
    final last3 = intPart.substring(intPart.length - 3);
    var lead = intPart.substring(0, intPart.length - 3);
    final groups = <String>[];
    while (lead.length > 2) {
      groups.insert(0, lead.substring(lead.length - 2));
      lead = lead.substring(0, lead.length - 2);
    }
    if (lead.isNotEmpty) groups.insert(0, lead);
    intPart = '${groups.join(',')},$last3';
  }

  return sign +
      intPart +
      ((parts.length > 1 && (keepTwoDecimals || !isWhole)) ? '.${parts[1]}' : '');
}

class POSScreen extends StatefulWidget {
  const POSScreen({super.key});

  @override
  State<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends State<POSScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _phoneFocusNode = FocusNode();
  final List<CartItem> _cartItems = [];
  Customer? _selectedCustomer;
  final PosShiftStatusWatcher _statusWatcher = PosShiftStatusWatcher.instance;
  String? _nameError;
  String? _phoneError;
  bool _initialKeyboardScheduled = false;

  @override
  void initState() {
    super.initState();
    _statusWatcher.addListener(_onShiftStatusChanged);
    _statusWatcher.refresh();
    _nameController.addListener(_onNameChanged);
    _phoneController.addListener(_onPhoneChanged);
    _nameFocusNode.addListener(_onNameFocusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialKeyboardScheduled) return;
    _initialKeyboardScheduled = true;
    _scheduleInitialKeyboard();
  }

  void _onNameFocusChanged() {
    if (!_nameFocusNode.hasFocus || !mounted) return;
    _showSoftKeyboard();
  }

  void _scheduleInitialKeyboard() {
    final route = ModalRoute.of(context);
    final animation = route?.animation;

    void openKeyboard() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future<void>.delayed(const Duration(milliseconds: 200), () {
          _focusFieldAndShowKeyboard(_nameFocusNode);
        });
      });
    }

    if (animation == null ||
        animation.status == AnimationStatus.completed ||
        animation.status == AnimationStatus.dismissed) {
      openKeyboard();
      return;
    }

    void onRouteAnimationStatus(AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        animation.removeStatusListener(onRouteAnimationStatus);
        openKeyboard();
      }
    }

    animation.addStatusListener(onRouteAnimationStatus);
  }

  Future<void> _showSoftKeyboard() async {
    try {
      await SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    } catch (_) {}
  }

  Future<void> _focusFieldAndShowKeyboard(FocusNode node) async {
    if (!mounted) return;
    FocusScope.of(context).requestFocus(node);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (!mounted || !node.hasFocus) return;
    await _showSoftKeyboard();
    // Retry once — some Android devices ignore the first show call.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted || !node.hasFocus) return;
    await _showSoftKeyboard();
  }

  void _onNameChanged() {
    if (_nameError != null) {
      setState(() => _nameError = null);
    }
  }

  void _onPhoneChanged() {
    if (_phoneError != null) {
      setState(() => _phoneError = null);
    }
  }

  void _onShiftStatusChanged() {
    if (!mounted) return;
    if (_statusWatcher.consumeSettlementAcceptedNotification()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settlement accepted. You can now sign off.'),
          backgroundColor: Color(0xFF15803D),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 5),
        ),
      );
    }
    setState(() {});
  }

  final List<Map<String, dynamic>> _products = [
    {'name': 'Rice (1kg)', 'price': 65.0, 'barcode': '8901234567890'},
    {'name': 'Cooking Oil (1L)', 'price': 185.0, 'barcode': '8901234567891'},
    {'name': 'Sugar (1kg)', 'price': 120.0, 'barcode': '8901234567892'},
    {'name': 'Dal (500g)', 'price': 95.0, 'barcode': '8901234567893'},
    {'name': 'Salt (1kg)', 'price': 40.0, 'barcode': '8901234567894'},
  ];

  List<Map<String, dynamic>> _filteredProducts = [];
  bool _showSuggestions = false;

  double get _totalPayable =>
      _cartItems.fold(0, (sum, item) => sum + item.price * item.quantity);

  int get _totalItems =>
      _cartItems.fold(0, (sum, item) => sum + item.quantity);

  String get _invoiceNumber => _cartItems.isEmpty ? '---' : 'At payment';

  void _onSearchChanged(String value) {
    if (value.isEmpty) {
      setState(() {
        _filteredProducts = [];
        _showSuggestions = false;
      });
      return;
    }
    final results = _products
        .where(
          (p) =>
              p['name'].toString().toLowerCase().contains(value.toLowerCase()) ||
              p['barcode'].toString().contains(value),
        )
        .toList();
    setState(() {
      _filteredProducts = results;
      _showSuggestions = results.isNotEmpty;
    });
  }

  void _addToCart(Map<String, dynamic> product) {
    setState(() {
      final barcode = product['barcode']?.toString() ?? '';
      final existing = _cartItems.firstWhere(
        (item) => barcode.isNotEmpty
            ? item.code == barcode
            : item.name == product['name'],
        orElse: () => CartItem(name: '', price: 0),
      );
      if (existing.name.isNotEmpty) {
        existing.quantity++;
      } else {
        _cartItems.add(CartItem(
          name: product['name'] as String,
          price: (product['price'] as num).toDouble(),
          code: barcode.isEmpty ? null : barcode,
        ));
      }
      _showSuggestions = false;
      _searchController.clear();
      _filteredProducts = [];
    });
  }

  void _addProductFromSearch(Product product, {int quantity = 1}) {
    if (quantity < 1) return;
    setState(() {
      final existing = _cartItems.firstWhere(
        (item) => product.code.isNotEmpty
            ? item.code == product.code
            : item.name == product.name,
        orElse: () => CartItem(name: '', price: 0),
      );
      if (existing.name.isNotEmpty) {
        existing.quantity += quantity;
      } else {
        _cartItems.add(CartItem(
          name: product.name,
          price: product.price,
          code: product.code.isEmpty ? null : product.code,
          itemId: product.itemId,
          subGroupName: product.subGroupName,
          quantity: quantity,
        ));
      }
    });
  }

  void _removeItem(int index) {
    setState(() {
      if (index >= 0 && index < _cartItems.length) {
        _cartItems.removeAt(index);
      }
    });
  }

  void _incrementItem(int index) {
    setState(() {
      if (index >= 0 && index < _cartItems.length) {
        _cartItems[index].quantity++;
      }
    });
  }

  void _decrementItem(int index) {
    setState(() {
      if (index < 0 || index >= _cartItems.length) return;
      if (_cartItems[index].quantity > 1) {
        _cartItems[index].quantity--;
      } else {
        _cartItems.removeAt(index);
      }
    });
  }

  Future<void> _editCartItemQuantity(int index) async {
    if (index < 0 || index >= _cartItems.length) return;
    final item = _cartItems[index];
    final qty = await showQuantitySheet(
      context,
      product: Product(
        name: item.name,
        code: item.code ?? '',
        stock: 0,
        price: item.price,
      ),
      initialQuantity: item.quantity,
      actionText: 'Update item',
      detailsText: item.code != null && item.code!.isNotEmpty
          ? 'Code: ${item.code}'
          : 'Cart item',
    );
    if (!mounted || qty == null) return;
    setState(() => _cartItems[index].quantity = qty);
  }

  // ── Checkout → Loading → PaymentScreen ─────────────────────────────────────
  void _checkout() {
    if (_cartItems.isEmpty) return;

    final walkInName = _nameController.text.trim();
    final walkInPhone = _phoneController.text.trim();

    String? nameError;
    String? phoneError;
    if (walkInName.isEmpty) {
      nameError = 'Please enter customer name';
    }
    if (walkInPhone.isEmpty) {
      phoneError = 'Please enter mobile number';
    }

    if (nameError != null || phoneError != null) {
      setState(() {
        _nameError = nameError;
        _phoneError = phoneError;
      });
      if (nameError != null) {
        _focusFieldAndShowKeyboard(_nameFocusNode);
      } else {
        _focusFieldAndShowKeyboard(_phoneFocusNode);
      }
      return;
    }

    final invoice = _invoiceNumber;
    final items = List<CartItem>.from(_cartItems);
    final lineItems = items.map((e) => e.toCheckoutLineItem()).toList();
    final total = _totalPayable;
    final totalItems = _totalItems;
    final selectedCustomer = _selectedCustomer;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _CheckoutLoadingScreen(
          onComplete: () {
            if (!mounted) return;
            setState(() {
              _cartItems.clear();
              _nameController.clear();
              _phoneController.clear();
              _selectedCustomer = null;
              _nameError = null;
              _phoneError = null;
            });
          },
          destinationBuilder: (onOrderSubmitted) => PaymentScreen(
            invoiceNumber: invoice,
            itemCount: totalItems,
            totalBill: total,
            lineItems: lineItems,
            customer: CheckoutCustomerInfo(
              customerId: selectedCustomer?.id,
              customerCode: selectedCustomer?.code,
              customerName: walkInName.isNotEmpty
                  ? walkInName
                  : selectedCustomer?.name,
              phoneNo: walkInPhone.isNotEmpty
                  ? walkInPhone
                  : selectedCustomer?.phone,
            ),
            onOrderSubmitted: onOrderSubmitted,
          ),
        ),
      ),
    );
  }

  Future<void> _openCustomerSearch() async {
    final customer = await Navigator.of(context).push<Customer>(
      MaterialPageRoute(builder: (_) => const SearchCustomerScreen()),
    );
    if (!mounted || customer == null) return;
    setState(() {
      _selectedCustomer = customer;
      _nameController.text = customer.name;
      _phoneController.text = customer.phone;
      _nameError = null;
      _phoneError = null;
    });
  }

  Future<void> _openProductSearch() async {
    final result =
        await Navigator.of(context).push<({Product product, int quantity})>(
      MaterialPageRoute(builder: (_) => const SearchProductScreen()),
    );
    if (!mounted || result == null) return;
    _addProductFromSearch(result.product, quantity: result.quantity);
  }

  @override
  void dispose() {
    _statusWatcher.removeListener(_onShiftStatusChanged);
    _nameController.removeListener(_onNameChanged);
    _phoneController.removeListener(_onPhoneChanged);
    _nameFocusNode.removeListener(_onNameFocusChanged);
    _nameFocusNode.dispose();
    _phoneFocusNode.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F7),
      body: Column(
        children: [
          _Header(
            invoiceNumber: _invoiceNumber,
            nameController: _nameController,
            phoneController: _phoneController,
            nameFocusNode: _nameFocusNode,
            phoneFocusNode: _phoneFocusNode,
            nameError: _nameError,
            phoneError: _phoneError,
            selectedCustomer: _selectedCustomer,
            onCashCustomerTap: _openCustomerSearch,
            onMenuTap: () => showProfileSettingsSheet(context),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              // Bottom inset is handled by bottomNavigationBar + _BottomBar safe area
              bottom: false,
              left: true,
              right: true,
              minimum: EdgeInsets.zero,
              child: GestureDetector(
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                behavior: HitTestBehavior.translucent,
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const BouncingScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        const Text(
                          'Product Entry',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A2E),
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: _openProductSearch,
                          child: AbsorbPointer(
                            child: _SearchBar(
                              controller: _searchController,
                              onChanged: _onSearchChanged,
                            ),
                          ),
                        ),
                        if (_showSuggestions)
                          _SuggestionsDropdown(
                            products: _filteredProducts,
                            onSelect: _addToCart,
                          ),
                        const SizedBox(height: 16),
                        _cartItems.isEmpty
                            ? const _EmptyState()
                            : _CartList(
                                items: _cartItems,
                                onRemove: _removeItem,
                                onIncrement: _incrementItem,
                                onDecrement: _decrementItem,
                                onTapItem: _editCartItemQuantity,
                              ),
                        const SizedBox(height: 120),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      // Dock above system home-indicator / gesture bar (see _BottomBar SafeArea)
      bottomNavigationBar: _BottomBar(
        totalItems: _totalItems,
        totalPayable: _totalPayable,
        onCheckout: _cartItems.isNotEmpty ? _checkout : null,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────
class _BurgerMenuButton extends StatelessWidget {
  const _BurgerMenuButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            Icons.menu_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String invoiceNumber;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final FocusNode nameFocusNode;
  final FocusNode phoneFocusNode;
  final String? nameError;
  final String? phoneError;
  final Customer? selectedCustomer;
  final VoidCallback onCashCustomerTap;
  final VoidCallback onMenuTap;

  const _Header({
    required this.invoiceNumber,
    required this.nameController,
    required this.phoneController,
    required this.nameFocusNode,
    required this.phoneFocusNode,
    required this.onCashCustomerTap,
    required this.onMenuTap,
    this.nameError,
    this.phoneError,
    this.selectedCustomer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A2E), Color(0xFF3D1A2E)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        top: true,
        bottom: false,
        left: true,
        right: true,
        minimum: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            children: [
              Row(
                children: [
                  _BurgerMenuButton(onTap: onMenuTap),
                  Expanded(
                    child: Text(
                      'Invoice no: $invoiceNumber',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
              const SizedBox(height: 14),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onCashCustomerTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selectedCustomer?.name ?? 'Cash Customer',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1A1A2E),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                selectedCustomer?.code ?? 'Cust-00000',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF8E8E93),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded,
                            color: Color(0xFF8E8E93)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _HeaderField(
                      controller: nameController,
                      focusNode: nameFocusNode,
                      autofocus: true,
                      errorText: nameError,
                      icon: Icons.person_outline_rounded,
                      hint: 'Add name',
                      keyboardType: TextInputType.text,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => phoneFocusNode.requestFocus(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeaderField(
                      controller: phoneController,
                      focusNode: phoneFocusNode,
                      errorText: phoneError,
                      icon: Icons.phone_outlined,
                      hint: 'Mobile number',
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: false, signed: false),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly
                      ],
                      textInputAction: TextInputAction.done,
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

class _HeaderField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? errorText;
  final IconData icon;
  final String hint;
  final TextInputType keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onSubmitted;

  const _HeaderField({
    required this.controller,
    required this.icon,
    required this.hint,
    required this.keyboardType,
    this.focusNode,
    this.autofocus = false,
    this.errorText,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction = TextInputAction.done,
    this.inputFormatters,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        onSubmitted: onSubmitted,
        style:
            const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, size: 18, color: const Color(0xFF8E8E93)),
          hintText: hint,
          hintStyle:
              const TextStyle(fontSize: 14, color: Color(0xFF8E8E93)),
          errorText: errorText,
          errorStyle: const TextStyle(fontSize: 11, height: 1.1),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Search Bar
// ─────────────────────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchBar({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEEEEF0),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 15, color: Color(0xFF1A1A2E)),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search_rounded,
              color: Color(0xFF8E8E93), size: 22),
          hintText: 'Scan or search item...',
          hintStyle:
              TextStyle(fontSize: 15, color: Color(0xFF8E8E93)),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Suggestions Dropdown
// ─────────────────────────────────────────────────────────────
class _SuggestionsDropdown extends StatelessWidget {
  final List<Map<String, dynamic>> products;
  final ValueChanged<Map<String, dynamic>> onSelect;

  const _SuggestionsDropdown(
      {required this.products, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: products.map((p) {
          return InkWell(
            onTap: () => onSelect(p),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F0F5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.inventory_2_outlined,
                        size: 18, color: Color(0xFF3D1A2E)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      p['name'],
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                  ),
                  Text(
                    '৳${p['price'].toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF3D1A2E),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Empty State
// ─────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 320,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5A623),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.inventory_2_rounded,
                      color: Colors.white, size: 38),
                ),
                Positioned(
                  bottom: -6,
                  right: -6,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE53935),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text('0',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'No items added yet',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E)),
            ),
            const SizedBox(height: 8),
            const Text(
              'Search or scan barcode to add products\nto the invoice',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14, color: Color(0xFF8E8E93), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Cart List
// ─────────────────────────────────────────────────────────────
class _CartList extends StatelessWidget {
  final List<CartItem> items;
  final ValueChanged<int> onRemove;
  final ValueChanged<int> onIncrement;
  final ValueChanged<int> onDecrement;
  final ValueChanged<int> onTapItem;

  const _CartList({
    required this.items,
    required this.onRemove,
    required this.onIncrement,
    required this.onDecrement,
    required this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items.asMap().entries.map((entry) {
        final i = entry.key;
        final item = entry.value;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onTapItem(i),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
              decoration: const BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        color: Color(0xFFECECEC), width: 1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Line 1: product name + delete
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF202124),
                            height: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => onRemove(i),
                        child: const Icon(Icons.delete_outline,
                            color: Color(0xFFDA4F45), size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Line 2: code / UOM + qty chip + line total
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                item.code != null && item.code!.isNotEmpty
                                    ? 'Code: ${item.code} | UOM: Pcs'
                                    : 'UOM: Pcs',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF6F7277),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFF2F3F5),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE0E2E6),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  InkWell(
                                    onTap: () => onDecrement(i),
                                    borderRadius: const BorderRadius.horizontal(
                                      left: Radius.circular(14),
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      child: Icon(
                                        Icons.remove,
                                        size: 14,
                                        color: Color(0xFF202124),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Text(
                                      '${item.quantity}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF202124),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => onIncrement(i),
                                    borderRadius: const BorderRadius.horizontal(
                                      right: Radius.circular(14),
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      child: Icon(
                                        Icons.add,
                                        size: 14,
                                        color: Color(0xFF202124),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'TK ${(item.price * item.quantity).toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B1D22),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Bottom Checkout Bar
// ─────────────────────────────────────────────────────────────
class _BottomBar extends StatelessWidget {
  final int totalItems;
  final double totalPayable;
  final VoidCallback? onCheckout;

  const _BottomBar({
    required this.totalItems,
    required this.totalPayable,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    final bool active = onCheckout != null;
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        bottom: true,
        left: true,
        right: true,
        minimum: EdgeInsets.zero,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 24,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Payable ($totalItems Items)',
                      style: const TextStyle(
                          fontSize: 14, color: Color(0xFF8E8E93)),
                    ),
                    Text(
                      '৳ ${formatAmount(totalPayable)}',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: active
                            ? const Color(0xFF1A1A2E)
                            : const Color(0xFF8E8E93),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: onCheckout,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text(
                      'Checkout',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: active
                          ? const Color(0xFF1A1A2E)
                          : const Color(0xFFD1D1D6),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Checkout Loading Screen  (unchanged, but builder-pattern)
// ─────────────────────────────────────────────────────────────

class _CheckoutLoadingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  final Widget Function(VoidCallback onPrint) destinationBuilder;

  const _CheckoutLoadingScreen({
    required this.onComplete,
    required this.destinationBuilder,
  });

  @override
  State<_CheckoutLoadingScreen> createState() =>
      _CheckoutLoadingScreenState();
}

class _CheckoutLoadingScreenState extends State<_CheckoutLoadingScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => widget.destinationBuilder(widget.onComplete),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F3F5),
      body: Column(
        children: [
          _CheckoutTopStripe(),
          const Expanded(child: Center(child: _DotLoader())),
        ],
      ),
    );
  }
}

class _DotLoader extends StatefulWidget {
  const _DotLoader();

  @override
  State<_DotLoader> createState() => _DotLoaderState();
}

class _DotLoaderState extends State<_DotLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final active = (_ctrl.value * 3).floor() % 3;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            return Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: i == active
                    ? const Color(0xFF3B3B3E)
                    : const Color(0xFFD3D3D6),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

class _CheckoutTopStripe extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      height: 44 + topInset,
      padding: EdgeInsets.only(top: topInset),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF0C0A10),
            Color(0xFF132746),
            Color(0xFF1C2439),
          ],
        ),
      ),
    );
  }
}