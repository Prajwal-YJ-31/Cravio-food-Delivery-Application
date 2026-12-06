import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/session_provider.dart';
import '../providers/user_data_provider.dart';
import '../services/api_service.dart';
import '../utils/data_helpers.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({Key? key}) : super(key: key);

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isLoading = true;
  List<dynamic> _cartItems = [];
  String? _error;
  double _total = 0;
  bool _isProcessing = false;
  String? _userAddress;

  @override
  void initState() {
    super.initState();
    _loadCart();
    _loadUserAddress();
  }

  Future<void> _loadUserAddress() async {
    try {
      // First try to get address from UserDataProvider (cached)
      final userDataProvider = context.read<UserDataProvider>();
      if (userDataProvider.currentUser?.address != null && userDataProvider.currentUser!.address!.isNotEmpty) {
        setState(() {
          _userAddress = userDataProvider.currentUser!.address;
          
        });
        return;
      }

      // Fallback: fetch from API if not in cache
      final apiService = CravioApiService();
      final result = await apiService.user.getCurrentUser();
      if (result['success'] == true && result['user'] != null) {
        final address = DataHelpers.getString(result['user'], 'address', defaultValue: '');
        setState(() {
          _userAddress = address.isNotEmpty ? address : 'Delivered to User Address';
        });
      }
    } catch (e) {
      print('Error loading user address: $e');
      setState(() {
        _userAddress = 'Delivered to User Address';
      });
    }
  }

  Future<void> _loadCart() async {
    try {
      final sessionProvider = context.read<SessionProvider>();
      final token = sessionProvider.accessToken;

      if (token == null) {
        setState(() {
          _error = 'Please login first';
          _isLoading = false;
        });
        return;
      }

      final apiService = CravioApiService();
      final result = await apiService.cart.getCart();

      if (result['success'] == true && result['cart'] != null) {
        setState(() {
          _cartItems = DataHelpers.getList(result['cart'], 'items');
          _calculateTotal();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load cart';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  void _calculateTotal() {
    _total = 0;
    for (var item in _cartItems) {
      final price = DataHelpers.getNestedDouble(item, 'menu.price', defaultValue: 0.0);
      final quantity = DataHelpers.getInt(item, 'quantity', defaultValue: 1);
      _total += (price * quantity);
    }
  }

  Future<void> _showCheckoutDialog() async {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your cart is empty')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CheckoutDialog(
        cartItems: _cartItems,
        subtotal: _total,
        deliveryCharge: 0,
        userAddress: _userAddress ?? '',
        onPaymentSuccessful: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Order placed successfully!')),
          );
          _loadCart();
        },
        onError: (error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $error'),
              backgroundColor: Colors.red,
            ),
          );
        },
      ),
    );
  }

  Future<void> _updateQuantity(String menuId, int newQuantity) async {
    if (newQuantity <= 0) {
      _removeItem(menuId);
      return;
    }

    try {
      final apiService = CravioApiService();
      final result = await apiService.cart.updateCartItemQuantity(
        menuId: menuId,
        quantity: newQuantity,
      );

      if (result['success'] == true) {
        // Update local state
        final itemIndex =
            _cartItems.indexWhere((item) => DataHelpers.getNestedString(item, 'menu._id') == menuId);
        if (itemIndex != -1) {
          setState(() {
            _cartItems[itemIndex]['quantity'] = newQuantity;
            _calculateTotal();
          });
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quantity updated')),
        );
      } else {
        if (!mounted) return;
        _cartItems = [];
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Failed to update')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _removeItem(String menuId) async {
    try {
      final apiService = CravioApiService();
      final result = await apiService.cart.removeFromCart(menuId: menuId);

      if (result['success'] == true) {
        setState(() {
          _cartItems.removeWhere((item) => DataHelpers.getNestedString(item, 'menu._id') == menuId);
          _calculateTotal();
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item removed from cart')),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Failed to remove')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Cart'),
          elevation: 0,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Cart'),
          elevation: 0,
        ),
        body: Center(
          child: Text(_error!),
        ),
      );
    }

    if (_cartItems.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Cart'),
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shopping_cart_outlined,
                size: 80,
                color: Colors.grey[300],
              ),
              const SizedBox(height: 16),
              const Text(
                'Your cart is empty',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Add some delicious items to get started',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cart'),
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _cartItems.length,
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final item = _cartItems[index];
                final menu = DataHelpers.getMap(item, 'menu');
                final quantity = DataHelpers.getInt(item, 'quantity', defaultValue: 1);
                final price = DataHelpers.getDouble(menu, 'price', defaultValue: 0.0);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Menu image
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[200],
                        ),
                        child: DataHelpers.getString(menu, 'photo').isNotEmpty
                            ? Image.network(
                                DataHelpers.getString(menu, 'photo'),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.fastfood, color: Colors.grey),
                              )
                            : const Icon(Icons.fastfood, color: Colors.grey),
                      ),
                      const SizedBox(width: 12),
                      // Menu info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DataHelpers.getString(menu, 'name', defaultValue: 'Menu Item'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '₹${price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.teal,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Quantity controls
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey[300]!),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GestureDetector(
                                    onTap: () =>
                                        _updateQuantity(DataHelpers.getNestedString(item, 'menu._id'), quantity - 1),
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      alignment: Alignment.center,
                                      child: const Text(
                                        '-',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.grey[100],
                                    ),
                                    child: Text(
                                      quantity.toString(),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () =>
                                        _updateQuantity(DataHelpers.getNestedString(item, 'menu._id'), quantity + 1),
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      alignment: Alignment.center,
                                      child: const Text(
                                        '+',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.teal,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Total and remove button
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () => _removeItem(item['_id']),
                            child: Icon(
                              Icons.delete_outline,
                              color: Colors.red[900],
                              size: 20,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '₹${(price * quantity).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // Checkout section
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[200]!)),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Price breakdown
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Subtotal',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    Text(
                      '₹${_total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '₹${_total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : _showCheckoutDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      disabledBackgroundColor: Colors.grey[300],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Text(
                            'Proceed to Checkout',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// CHECKOUT DIALOG - Handle checkout and payment
// ============================================================================

class CheckoutDialog extends StatefulWidget {
  final List<dynamic> cartItems;
  final double subtotal;
  final double deliveryCharge;
  final String userAddress;
  final VoidCallback onPaymentSuccessful;
  final Function(String) onError;

  const CheckoutDialog({
    Key? key,
    required this.cartItems,
    required this.subtotal,
    required this.deliveryCharge,
    required this.userAddress,
    required this.onPaymentSuccessful,
    required this.onError,
  }) : super(key: key);

  @override
  State<CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<CheckoutDialog> {
  String? _selectedPaymentType;
  late TextEditingController _amountController;
  bool _isProcessing = false;
  String? _currentStep;

  final Map<String, String> _paymentTypes = {
    'upi': 'UPI',
    'credit_card': 'Credit Card',
    'debit_card': 'Debit Card',
    'wallet': 'Wallet',
  };

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.subtotal.toStringAsFixed(2),
    );
    _selectedPaymentType = 'upi';
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _processCheckout() async {
    if (_selectedPaymentType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a payment type')),
      );
      return;
    }

    if (_amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the amount')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _currentStep = 'Creating order...';
    });

    try {
      final apiService = CravioApiService();
       
    final userDataProvider1 = context.read<UserDataProvider>();
      // Step 1: Create order (checkout)
      final checkoutResult = await apiService.order.checkout(
        address: userDataProvider1.userAddress ?? widget.userAddress,
      );

      if (!mounted) return;

      if (checkoutResult['success'] != true) {
        widget.onError(checkoutResult['message'] ?? 'Checkout failed');
        Navigator.pop(context);
        return;
      }

      final orderId = checkoutResult['order']?['_id'] ?? checkoutResult['orderId'];
      final amount = widget.subtotal;

      setState(() {
        _currentStep = 'Processing payment...';
      });

      // Step 2: Process payment
      final paymentResult = await apiService.order.processPayment(
        orderId: orderId,
        amount: amount,
        paymentType: _selectedPaymentType!.toLowerCase(),
      );

      if (!mounted) return;

      if (paymentResult['success'] == true) {
        setState(() {
          _currentStep = 'Payment successful!';
        });

        // Show success and close dialog
        await Future.delayed(const Duration(milliseconds: 500));

        if (!mounted) return;

        // Close checkout dialog
        Navigator.pop(context);

        // Show success message and callback
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Order placed! Order ID: $orderId'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }

        widget.onPaymentSuccessful();
      } else {
        widget.onError(paymentResult['message'] ?? 'Payment failed');
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      widget.onError(e.toString());
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.subtotal;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.teal, Colors.teal.shade700],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Order Summary',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.userAddress,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Order items preview
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Items (${widget.cartItems.length})',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...widget.cartItems.take(3).map((item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${DataHelpers.getNestedString(item, 'menu.name')} x${DataHelpers.getInt(item, 'quantity', defaultValue: 1)}',
                                  style: const TextStyle(fontSize: 12),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '₹${(DataHelpers.getNestedDouble(item, 'menu.price', defaultValue: 0.0) * DataHelpers.getInt(item, 'quantity', defaultValue: 1)).toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )),
                        if (widget.cartItems.length > 3)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              '+${widget.cartItems.length - 3} more items',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Price breakdown
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Amount',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '₹${widget.subtotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.teal,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Payment type selection
                  const Text(
                    'Payment Method',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButton<String>(
                      value: _selectedPaymentType,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: _paymentTypes.entries
                          .map((entry) => DropdownMenuItem(
                            value: entry.key,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Icon(
                                    _getPaymentIcon(entry.key),
                                    color: Colors.teal,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(entry.value),
                                ],
                              ),
                            ),
                          ))
                          .toList(),
                      onChanged: _isProcessing
                          ? null
                          : (value) {
                            if (value != null) {
                              setState(() {
                                _selectedPaymentType = value;
                              });
                            }
                          },
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Amount input
                  const Text(
                    'Amount (₹)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _amountController,
                    readOnly: _isProcessing,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Enter amount',
                      prefixText: '₹ ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: _isProcessing,
                      fillColor: _isProcessing ? Colors.grey[100] : null,
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: Colors.teal,
                          width: 2,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Processing status
                  if (_isProcessing && _currentStep != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.blue[600]!,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _currentStep!,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.blue[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Buttons
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _isProcessing ? null : () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              side: const BorderSide(color: Colors.grey),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _isProcessing ? null : _processCheckout,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              disabledBackgroundColor: Colors.grey[300],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: _isProcessing
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Text(
                                    'Pay Now',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getPaymentIcon(String type) {
    switch (type) {
      case 'upi':
        return Icons.account_balance_wallet;
      case 'credit_card':
        return Icons.credit_card;
      case 'debit_card':
        return Icons.credit_card;
      case 'wallet':
        return Icons.account_balance_wallet;
      default:
        return Icons.payment;
    }
  }
}
