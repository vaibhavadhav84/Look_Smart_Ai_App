import 'package:advisor_app/data/controllers/checkout_controller.dart';
import 'package:advisor_app/data/models/cart_item_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

// This is the main checkout screen where users complete their purchase
// It handles the entire checkout flow: order review, delivery details, and payment
// Supports both online payments (via Razorpay) and cash on delivery (COD)
class CartCheckoutScreen extends StatefulWidget {
  final List<CartItem> cartItems; // List of products user wants to buy

  const CartCheckoutScreen({super.key, required this.cartItems});

  @override
  State<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

// State class that manages the complete checkout process with 3 main steps
// Includes animations, payment processing, form validation, and order creation
// Integrates with Razorpay payment gateway for secure online transactions
class _CartCheckoutScreenState extends State<CartCheckoutScreen>
    with TickerProviderStateMixin {
  // Animation controllers for smooth page transitions and visual effects
  late AnimationController
  _animationController; // Controls overall page animations
  late Animation<double> _fadeAnimation; // Fade-in effect for smooth appearance
  late Animation<Offset> _slideAnimation; // Slide-up effect for elegant entry
  late PageController
  _pageController; // Controls navigation between checkout steps

  // Main controller that handles all checkout logic and business rules
  late CheckoutController
  controller; // Manages checkout state, validation, payments

  // Runs when screen loads - sets up animations, controllers, and payment gateway
  // Initializes Razorpay with success/error handlers and loads user's saved data
  @override
  void initState() {
    super.initState();
    _initAnimations(); // Set up page entry animations
    _pageController = PageController(); // Initialize page navigation controller

    // Initialize checkout controller with all necessary functionality
    controller = CheckoutController();
    controller.initializeRazorpay(
      onSuccess: _handlePaymentSuccess, // Handle successful payments
      onError: _handlePaymentError, // Handle payment failures
      onWallet: _handleExternalWallet, // Handle external wallet selections
    );
    controller.loadUserData(); // Load user's saved delivery details
  }

  // Sets up smooth page entry animations for professional user experience
  // Creates fade and slide effects that make the checkout feel polished
  // Animation timing is optimized to feel natural and responsive
  void _initAnimations() {
    // Main animation controller for coordinating all visual effects
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800), // 0.8 second duration
      vsync: this,
    );

