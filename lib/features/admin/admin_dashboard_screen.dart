import 'package:advisor_app/core/services/auth_service.dart';
import 'package:advisor_app/features/auth/admin/admin_sign_in_screen.dart';
import 'package:advisor_app/features/admin/products/amazon_affiliate_form_page.dart';
import 'package:advisor_app/features/admin/application_data/ai_tool_insights_page.dart';
import 'package:advisor_app/features/admin/application_data/application_data_page.dart';
import 'package:advisor_app/features/admin/application_data/shop_data_page.dart';
import 'package:advisor_app/features/admin/application_data/users_page.dart';
import 'package:advisor_app/features/admin/dashboard/dashboard_page.dart';
import 'package:advisor_app/features/admin/orders/order_history_page.dart';
import 'package:advisor_app/features/admin/reports/admin_reports_page.dart';
import 'package:advisor_app/features/admin/store_owners/store_owner_data_page.dart';
import 'package:flutter/material.dart';

// Main Admin Panel with Amazon Affiliate Integration
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
} // This class is end

// State class for admin dashboard with navigation and menu
class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final AuthService _authService = AuthService();
  int selectedIndex = 0;

  final List<Widget> pages = [
    DashboardPage(),
    ApplicationDataPage(),
    StoreOwnerDataPage(),
    OrdersPage(),
  ];

  final List<String> titles = [
    "Dashboard",
    "Application Data",
    "Storeowner Data",
    "Order History",
  ];

  // Builds main scaffold with drawer and navigation
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[selectedIndex],
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.deepPurple,
      ),
      drawer: Drawer(
        surfaceTintColor: Colors.white,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.deepPurple),
              child: Center(
                child: Text(
                  "Admin Panel",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            _buildDrawerItem(Icons.dashboard, "Dashboard", 0),

            // Application Data Expansion
            ExpansionTile(
              leading: const Icon(Icons.apps),
              title: const Text("Application Data"),
              children: [
                _buildSubMenuItem("Users", const UsersPage()),
                _buildSubMenuItem(
                  "AI Tool Insights",
                  const AIToolInsightsPage(),
                ),
                _buildSubMenuItem("Shop Data", const ShopDataPage()),
              ],
            ),

            _buildDrawerItem(Icons.store, "Storeowner Data", 2),
            _buildDrawerItem(Icons.history, "Order History", 3),

            // Amazon Affiliate Section - NEW!
            ExpansionTile(
              leading: const Icon(Icons.shopping_bag, color: Colors.orange),
              title: const Text("Amazon Affiliate"),
              children: [
                _buildSubMenuItem(
                  "Add Product",
                  const AmazonAffiliateFormPage(),
                ),
                _buildSubMenuItem(
                  "Manage Products",
                  const AmazonProductManagementPage(),
                ),
              ],
            ),

            // Reports Section
            ExpansionTile(
              leading: const Icon(Icons.report),
              title: const Text("Reports"),
              children: [
                _buildSubMenuItem(
                  "User Issues & Features",
                  const AdminReportsPage(),
                ),
              ],
            ),

            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                "Sign Out",
                style: TextStyle(color: Colors.red),
              ),
              onTap: _confirmLogout,
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1300),
          child: pages[selectedIndex],
        ),
      ),
    );
  } // This function is end

  // Handles logout confirmation dialog
  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2C5364),
        title: const Text(
          'Confirm Logout',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to sign out?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.black)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _logout();
    }
  } // This function is end

  // Performs actual logout operation
  Future<void> _logout() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    await _authService.signOut();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => AdminLoginScreenwithEmail()),
      (route) => false,
    );
  } // This function is end

  // Builds drawer menu item with selection state
  Widget _buildDrawerItem(IconData icon, String title, int index) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      selected: selectedIndex == index,
      onTap: () {
        setState(() => selectedIndex = index);
        Navigator.pop(context);
      },
    );
  } // This function is end

  // Builds sub-menu item for expansion tiles
  Widget _buildSubMenuItem(String title, Widget page) {
    return ListTile(
      title: Text("  $title"),
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => page));
      },
    );
  } // This function is end
} // This class is end

// Amazon Product Management Screen - NEW!
class AmazonProductManagementPage extends StatelessWidget {
  const AmazonProductManagementPage({super.key});

  // Builds product management screen with list of products
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manage Amazon Products',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AmazonAffiliateFormPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag, size: 100, color: Colors.orange),
            SizedBox(height: 20),
            Text(
              'Amazon Product Management',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text(
              'View and manage all Amazon affiliate products',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  } // This function is end
} // This class is end