    // Fade animation that gradually shows content from transparent to visible
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut, // Smooth fade curve
    );

    // Slide animation that moves content upward from bottom position
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
        );

    _animationController.forward(); // Start animations immediately
  }

  // Cleans up resources when user leaves checkout to prevent memory leaks
  // Important for app performance and proper resource management
  @override
  void dispose() {
    _animationController.dispose(); // Clean up animations
    _pageController.dispose(); // Clean up page controller
    controller.dispose(); // Clean up checkout controller and Razorpay
    super.dispose();
  }

  // Helper method to update UI when checkout state changes
  // Ensures UI stays synchronized with underlying data changes
  void _updateUI() {
    if (mounted) setState(() {}); // Update UI only if screen is still active
  }

  // Handles successful payment completion from Razorpay gateway
  // Processes the payment response, creates order in database, and shows success
  // Provides proper error handling if order creation fails after payment
  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    try {
      // Process the successful payment and create order records
      await controller.processSuccessfulPayment(
        widget.cartItems, // Items being purchased
        response, // Payment response from Razorpay
        _updateUI, // UI update callback
        () {}, // Additional success callback
      );

      // Show success dialog to user with payment confirmation
      if (mounted) {
        _showSuccessDialog(response.paymentId ?? '');
      }
    } catch (e) {
      // Handle order creation failure even after successful payment
      if (mounted) {
        _showErrorSnackBar('Order creation failed: $e');
      }
    }
  }

  // Handles payment failures and shows appropriate error messages
  // Provides haptic feedback to alert user of the failure
  void _handlePaymentError(PaymentFailureResponse response) {
    HapticFeedback.heavyImpact(); // Strong vibration for error
    _showErrorSnackBar('Payment Failed: ${response.message}');
  }

  // Handles external wallet selection (like Google Pay, PhonePe)
  // Shows informational message about wallet selection
  void _handleExternalWallet(ExternalWalletResponse response) {
    _showInfoSnackBar('External Wallet: ${response.walletName}');
  }

  // Navigates to the next step in checkout flow (Review -> Delivery -> Payment)
  // Updates controller state and smoothly transitions to next page
  void _nextStep() {
    controller.nextStep(_updateUI); // Update controller state
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300), // Smooth transition
      curve: Curves.easeInOut, // Natural animation curve
    );
  }

  // Navigates to previous step in checkout flow with smooth animation
  // Allows user to go back and modify details if needed
  void _previousStep() {
    controller.previousStep(_updateUI); // Update controller state
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300), // Smooth transition
      curve: Curves.easeInOut, // Natural animation curve
    );
  }

  // Processes the final payment based on user's selected payment method
  // Validates delivery details before proceeding with payment
  // Handles both Razorpay online payments and Cash on Delivery orders
  Future<void> _processPayment() async {
    // Validate that user has filled all required delivery information
    if (!controller.validateDeliveryDetails()) {
      _showErrorSnackBar('Please fill in all delivery details');
      return;
    }

    HapticFeedback.lightImpact(); // Provide tactile feedback

    // Process payment based on selected method
    if (controller.selectedPaymentMethod == 'Razorpay') {
      // Open Razorpay payment gateway for online payment
      controller.startRazorpayPayment(widget.cartItems);
    } else {
      // Process Cash on Delivery order
      try {
        await controller.processCODOrder(widget.cartItems, _updateUI);
        if (mounted) {
          _showSuccessDialog('COD Order'); // Show COD success
        }
      } catch (e) {
        _showErrorSnackBar('Order failed: $e');
      }
    }
  }

  // Main build method that creates the complete checkout screen UI
  // Uses gradient background matching app theme and responsive design
  // Includes animations, step indicator, and navigation between pages
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0F2027), // Dark theme background
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            // App's signature gradient theme
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation, // Apply fade animation
            child: SlideTransition(
              position: _slideAnimation, // Apply slide animation
              child: Column(
                children: [
                  _buildAppBar(), // Top navigation bar
                  _buildStepIndicator(
                    controller.currentStep,
                  ), // Progress indicator
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: (index) {
                        // Update controller when user swipes between pages
                      },
                      children: [
                        _buildOrderReviewStep(), // Step 1: Review items and prices
                        _buildDeliveryDetailsStep(), // Step 2: Enter delivery info
                        _buildPaymentStep(), // Step 3: Select payment method
                      ],
                    ),
                  ),
                  _buildBottomNavigation(), // Next/Previous/Place Order buttons
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Builds top navigation bar with back button, title, and security icon
  // Provides clear navigation and reassures users about security
  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Back button to return to cart or previous screen
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.pop(context); // Go back to previous screen
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: const Icon(
                Icons.arrow_back,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          // Checkout title in center
          const Expanded(
            child: Text(
              'Checkout',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          // Security icon to reassure users about secure payment
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: const Icon(Icons.security, color: Colors.green, size: 24),
          ),
        ],
      ),
    );
  }

  // Builds progress indicator showing current step in checkout process
  // Visual guide showing Review -> Delivery -> Payment progression
  // Highlights completed steps and shows user's current position
  Widget _buildStepIndicator(int currentStep) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          _buildStepDot(0, 'Review', Icons.shopping_bag, currentStep),
          _buildStepLine(0, currentStep), // Connecting line
          _buildStepDot(1, 'Delivery', Icons.local_shipping, currentStep),
          _buildStepLine(1, currentStep), // Connecting line
          _buildStepDot(2, 'Payment', Icons.payment, currentStep),
        ],
      ),
    );
  }

  // Builds individual step dot with icon and label
  // Changes color and style based on whether step is completed, current, or upcoming
  Widget _buildStepDot(int step, String label, IconData icon, int currentStep) {
    bool isActive = currentStep >= step; // Check if step is active/completed
    return Expanded(
      child: Column(
        children: [
          // Circular icon container
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: isActive
                  ? LinearGradient(
                      colors: [Colors.orange, Colors.orange.shade700],
                    )
                  : LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.1),
                        Colors.white.withValues(alpha: 0.05),
                      ],
                    ),
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive
                    ? Colors.orange
                    : Colors.white.withValues(alpha: 0.2),
              ),
            ),
            child: Icon(
              icon,
              color: isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.6),
              size: 20,
            ),
          ),
          const SizedBox(height: 8),
          // Step label text
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              color: isActive
                  ? Colors.orange
                  : Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  // Builds connecting line between step dots
  // Shows progress by changing color when step is completed
  Widget _buildStepLine(int step, int currentStep) {
    bool isActive = currentStep > step; // Check if line should be active
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 30),
        decoration: BoxDecoration(
          gradient: isActive
              ? LinearGradient(colors: [Colors.orange, Colors.orange.shade700])
              : LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.2),
                    Colors.white.withValues(alpha: 0.1),
                  ],
                ),
        ),
      ),
    );
  }

  // Builds Step 1: Order Review showing all items and price breakdown
  // Displays cart items with images, quantities, and total calculations
  // Includes taxes, delivery fees, discounts, and final amount
  Widget _buildOrderReviewStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Summary',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          // List all cart items with details
          ...widget.cartItems.map((item) => _buildOrderItem(item)),
          const SizedBox(height: 20),
          // Show price breakdown with all charges
          _buildPriceSummaryCard(),
        ],
      ),
    );
  }

  // Builds individual order item card showing product details
  // Displays product image, name, category, quantity, and total price
  // Handles image loading errors gracefully with fallback icons
  Widget _buildOrderItem(CartItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Product image container
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Colors.white.withValues(alpha: 0.1),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: item.imageUrl.isNotEmpty
                  ? Image.network(
                      item.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.image_not_supported,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    )
                  : Icon(
                      Icons.checkroom, // Default clothing icon
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          // Product details section
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.category} • Qty: ${item.quantity}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          // Total price for this item
          Text(
            '₹${(item.price * item.quantity).toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.orange,
            ),
          ),
        ],
      ),
    );
  }

  // Builds detailed price breakdown card showing all charges and calculations
  // Includes subtotal, delivery fee, tax (GST), discounts, and final total
  // Uses controller methods to calculate all amounts accurately
  Widget _buildPriceSummaryCard() {
    final subtotal = controller.calculateSubtotal(widget.cartItems);
    final deliveryFee = controller.calculateDeliveryFee(subtotal);
    final tax = controller.calculateTax(subtotal);
    final discount = controller.calculateDiscount();
    final total = controller.calculateTotal(widget.cartItems);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Price Breakdown',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          _buildPriceRow('Subtotal', '₹${subtotal.toStringAsFixed(2)}'),
          _buildPriceRow(
            'Delivery Fee',
            deliveryFee == 0 ? 'FREE' : '₹${deliveryFee.toStringAsFixed(2)}',
          ),
          _buildPriceRow('Tax (18% GST)', '₹${tax.toStringAsFixed(2)}'),
          _buildPriceRow('Discount', '-₹${discount.toStringAsFixed(2)}'),
          Divider(height: 24, color: Colors.white.withValues(alpha: 0.3)),
          _buildPriceRow(
            'Total Amount',
            '₹${total.toStringAsFixed(2)}',
            isTotal: true, // Special styling for total amount
          ),
        ],
      ),
    );
  }

  // Helper method to build individual price breakdown rows
  // Creates consistent formatting for all price line items
  // Provides special styling for the total amount row
  Widget _buildPriceRow(String label, String amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 18 : 16,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.8),
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: isTotal ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: isTotal ? Colors.orange : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // Builds Step 2: Delivery Details form for entering shipping information
  // Includes phone number, address selection (Home/Office), and delivery instructions
  // All fields are validated before allowing user to proceed to payment
  Widget _buildDeliveryDetailsStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Delivery Details',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),

          // Phone number input field
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Phone Number',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: controller.phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Enter your phone number',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.orange),
                    ),
                    prefixIcon: Icon(
                      Icons.phone,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Address selection and input section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Delivery Address',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                // Address type selection (Home/Office)
                Row(
                  children: [
                    Expanded(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Radio<String>(
                          value: 'Home',
                          // ignore: deprecated_member_use
                          groupValue: controller.selectedAddress,
                          // ignore: deprecated_member_use
                          onChanged: (value) => controller
                              .updateSelectedAddress(value!, _updateUI),
                          activeColor: Colors.orange,
                        ),
                        title: const Text(
                          'Home',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Radio<String>(
                          value: 'Office',
                          // ignore: deprecated_member_use
                          groupValue: controller.selectedAddress,
                          // ignore: deprecated_member_use
                          onChanged: (value) => controller
                              .updateSelectedAddress(value!, _updateUI),
                          activeColor: Colors.orange,
                        ),
                        title: const Text(
                          'Office',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
                // Complete address input field
                TextField(
                  controller: controller.addressController,
                  maxLines: 3, // Allow multiple lines for full address
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Enter complete address',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.orange),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Optional delivery instructions field
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Delivery Instructions (Optional)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: controller.instructionsController,
                  onChanged: (value) =>
                      controller.updateDeliveryInstructions(value),
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Leave at door, ring bell, etc.',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.orange),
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

  // Builds Step 3: Payment method selection and final order confirmation
  // Offers online payment via Razorpay or Cash on Delivery option
  // Shows final price summary and security assurance for user confidence
  Widget _buildPaymentStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Payment Method',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),

          // Payment method selection section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                // Online payment option (Razorpay)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Radio<String>(
                    value: 'Razorpay',
                    // ignore: deprecated_member_use
                    groupValue: controller.selectedPaymentMethod,
                    // ignore: deprecated_member_use
                    onChanged: (value) => controller
                        .updateSelectedPaymentMethod(value!, _updateUI),
                    activeColor: Colors.orange,
                  ),
                  title: const Text(
                    'Online Payment',
                    style: TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    'Credit/Debit Card, UPI, Net Banking',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  trailing: Icon(
                    Icons.payment,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                Divider(color: Colors.white.withValues(alpha: 0.3)),
                // Cash on Delivery option
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Radio<String>(
                    value: 'COD',
                    // ignore: deprecated_member_use
                    groupValue: controller.selectedPaymentMethod,
                    // ignore: deprecated_member_use
                    onChanged: (value) => controller
                        .updateSelectedPaymentMethod(value!, _updateUI),
                    activeColor: Colors.orange,
                  ),
                  title: const Text(
                    'Cash on Delivery',
                    style: TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    'Pay when you receive the order',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  trailing: Icon(
                    Icons.money,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          _buildPriceSummaryCard(), // Show final price breakdown again
          const SizedBox(height: 20),

          // Security assurance message for user confidence
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.security, color: Colors.green),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your payment information is secured with end-to-end encryption.',
                    style: TextStyle(color: Colors.green, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Builds bottom navigation bar with Previous/Continue/Place Order buttons
  // Dynamically shows appropriate buttons based on current checkout step
  // Handles loading states during payment processing
  Widget _buildBottomNavigation() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Previous button (only shown after first step)
          if (controller.currentStep > 0) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: _previousStep,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Previous',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
          // Main action button (Continue or Place Order)
          Expanded(
            flex: controller.currentStep > 0 ? 1 : 2,
            child: ElevatedButton(
              onPressed: controller.isProcessing
                  ? null // Disable during processing
                  : controller.currentStep == 2
                  ? _processPayment // Final step: process payment
                  : _nextStep, // Earlier steps: continue to next step
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: controller.isProcessing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      controller.currentStep == 2 ? 'Place Order' : 'Continue',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // Shows success dialog when order is placed successfully
  // Displays payment ID and provides option to continue shopping
  // Prevents dismissing dialog to ensure user sees confirmation
  void _showSuccessDialog(String paymentId) {
    showDialog(
      context: context,
      barrierDismissible: false, // User must tap button to close
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 80),
            const SizedBox(height: 16),
            const Text(
              'Order Placed Successfully!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Payment ID: $paymentId',
              style: TextStyle(color: Colors.grey[700]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Return to main screen (home page)
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Continue Shopping',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to show error messages in red snackbar
  // Used for payment failures, validation errors, and other issues
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  // Helper method to show informational messages in default snackbar
  // Used for external wallet selections and other neutral information
  void _showInfoSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
