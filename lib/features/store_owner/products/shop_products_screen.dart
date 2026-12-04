// import 'package:advisor_app/controller/shop_controller.dart';
// import 'package:advisor_app/model/shop2_model.dart';
// import 'package:advisor_app/model/shopmodel.dart';
// import 'package:advisor_app/controller/tryoncontroller/product_controller.dart';
// import 'package:advisor_app/view/StoreOwner/userHomefile/imagevirtual_button.dart';
// import 'package:advisor_app/view/StoreOwner/userHomefile/owner_details_dialog.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';

// class ShopproductPage extends StatefulWidget {
//   final Shop? shop;
//   const ShopproductPage({super.key, this.shop});

//   @override
//   State<ShopproductPage> createState() => ShopProductState();
// }

// class ShopProductState extends State<ShopproductPage>
//     with TickerProviderStateMixin {
//   bool _loading = true;
//   Map<String, List<Shopmodel>> _grouped = {};
//   String _selectedCategory = 'All';
//   String _selectedPrice = 'All';
//   String _searchQuery = '';

//   late AnimationController _fadeController;
//   late AnimationController _slideController;
//   late AnimationController _scaleController;
//   late Animation<double> _fadeAnimation;
//   late Animation<Offset> _slideAnimation;
//   late Animation<double> _scaleAnimation;

//   final ScrollController _scrollController = ScrollController();
//   final TextEditingController _searchController = TextEditingController();
//   final ProductController _productController = ProductController();
//   final ShopController _shopController = ShopController();

//   bool _isAppBarCollapsed = false;

//   // Dynamic categories based on actual data
//   List<String> _categories = ['All'];

//   final List<String> _priceRanges = [
//     'All',
//     'Below ₹500',
//     '₹500 - ₹1000',
//     '₹1000 - ₹2000',
//     'Above ₹2000',
//   ];

//   @override
//   void initState() {
//     super.initState();
//     _initAnimations();
//     _loadProducts();
//     _scrollController.addListener(_onScroll);
//   }

//   void _initAnimations() {
//     _fadeController = AnimationController(
//       duration: const Duration(milliseconds: 800),
//       vsync: this,
//     );
//     _slideController = AnimationController(
//       duration: const Duration(milliseconds: 600),
//       vsync: this,
//     );
//     _scaleController = AnimationController(
//       duration: const Duration(milliseconds: 400),
//       vsync: this,
//     );

//     _fadeAnimation = CurvedAnimation(
//       parent: _fadeController,
//       curve: Curves.easeInOut,
//     );
//     _slideAnimation = Tween<Offset>(
//       begin: const Offset(0.0, 0.3),
//       end: Offset.zero,
//     ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));
//     _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
//       CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
//     );

//     _fadeController.forward();
//     _slideController.forward();
//     _scaleController.forward();
//   }

//   void _onScroll() {
//     const double threshold = 100.0;
//     final bool collapsed =
//         _scrollController.hasClients && _scrollController.offset > threshold;

//     if (collapsed != _isAppBarCollapsed) {
//       setState(() {
//         _isAppBarCollapsed = collapsed;
//       });
//     }
//   }

//   @override
//   void dispose() {
//     _fadeController.dispose();
//     _slideController.dispose();
//     _scaleController.dispose();
//     _scrollController.dispose();
//     _searchController.dispose();
//     super.dispose();
//   }

//   Future<void> _loadProducts() async {
//     setState(() => _loading = true);
//     try {
//       final shopId = widget.shop?.id;
//       if (shopId == null) {
//         _grouped = {};
//         return;
//       }

//       await Future.delayed(const Duration(milliseconds: 500));

//       final snap = await FirebaseFirestore.instance
//           .collection('shops')
//           .doc(shopId)
//           .collection('products')
//           .orderBy('createdAt', descending: true)
//           .get();

//       final products = snap.docs
//           .map((d) => Shopmodel.fromFirestore(d.data(), d.id))
//           .toList();

//       final Map<String, List<Shopmodel>> g = {};
//       Set<String> categorySet = {'All'};

//       for (var p in products) {
//         final key = (p.itemType.isNotEmpty) ? p.itemType : 'Uncategorized';
//         g.putIfAbsent(key, () => []).add(p);
//         categorySet.add(key);
//       }

//       setState(() {
//         _grouped = g;
//         _categories = categorySet.toList();
//       });
//     } catch (e) {
//       debugPrint('loadProducts error: $e');
//     } finally {
//       setState(() => _loading = false);
//     }
//   }

//   List<Shopmodel> get _filteredProducts {
//     List<Shopmodel> allProducts = [];

//     // Category filter
//     if (_selectedCategory == 'All') {
//       allProducts = _grouped.values.expand((x) => x).toList();
//     } else {
//       allProducts = _grouped[_selectedCategory] ?? [];
//     }

//     // Search filter
//     if (_searchQuery.isNotEmpty) {
//       allProducts = allProducts
//           .where(
//             (p) =>
//                 p.itemBrand.toLowerCase().contains(
//                   _searchQuery.toLowerCase(),
//                 ) ||
//                 p.itemDescription.toLowerCase().contains(
//                   _searchQuery.toLowerCase(),
//                 ) ||
//                 p.itemType.toLowerCase().contains(_searchQuery.toLowerCase()),
//           )
//           .toList();
//     }

//     // Price filter
//     if (_selectedPrice != 'All') {
//       allProducts = allProducts.where((p) {
//         final price = double.tryParse(p.itemPrice) ?? 0;
//         switch (_selectedPrice) {
//           case 'Below ₹500':
//             return price < 500;
//           case '₹500 - ₹1000':
//             return price >= 500 && price <= 1000;
//           case '₹1000 - ₹2000':
//             return price >= 1000 && price <= 2000;
//           case 'Above ₹2000':
//             return price > 2000;
//           default:
//             return true;
//         }
//       }).toList();
//     }

//     return allProducts;
//   }

//   @override
//   Widget build(BuildContext context) {
//     final screenSize = MediaQuery.of(context).size;
//     final isLarge = screenSize.width > 600;

//     return Scaffold(
//       backgroundColor: const Color(0xff0F2027),
//       body: Stack(
//         children: [
//           // Background gradient
//           Container(
//             decoration: const BoxDecoration(
//               gradient: LinearGradient(
//                 colors: [
//                   Color(0xff0F2027),
//                   Color(0xff203A43),
//                   Color(0xff2C5364),
//                 ],
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//               ),
//             ),
//           ),

//           // Main content
//           CustomScrollView(
//             controller: _scrollController,
//             physics: const BouncingScrollPhysics(),
//             slivers: [
//               _buildSliverAppBar(isLarge),
//               SliverToBoxAdapter(
//                 child: FadeTransition(
//                   opacity: _fadeAnimation,
//                   child: SlideTransition(
//                     position: _slideAnimation,
//                     child: Column(
//                       children: [
//                         _buildShopProfile(isLarge),
//                         _buildActionButtons(isLarge),
//                         _buildShopStats(isLarge),
//                         _buildSearchBar(isLarge),
//                         _buildCategoryTabs(isLarge),
//                         _buildPriceFilter(isLarge),
//                         _buildProductsSection(isLarge),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSliverAppBar(bool isLarge) {
//     return SliverAppBar(
//       expandedHeight: 120,
//       floating: false,
//       pinned: true,
//       elevation: 0,
//       backgroundColor: Colors.transparent,
//       systemOverlayStyle: SystemUiOverlayStyle.light,
//       leading: Container(
//         margin: const EdgeInsets.all(8),
//         decoration: BoxDecoration(
//           color: Colors.black.withValues(alpha: 0.3),
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//         ),
//         child: IconButton(
//           icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
//           onPressed: () => Navigator.pop(context),
//         ),
//       ),
//       actions: [
//         Container(
//           margin: const EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: Colors.black.withValues(alpha: 0.3),
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//           ),
//           child: IconButton(
//             icon: const Icon(Icons.share_outlined, color: Colors.white),
//             onPressed: () {
//               HapticFeedback.lightImpact();
//               _shareShop();
//             },
//           ),
//         ),
//         Container(
//           margin: const EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: Colors.black.withValues(alpha: 0.3),
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//           ),
//           child: IconButton(
//             icon: const Icon(Icons.favorite_border, color: Colors.white),
//             onPressed: () {
//               HapticFeedback.lightImpact();
//               _toggleFavorite();
//             },
//           ),
//         ),
//       ],
//       flexibleSpace: FlexibleSpaceBar(
//         background: Container(
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               colors: [Colors.black.withValues(alpha: 0.3), Colors.transparent],
//               begin: Alignment.topCenter,
//               end: Alignment.bottomCenter,
//             ),
//           ),
//         ),
//         title: _isAppBarCollapsed
//             ? Text(
//                 widget.shop?.name ?? 'Shop',
//                 style: const TextStyle(
//                   color: Colors.white,
//                   fontWeight: FontWeight.bold,
//                   fontSize: 18,
//                 ),
//               )
//             : null,
//         centerTitle: true,
//       ),
//     );
//   }

//   Widget _buildShopProfile(bool isLarge) {
//     return ScaleTransition(
//       scale: _scaleAnimation,
//       child: Container(
//         margin: EdgeInsets.all(isLarge ? 24 : 16),
//         padding: EdgeInsets.all(isLarge ? 24 : 20),
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(24),
//           gradient: LinearGradient(
//             colors: [
//               Colors.white.withValues(alpha: 0.1),
//               Colors.white.withValues(alpha: 0.05),
//             ],
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//           ),
//           border: Border.all(
//             color: Colors.white.withValues(alpha: 0.2),
//             width: 1,
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withValues(alpha: 0.2),
//               blurRadius: 20,
//               offset: const Offset(0, 8),
//             ),
//           ],
//         ),
//         child: Row(
//           children: [
//             Hero(
//               tag: 'shop-${widget.shop?.id}',
//               child: Container(
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   border: Border.all(color: Colors.white, width: 3),
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.black.withValues(alpha: 0.3),
//                       blurRadius: 15,
//                       offset: const Offset(0, 5),
//                     ),
//                   ],
//                 ),
//                 child: CircleAvatar(
//                   radius: isLarge ? 50 : 40,
//                   backgroundColor: Colors.grey[300],
//                   backgroundImage: NetworkImage(
//                     (widget.shop?.image != null &&
//                             widget.shop!.image.isNotEmpty)
//                         ? widget.shop!.image
//                         : 'https://via.placeholder.com/150',
//                   ),
//                 ),
//               ),
//             ),
//             SizedBox(width: isLarge ? 20 : 16),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     widget.shop?.name ?? 'Shop Name',
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: isLarge ? 24 : 20,
//                       fontWeight: FontWeight.bold,
//                       letterSpacing: 0.5,
//                     ),
//                   ),
//                   SizedBox(height: isLarge ? 8 : 6),
//                   Row(
//                     children: [
//                       Icon(
//                         Icons.location_on_outlined,
//                         color: Colors.white70,
//                         size: isLarge ? 18 : 16,
//                       ),
//                       const SizedBox(width: 4),
//                       Expanded(
//                         child: Text(
//                           widget.shop?.city ?? 'Location',
//                           style: TextStyle(
//                             color: Colors.white70,
//                             fontSize: isLarge ? 14 : 12,
//                             fontWeight: FontWeight.w400,
//                           ),
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ),
//                     ],
//                   ),
//                   SizedBox(height: isLarge ? 8 : 6),
//                   Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 8,
//                           vertical: 4,
//                         ),
//                         decoration: BoxDecoration(
//                           color: Colors.green,
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             const Icon(
//                               Icons.star,
//                               color: Colors.white,
//                               size: 14,
//                             ),
//                             const SizedBox(width: 4),
//                             Text(
//                               '4.8',
//                               style: TextStyle(
//                                 color: Colors.white,
//                                 fontSize: isLarge ? 12 : 10,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 8,
//                           vertical: 4,
//                         ),
//                         decoration: BoxDecoration(
//                           color: widget.shop?.time == 'Open'
//                               ? Colors.green
//                               : Colors.red,
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: Text(
//                           widget.shop?.time ?? 'Closed',
//                           style: TextStyle(
//                             color: Colors.white,
//                             fontSize: isLarge ? 12 : 10,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildActionButtons(bool isLarge) {
//     return Padding(
//       padding: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
//       child: Row(
//         children: [
//           Expanded(
//             child: _buildActionButton(
//               'Follow',
//               Icons.person_add_outlined,
//               const Color(0xff4285F4),
//               isLarge,
//               () => _followShop(),
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: _buildActionButton(
//               'Message',
//               Icons.chat_bubble_outline,
//               const Color(0xff34A853),
//               isLarge,
//               () => _messageShop(),
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: _buildActionButton(
//               'Contact',
//               Icons.phone_outlined,
//               const Color(0xffFF6B35),
//               isLarge,
//               () => _contactShop(),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildActionButton(
//     String text,
//     IconData icon,
//     Color color,
//     bool isLarge,
//     VoidCallback onTap,
//   ) {
//     return Container(
//       height: isLarge ? 50 : 44,
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(16),
//         gradient: LinearGradient(
//           colors: [color, color.withValues(alpha: 0.8)],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: color.withValues(alpha: 0.3),
//             blurRadius: 10,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           borderRadius: BorderRadius.circular(16),
//           onTap: () {
//             HapticFeedback.lightImpact();
//             onTap();
//           },
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(icon, color: Colors.white, size: isLarge ? 20 : 18),
//               const SizedBox(width: 8),
//               Text(
//                 text,
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: isLarge ? 16 : 14,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildShopStats(bool isLarge) {
//     final totalProducts = _grouped.values.expand((x) => x).length;

//     return Container(
//       margin: EdgeInsets.all(isLarge ? 24 : 16),
//       padding: EdgeInsets.all(isLarge ? 20 : 16),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(20),
//         gradient: LinearGradient(
//           colors: [
//             Colors.white.withValues(alpha: 0.1),
//             Colors.white.withValues(alpha: 0.05),
//           ],
//         ),
//         border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.1),
//             blurRadius: 15,
//             offset: const Offset(0, 5),
//           ),
//         ],
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceAround,
//         children: [
//           _buildStatItem(
//             'Products',
//             '$totalProducts',
//             Icons.inventory_2_outlined,
//             isLarge,
//           ),
//           _buildStatDivider(),
//           _buildStatItem('Followers', '2.5K', Icons.people_outline, isLarge),
//           _buildStatDivider(),
//           _buildStatItem('Rating', '4.8', Icons.star_outline, isLarge),
//         ],
//       ),
//     );
//   }

//   Widget _buildStatItem(
//     String label,
//     String value,
//     IconData icon,
//     bool isLarge,
//   ) {
//     return Column(
//       children: [
//         Container(
//           padding: const EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: Colors.white.withValues(alpha: 0.1),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Icon(icon, color: Colors.white, size: isLarge ? 24 : 20),
//         ),
//         SizedBox(height: isLarge ? 8 : 6),
//         Text(
//           value,
//           style: TextStyle(
//             color: Colors.white,
//             fontSize: isLarge ? 20 : 16,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         Text(
//           label,
//           style: TextStyle(
//             color: Colors.white70,
//             fontSize: isLarge ? 12 : 10,
//             fontWeight: FontWeight.w400,
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildStatDivider() {
//     return Container(
//       height: 40,
//       width: 1,
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [
//             Colors.transparent,
//             Colors.white.withValues(alpha: 0.3),
//             Colors.transparent,
//           ],
//           begin: Alignment.topCenter,
//           end: Alignment.bottomCenter,
//         ),
//       ),
//     );
//   }

//   Widget _buildSearchBar(bool isLarge) {
//     return Container(
//       margin: EdgeInsets.symmetric(
//         horizontal: isLarge ? 24 : 16,
//         vertical: isLarge ? 16 : 12,
//       ),
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       decoration: BoxDecoration(
//         color: Colors.white.withValues(alpha: 0.1),
//         borderRadius: BorderRadius.circular(25),
//         border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//       ),
//       child: TextField(
//         controller: _searchController,
//         style: const TextStyle(color: Colors.white),
//         decoration: InputDecoration(
//           hintText: 'Search products...',
//           hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
//           border: InputBorder.none,
//           prefixIcon: Icon(
//             Icons.search,
//             color: Colors.white.withValues(alpha: 0.6),
//           ),
//           suffixIcon: _searchQuery.isNotEmpty
//               ? IconButton(
//                   icon: Icon(
//                     Icons.clear,
//                     color: Colors.white.withValues(alpha: 0.6),
//                   ),
//                   onPressed: () {
//                     _searchController.clear();
//                     setState(() {
//                       _searchQuery = '';
//                     });
//                   },
//                 )
//               : null,
//         ),
//         onChanged: (value) {
//           setState(() {
//             _searchQuery = value;
//           });
//         },
//       ),
//     );
//   }

//   Widget _buildCategoryTabs(bool isLarge) {
//     return Container(
//       height: isLarge ? 60 : 50,
//       margin: EdgeInsets.symmetric(vertical: isLarge ? 16 : 12),
//       child: ListView.builder(
//         scrollDirection: Axis.horizontal,
//         padding: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
//         itemCount: _categories.length,
//         itemBuilder: (context, index) {
//           final category = _categories[index];
//           final isSelected = category == _selectedCategory;

//           return AnimatedContainer(
//             duration: const Duration(milliseconds: 300),
//             margin: const EdgeInsets.only(right: 12),
//             child: GestureDetector(
//               onTap: () {
//                 HapticFeedback.selectionClick();
//                 setState(() {
//                   _selectedCategory = category;
//                 });
//               },
//               child: Container(
//                 padding: EdgeInsets.symmetric(
//                   horizontal: isLarge ? 24 : 20,
//                   vertical: isLarge ? 12 : 10,
//                 ),
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(25),
//                   gradient: isSelected
//                       ? const LinearGradient(
//                           colors: [Color(0xff4285F4), Color(0xff0F9D58)],
//                         )
//                       : null,
//                   color: isSelected
//                       ? null
//                       : Colors.white.withValues(alpha: 0.1),
//                   border: Border.all(
//                     color: isSelected
//                         ? Colors.transparent
//                         : Colors.white.withValues(alpha: 0.3),
//                   ),
//                   boxShadow: isSelected
//                       ? [
//                           BoxShadow(
//                             color: const Color(
//                               0xff4285F4,
//                             ).withValues(alpha: 0.3),
//                             blurRadius: 10,
//                             offset: const Offset(0, 4),
//                           ),
//                         ]
//                       : null,
//                 ),
//                 child: Text(
//                   category,
//                   style: TextStyle(
//                     color: Colors.white,
//                     fontSize: isLarge ? 16 : 14,
//                     fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
//                   ),
//                 ),
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildPriceFilter(bool isLarge) {
//     return Container(
//       margin: EdgeInsets.symmetric(
//         horizontal: isLarge ? 24 : 16,
//         vertical: isLarge ? 8 : 6,
//       ),
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       decoration: BoxDecoration(
//         color: Colors.white.withValues(alpha: 0.1),
//         borderRadius: BorderRadius.circular(15),
//         border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//       ),
//       child: DropdownButtonHideUnderline(
//         child: DropdownButton<String>(
//           value: _selectedPrice,
//           isExpanded: true,
//           dropdownColor: const Color(0xff203A43),
//           style: const TextStyle(color: Colors.white),
//           icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
//           items: _priceRanges.map((String range) {
//             return DropdownMenuItem<String>(
//               value: range,
//               child: Text(range, style: const TextStyle(color: Colors.white)),
//             );
//           }).toList(),
//           onChanged: (String? newValue) {
//             if (newValue != null) {
//               setState(() {
//                 _selectedPrice = newValue;
//               });
//             }
//           },
//         ),
//       ),
//     );
//   }

//   Widget _buildProductsSection(bool isLarge) {
//     if (_loading) {
//       return _buildLoadingGrid(isLarge);
//     }

//     final filteredProducts = _filteredProducts;

//     if (filteredProducts.isEmpty) {
//       return _buildEmptyState(isLarge);
//     }

//     return Padding(
//       padding: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
//       child: GridView.builder(
//         shrinkWrap: true,
//         physics: const NeverScrollableScrollPhysics(),
//         gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
//           crossAxisCount: isLarge ? 4 : 2,
//           childAspectRatio: 0.75,
//           crossAxisSpacing: isLarge ? 16 : 12,
//           mainAxisSpacing: isLarge ? 16 : 12,
//         ),
//         itemCount: filteredProducts.length,
//         itemBuilder: (context, index) {
//           final product = filteredProducts[index];
//           return TweenAnimationBuilder(
//             duration: Duration(milliseconds: 600 + (index * 100)),
//             tween: Tween<double>(begin: 0, end: 1),
//             builder: (context, double value, child) {
//               return Transform.translate(
//                 offset: Offset(0, 20 * (1 - value)),
//                 child: Opacity(
//                   opacity: value,
//                   child: _buildProductCard(product, isLarge),
//                 ),
//               );
//             },
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildProductCard(Shopmodel product, bool isLarge) {
//     return GestureDetector(
//       onTap: () {
//         HapticFeedback.lightImpact();
//         Navigator.push(
//           context,
//           PageRouteBuilder(
//             pageBuilder: (context, animation, secondaryAnimation) =>
//                 ProductDetailsScreen(product: product),
//             transitionsBuilder:
//                 (context, animation, secondaryAnimation, child) {
//                   return SlideTransition(
//                     position:
//                         Tween<Offset>(
//                           begin: const Offset(1.0, 0.0),
//                           end: Offset.zero,
//                         ).animate(
//                           CurvedAnimation(
//                             parent: animation,
//                             curve: Curves.easeInOutCubic,
//                           ),
//                         ),
//                     child: child,
//                   );
//                 },
//             transitionDuration: const Duration(milliseconds: 400),
//           ),
//         );
//       },
//       child: Container(
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(20),
//           gradient: const LinearGradient(
//             colors: [Colors.white, Color(0xFFF8F9FA)],
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withValues(alpha: 0.1),
//               blurRadius: 15,
//               offset: const Offset(0, 5),
//             ),
//             BoxShadow(
//               color: Colors.white.withValues(alpha: 0.8),
//               blurRadius: 10,
//               offset: const Offset(0, -2),
//             ),
//           ],
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Expanded(
//               flex: 3,
//               child: Container(
//                 margin: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(16),
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.black.withValues(alpha: 0.1),
//                       blurRadius: 8,
//                       offset: const Offset(0, 2),
//                     ),
//                   ],
//                 ),
//                 child: ClipRRect(
//                   borderRadius: BorderRadius.circular(16),
//                   child: Stack(
//                     children: [
//                       Image.network(
//                         product.itemImagePath.isNotEmpty
//                             ? product.itemImagePath
//                             : 'https://via.placeholder.com/200',
//                         width: double.infinity,
//                         height: double.infinity,
//                         fit: BoxFit.cover,
//                         errorBuilder: (_, _, _) => Container(
//                           color: Colors.grey[200],
//                           child: const Icon(
//                             Icons.image_not_supported,
//                             size: 40,
//                             color: Colors.grey,
//                           ),
//                         ),
//                       ),
//                       Positioned(
//                         top: 8,
//                         right: 8,
//                         child: Container(
//                           padding: const EdgeInsets.all(6),
//                           decoration: BoxDecoration(
//                             color: Colors.black.withValues(alpha: 0.6),
//                             borderRadius: BorderRadius.circular(20),
//                           ),
//                           child: GestureDetector(
//                             onTap: () => _toggleProductFavorite(product),
//                             child: const Icon(
//                               Icons.favorite_border,
//                               color: Colors.white,
//                               size: 16,
//                             ),
//                           ),
//                         ),
//                       ),
//                       Positioned(
//                         bottom: 8,
//                         right: 8,
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 8,
//                             vertical: 4,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Colors.orange,
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: GestureDetector(
//                             onTap: () => _addToCart(product),
//                             child: const Icon(
//                               Icons.add_shopping_cart,
//                               color: Colors.white,
//                               size: 16,
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//             Expanded(
//               flex: 2,
//               child: Padding(
//                 padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                   children: [
//                     Text(
//                       product.itemBrand,
//                       style: TextStyle(
//                         fontSize: isLarge ? 14 : 12,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.black87,
//                       ),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     Text(
//                       product.itemDescription,
//                       style: TextStyle(
//                         fontSize: isLarge ? 12 : 10,
//                         color: Colors.grey[600],
//                       ),
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         Text(
//                           '₹${product.itemPrice}',
//                           style: TextStyle(
//                             fontSize: isLarge ? 16 : 14,
//                             fontWeight: FontWeight.bold,
//                             color: const Color(0xff0F9D58),
//                           ),
//                         ),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 6,
//                             vertical: 2,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Colors.blue.withValues(alpha: 0.1),
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Text(
//                             product.itemType,
//                             style: TextStyle(
//                               fontSize: isLarge ? 10 : 8,
//                               color: Colors.blue,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildLoadingGrid(bool isLarge) {
//     return Padding(
//       padding: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
//       child: GridView.builder(
//         shrinkWrap: true,
//         physics: const NeverScrollableScrollPhysics(),
//         gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
//           crossAxisCount: isLarge ? 4 : 2,
//           childAspectRatio: 0.75,
//           crossAxisSpacing: isLarge ? 16 : 12,
//           mainAxisSpacing: isLarge ? 16 : 12,
//         ),
//         itemCount: 8,
//         itemBuilder: (context, index) => _buildShimmerCard(isLarge),
//       ),
//     );
//   }

// Widget _buildShimmerCard(bool isLarge) {
//   return Container(
//     decoration: BoxDecoration(
//       borderRadius: BorderRadius.circular(20),
//       color: Colors.white.withValues(alpha: 0.1),
//       border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//     ),
//     child: Column(
//       children: [
//         Expanded(
//           flex: 3,
//           child: Container(
//             margin: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(16),
//               color: Colors.white.withValues(alpha: 0.2),
//             ),
//           ),
//         ),
//         Expanded(
//           flex: 2,
//           child: Padding(
//             padding: const EdgeInsets.all(12),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//               children: [
//                 Container(
//                   height: 12,
//                   width: double.infinity,
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(6),
//                     color: Colors.white.withValues(alpha: 0.2),
//                   ),
//                 ),
//                 Container(
//                   height: 10,
//                   width: MediaQuery.of(context).size.width * 0.6,
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(5),
//                     color: Colors.white.withValues(alpha: 0.2),
//                   ),
//                 ),
//                 Container(
//                   height: 14,
//                   width: 60,
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(7),
//                     color: Colors.white.withValues(alpha: 0.2),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ],
//     ),
//   );
// }

//   Widget _buildEmptyState(bool isLarge) {
//     return Container(
//       height: 300,
//       margin: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(20),
//         gradient: LinearGradient(
//           colors: [
//             Colors.white.withValues(alpha: 0.1),
//             Colors.white.withValues(alpha: 0.05),
//           ],
//         ),
//         border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//       ),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(
//             Icons.inventory_2_outlined,
//             size: isLarge ? 80 : 60,
//             color: Colors.white.withValues(alpha: 0.6),
//           ),
//           SizedBox(height: isLarge ? 20 : 16),
//           Text(
//             _searchQuery.isNotEmpty
//                 ? 'No products found for "$_searchQuery"'
//                 : 'No products available',
//             style: TextStyle(
//               color: Colors.white.withValues(alpha: 0.8),
//               fontSize: isLarge ? 20 : 16,
//               fontWeight: FontWeight.w600,
//             ),
//             textAlign: TextAlign.center,
//           ),
//           SizedBox(height: isLarge ? 8 : 6),
//           Text(
//             _searchQuery.isNotEmpty
//                 ? 'Try different keywords or clear filters'
//                 : 'Check back later for new arrivals',
//             style: TextStyle(
//               color: Colors.white.withValues(alpha: 0.6),
//               fontSize: isLarge ? 14 : 12,
//             ),
//             textAlign: TextAlign.center,
//           ),
//         ],
//       ),
//     );
//   }

//   // Action Methods
//   void _shareShop() {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Share functionality coming soon!')),
//     );
//   }

//   void _toggleFavorite() {
//     ScaffoldMessenger.of(
//       context,
//     ).showSnackBar(const SnackBar(content: Text('Added to favorites!')));
//   }

//   void _followShop() {
//     ScaffoldMessenger.of(
//       context,
//     ).showSnackBar(const SnackBar(content: Text('Following shop!')));
//   }

//   void _messageShop() {
//     ScaffoldMessenger.of(
//       context,
//     ).showSnackBar(const SnackBar(content: Text('Opening chat...')));
//   }

//   Future<void> _contactShop() async {
//     if (widget.shop?.id == null) return;

//     try {
//       // Show loading dialog
//       showDialog(
//         context: context,
//         barrierDismissible: false,
//         builder: (context) =>
//             const Center(child: CircularProgressIndicator(color: Colors.white)),
//       );

//       // Fetch owner details using controller
//       final ownerDetails = await _shopController.getOwnerDetails(
//         widget.shop!.id!,
//         widget.shop!.name,
//         widget.shop!.city,
//       );

//       // Close loading dialog
//       if (mounted) Navigator.of(context).pop();

//       if (ownerDetails != null && mounted) {
//         // Show owner details dialog
//         showDialog(
//           context: context,
//           builder: (context) => OwnerDetailsDialog(
//             ownerDetails: ownerDetails,
//             shopController: _shopController,
//           ),
//         );
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Shop details not found'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       if (mounted) Navigator.of(context).pop();
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Error: ${e.toString()}'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }

//   void _toggleProductFavorite(Shopmodel product) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text('${product.itemBrand} added to favorites!')),
//     );
//   }

//   Future<void> _addToCart(Shopmodel product) async {
//     try {
//       final result = await _productController.addToCart(product);
//       if (mounted) {
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text(result)));
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text('Error adding to cart: $e')));
//       }
//     }
//   }
// }

import 'package:advisor_app/data/controllers/shop_controller.dart';
import 'package:advisor_app/data/models/cart_item_model.dart';
import 'package:advisor_app/data/models/shop_model.dart';
import 'package:advisor_app/data/models/shop_item_model.dart';
import 'package:advisor_app/data/controllers/product_controller.dart';
import 'package:advisor_app/features/customer/shop/favorites_screen.dart';
import 'package:advisor_app/features/customer/shop/product_details_screen.dart';
import 'package:advisor_app/features/customer/cart/cart_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class ShopproductPage extends StatefulWidget {
  final Shop? shop;
  const ShopproductPage({super.key, this.shop});

  @override
  State<ShopproductPage> createState() => ShopProductState();
}

class ShopProductState extends State<ShopproductPage>
    with TickerProviderStateMixin {
  bool _loading = true;
  Map<String, List<Shopmodel>> _grouped = {};
  String _selectedCategory = 'All';
  String _selectedPrice = 'All';
  String _searchQuery = '';

  // Enhanced Follow System Variables
  bool _isFollowing = false;
  bool _isFollowingLoading = false;
  int _followersCount = 0;

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final ProductController _productController = ProductController();
  final ShopController _shopController = ShopController();

  bool _isAppBarCollapsed = false;
  List<String> _categories = ['All'];

  final List<String> _priceRanges = [
    'All',
    'Below ₹500',
    '₹500 - ₹1000',
    '₹1000 - ₹2000',
    'Above ₹2000',
  ];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadProducts();
    _loadShopData(); // Enhanced: Load follow data
    _scrollController.addListener(_onScroll);
  }

  // Enhanced: Load Shop Follow Data
  Future<void> _loadShopData() async {
    if (widget.shop?.id == null) return;

    try {
      await Future.wait([_checkFollowStatus(), _loadFollowersCount()]);
    } catch (e) {
      debugPrint('Error loading shop data: $e');
    }
  }

  Future<void> _checkFollowStatus() async {
    if (widget.shop?.id == null) return;

    final isFollowing = await _shopController.isFollowingShop(widget.shop!.id!);
    if (mounted) {
      setState(() {
        _isFollowing = isFollowing;
      });
    }
  }

  Future<void> _loadFollowersCount() async {
    if (widget.shop?.id == null) return;

    try {
      final shopDoc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shop!.id)
          .get();

      if (shopDoc.exists && mounted) {
        setState(() {
          _followersCount = shopDoc.data()?['followersCount'] ?? 0;
        });
      }
    } catch (e) {
      debugPrint('Error loading followers count: $e');
    }
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    _fadeController.forward();
    _slideController.forward();
    _scaleController.forward();
  }

  void _onScroll() {
    const double threshold = 100.0;
    final bool collapsed =
        _scrollController.hasClients && _scrollController.offset > threshold;

    if (collapsed != _isAppBarCollapsed) {
      setState(() {
        _isAppBarCollapsed = collapsed;
      });
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() => _loading = true);
    try {
      final shopId = widget.shop?.id;
      if (shopId == null) {
        _grouped = {};
        return;
      }

      await Future.delayed(const Duration(milliseconds: 500));

      final snap = await FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .collection('products')
          .orderBy('createdAt', descending: true)
          .get();

      final products = snap.docs
          .map((d) => Shopmodel.fromFirestore(d.data(), d.id))
          .toList();

      final Map<String, List<Shopmodel>> g = {};
      Set<String> categorySet = {'All'};

      for (var p in products) {
        final key = (p.itemType.isNotEmpty) ? p.itemType : 'Uncategorized';
        g.putIfAbsent(key, () => []).add(p);
        categorySet.add(key);
      }

      setState(() {
        _grouped = g;
        _categories = categorySet.toList();
      });
    } catch (e) {
      debugPrint('loadProducts error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  List<Shopmodel> get _filteredProducts {
    List<Shopmodel> allProducts = [];

    if (_selectedCategory == 'All') {
      allProducts = _grouped.values.expand((x) => x).toList();
    } else {
      allProducts = _grouped[_selectedCategory] ?? [];
    }

    if (_searchQuery.isNotEmpty) {
      allProducts = allProducts
          .where(
            (p) =>
                p.itemBrand.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                p.itemDescription.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                p.itemType.toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    }

    if (_selectedPrice != 'All') {
      allProducts = allProducts.where((p) {
        final price = double.tryParse(p.itemPrice) ?? 0;
        switch (_selectedPrice) {
          case 'Below ₹500':
            return price < 500;
          case '₹500 - ₹1000':
            return price >= 500 && price <= 1000;
          case '₹1000 - ₹2000':
            return price >= 1000 && price <= 2000;
          case 'Above ₹2000':
            return price > 2000;
          default:
            return true;
        }
      }).toList();
    }

    return allProducts;
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isLarge = screenSize.width > 600;

    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xff0F2027),
                  Color(0xff203A43),
                  Color(0xff2C5364),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildSliverAppBar(isLarge),
              SliverToBoxAdapter(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      children: [
                        _buildShopProfile(isLarge),
                        _buildActionButtons(isLarge), // Enhanced with follow
                        _buildShopStats(isLarge), // Enhanced with dynamic count
                        _buildSearchBar(isLarge),
                        _buildCategoryTabs(isLarge),
                        _buildPriceFilter(isLarge),
                        _buildProductsSection(isLarge),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(bool isLarge) {
    return SliverAppBar(
      expandedHeight: 30,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: IconButton(
            icon: const Icon(Icons.favorite_border, color: Colors.white),
            onPressed: () {
              HapticFeedback.lightImpact();
              _toggleFavorite();
            },
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black.withValues(alpha: 0.3), Colors.transparent],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        title: _isAppBarCollapsed
            ? Text(
                widget.shop?.name ?? 'Shop',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              )
            : null,
        centerTitle: true,
      ),
    );
  }

  Widget _buildShopProfile(bool isLarge) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        margin: EdgeInsets.all(isLarge ? 24 : 16),
        padding: EdgeInsets.all(isLarge ? 24 : 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.1),
              Colors.white.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Hero(
              tag: 'shop-${widget.shop?.id}',
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: isLarge ? 50 : 40,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: NetworkImage(
                    (widget.shop?.image != null &&
                            widget.shop!.image.isNotEmpty)
                        ? widget.shop!.image
                        : 'https://via.placeholder.com/150',
                  ),
                ),
              ),
            ),
            SizedBox(width: isLarge ? 20 : 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.shop?.name ?? 'Shop Name',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isLarge ? 24 : 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: isLarge ? 8 : 6),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: Colors.white70,
                        size: isLarge ? 18 : 16,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.shop?.city ?? 'Location',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: isLarge ? 14 : 12,
                            fontWeight: FontWeight.w400,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isLarge ? 8 : 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '4.8',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isLarge ? 12 : 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: widget.shop?.time == 'Open'
                              ? Colors.green
                              : Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.shop?.time ?? 'Closed',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isLarge ? 12 : 10,
                            fontWeight: FontWeight.bold,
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

  // Enhanced Action Buttons with Follow System
  Widget _buildActionButtons(bool isLarge) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              _isFollowing ? 'Following' : 'Follow',
              _isFollowing ? Icons.person : Icons.person_add_outlined,
              _isFollowing ? const Color(0xff34A853) : const Color(0xff4285F4),
              isLarge,
              _isFollowingLoading ? null : _followShop,
              isLoading: _isFollowingLoading,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildActionButton(
              'Message',
              Icons.chat_bubble_outline,
              const Color(0xff34A853),
              isLarge,
              _messageShop,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildActionButton(
              'Contact',
              Icons.phone_outlined,
              const Color(0xffFF6B35),
              isLarge,
              _contactShop,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    String text,
    IconData icon,
    Color color,
    bool isLarge,
    VoidCallback? onTap, {
    bool isLoading = false,
  }) {
    return Container(
      height: isLarge ? 50 : 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isLoading
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onTap?.call();
                },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox(
                  width: isLarge ? 18 : 16,
                  height: isLarge ? 18 : 16,
                  child: const CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              else
                Icon(icon, color: Colors.white, size: isLarge ? 20 : 18),
              const SizedBox(width: 8),
              Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isLarge ? 16 : 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Enhanced Shop Stats with Dynamic Followers Count - FIXED VERSION
  Widget _buildShopStats(bool isLarge) {
    final totalProducts = _grouped.values.expand((x) => x).length;

    return Container(
      margin: EdgeInsets.all(isLarge ? 24 : 16),
      padding: EdgeInsets.all(isLarge ? 20 : 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.1),
            Colors.white.withValues(alpha: 0.05),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            'Products',
            '$totalProducts',
            Icons.inventory_2_outlined,
            isLarge,
          ),
          _buildStatDivider(),
          // FIXED: Dynamic Followers Count with Proper Type Casting
          StreamBuilder<DocumentSnapshot>(
            stream: widget.shop?.id != null
                ? FirebaseFirestore.instance
                      .collection('shops')
                      .doc(widget.shop!.id)
                      .snapshots()
                : null,
            builder: (context, snapshot) {
              int displayCount = _followersCount;

              // FIXED: Proper null checking and type casting
              if (snapshot.hasData &&
                  snapshot.data != null &&
                  snapshot.data!.exists) {
                // FIXED: Safe casting with null safety
                final data = snapshot.data!.data();
                if (data != null && data is Map<String, dynamic>) {
                  // FIXED: Proper type conversion
                  final followersCountData = data['followersCount'];
                  if (followersCountData is int) {
                    displayCount = followersCountData;
                  } else if (followersCountData is double) {
                    displayCount = followersCountData.toInt();
                  } else if (followersCountData is String) {
                    displayCount = int.tryParse(followersCountData) ?? 0;
                  } else {
                    displayCount = 0;
                  }

                  // Update local count if different
                  if (displayCount != _followersCount) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() {
                          _followersCount = displayCount;
                        });
                      }
                    });
                  }
                }
              }

              return _buildStatItem(
                'Followers',
                _formatFollowersCount(displayCount),
                Icons.people_outline,
                isLarge,
              );
            },
          ),
          _buildStatDivider(),
          _buildStatItem('Rating', '4.8', Icons.star_outline, isLarge),
        ],
      ),
    );
  }

  Widget _buildSearchBar(bool isLarge) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isLarge ? 24 : 16,
        vertical: isLarge ? 16 : 12,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search products...',
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
          border: InputBorder.none,
          prefixIcon: Icon(
            Icons.search,
            color: Colors.white.withValues(alpha: 0.6),
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.clear,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                )
              : null,
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildCategoryTabs(bool isLarge) {
    return Container(
      height: isLarge ? 60 : 50,
      margin: EdgeInsets.symmetric(vertical: isLarge ? 16 : 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = category == _selectedCategory;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedCategory = category;
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isLarge ? 24 : 20,
                  vertical: isLarge ? 12 : 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xff4285F4), Color(0xff0F9D58)],
                        )
                      : null,
                  color: isSelected
                      ? null
                      : Colors.white.withValues(alpha: 0.1),
                  border: Border.all(
                    color: isSelected
                        ? Colors.transparent
                        : Colors.white.withValues(alpha: 0.3),
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(
                              0xff4285F4,
                            ).withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  category,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isLarge ? 16 : 14,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPriceFilter(bool isLarge) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isLarge ? 24 : 16,
        vertical: isLarge ? 8 : 6,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedPrice,
          isExpanded: true,
          dropdownColor: const Color(0xff203A43),
          style: const TextStyle(color: Colors.white),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
          items: _priceRanges.map((String range) {
            return DropdownMenuItem<String>(
              value: range,
              child: Text(range, style: const TextStyle(color: Colors.white)),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _selectedPrice = newValue;
              });
            }
          },
        ),
      ),
    );
  }

  Widget _buildProductsSection(bool isLarge) {
    if (_loading) {
      return _buildLoadingGrid(isLarge);
    }

    final filteredProducts = _filteredProducts;

    if (filteredProducts.isEmpty) {
      return _buildEmptyState(isLarge);
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isLarge ? 4 : 2,
          childAspectRatio: 0.75,
          crossAxisSpacing: isLarge ? 16 : 12,
          mainAxisSpacing: isLarge ? 16 : 12,
        ),
        itemCount: filteredProducts.length,
        itemBuilder: (context, index) {
          final product = filteredProducts[index];
          return TweenAnimationBuilder(
            duration: Duration(milliseconds: 600 + (index * 100)),
            tween: Tween<double>(begin: 0, end: 1),
            builder: (context, double value, child) {
              return Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: Opacity(
                  opacity: value,
                  child: _buildProductCard(product, isLarge),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatFollowersCount(int count) {
    if (count < 1000) {
      return count.toString();
    } else if (count < 1000000) {
      double value = count / 1000.0;
      return '${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)}K';
    } else {
      double value = count / 1000000.0;
      return '${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)}M';
    }
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    bool isLarge,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: isLarge ? 24 : 20),
        ),
        SizedBox(height: isLarge ? 8 : 6),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: isLarge ? 20 : 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: isLarge ? 12 : 10,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(
      height: 40,
      width: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: 0.3),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }

  // Keep existing methods for search, categories, price filter, products section...

  // Enhanced Follow Method
  Future<void> _followShop() async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) {
      _showSnackBar('Please login to follow shops', Colors.red);
      return;
    }

    if (widget.shop?.id == null || _isFollowingLoading) return;

    setState(() {
      _isFollowingLoading = true;
    });

    try {
      final newFollowStatus = await _shopController.toggleFollowShop(
        widget.shop!.id!,
      );

      if (mounted) {
        setState(() {
          _isFollowing = newFollowStatus;
          // Optimistic update for followers count
          _followersCount = newFollowStatus
              ? _followersCount + 1
              : _followersCount - 1;
        });

        _showSnackBar(
          newFollowStatus ? 'Shop followed successfully!' : 'Shop unfollowed',
          newFollowStatus ? Colors.green : Colors.orange,
        );

        // Notify shop owner
        if (newFollowStatus) {
          _notifyShopOwner();
        }
      }
    } catch (e) {
      debugPrint('Error toggling follow: $e');
      _showSnackBar('Error: ${e.toString()}', Colors.red);
    } finally {
      if (mounted) {
        setState(() {
          _isFollowingLoading = false;
        });
      }
    }
  }

  // Notify Shop Owner
  Future<void> _notifyShopOwner() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(widget.shop!.id) // Shop owner's ID
          .collection('user_notifications')
          .add({
            'type': 'new_follower',
            'fromUserId': currentUser.uid,
            'fromUserName': currentUser.displayName ?? 'Anonymous User',
            'message': 'started following your shop',
            'shopId': widget.shop!.id,
            'shopName': widget.shop!.name,
            'timestamp': FieldValue.serverTimestamp(),
            'isRead': false,
          });
    } catch (e) {
      debugPrint('Error sending notification: $e');
    }
  }

  Future<void> _contactShop() async {
    if (widget.shop?.id == null) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) =>
            const Center(child: CircularProgressIndicator(color: Colors.white)),
      );

      // Get shop owner details from Firestore
      final shopDoc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shop!.id)
          .get();

      if (mounted) Navigator.of(context).pop();

      if (shopDoc.exists && mounted) {
        final shopData = shopDoc.data()!;

        final ownerDetails = {
          'name': shopData['ownerName'] ?? widget.shop!.name,
          'phone': shopData['ownerPhone'] ?? shopData['phone'] ?? '',
          'email': shopData['ownerEmail'] ?? shopData['email'] ?? '',
          'shopName': widget.shop!.name,
          'shopAddress': widget.shop!.city,
          'ownerImage': shopData['ownerImage'] ?? '',
          'businessHours': shopData['businessHours'] ?? 'Mon-Sun 9AM-9PM',
          'whatsapp':
              shopData['whatsappNumber'] ?? shopData['ownerPhone'] ?? '',
        };

        _showOwnerDetailsDialog(ownerDetails);
      } else {
        _showSnackBar('Shop details not found', Colors.red);
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      debugPrint('Error fetching shop owner details: $e');
      _showSnackBar('Error loading shop details: ${e.toString()}', Colors.red);
    }
  }

  void _showOwnerDetailsDialog(Map<String, dynamic> ownerDetails) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        final screenSize = MediaQuery.of(context).size;
        final isLarge = screenSize.width > 600;

        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: isLarge ? 400 : screenSize.width * 0.9,
            padding: EdgeInsets.all(isLarge ? 24 : 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xff0F2027),
                  Color(0xff203A43),
                  Color(0xff2C5364),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Shop Owner Details',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isLarge ? 20 : 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Owner Profile
                Container(
                  padding: EdgeInsets.all(isLarge ? 20 : 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: isLarge ? 40 : 35,
                        backgroundColor: Colors.white,
                        child: Text(
                          ownerDetails['name']?.isNotEmpty == true
                              ? ownerDetails['name'][0].toUpperCase()
                              : 'O',
                          style: TextStyle(
                            fontSize: isLarge ? 24 : 20,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xff0F2027),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        ownerDetails['name'] ?? 'Shop Owner',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isLarge ? 18 : 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        ownerDetails['shopName'] ?? 'Shop',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: isLarge ? 14 : 12,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Contact Info
                if (ownerDetails['phone']?.isNotEmpty == true) ...[
                  ListTile(
                    leading: const Icon(Icons.phone, color: Colors.green),
                    title: Text(
                      ownerDetails['phone'],
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: const Text(
                      'Phone Number',
                      style: TextStyle(color: Colors.white70),
                    ),
                    onTap: () => _makePhoneCall(ownerDetails['phone']),
                  ),
                ],

                if (ownerDetails['email']?.isNotEmpty == true) ...[
                  ListTile(
                    leading: const Icon(Icons.email, color: Colors.blue),
                    title: Text(
                      ownerDetails['email'],
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: const Text(
                      'Email Address',
                      style: TextStyle(color: Colors.white70),
                    ),
                    onTap: () => _sendEmail(ownerDetails['email']),
                  ),
                ],

                const SizedBox(height: 20),

                // Action Buttons
                if (ownerDetails['phone']?.isNotEmpty == true)
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            _makePhoneCall(ownerDetails['phone']);
                          },
                          icon: const Icon(Icons.phone, color: Colors.white),
                          label: const Text(
                            'Call Now',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            _sendWhatsAppMessage(ownerDetails['whatsapp']);
                          },
                          icon: const Icon(Icons.chat, color: Colors.white),
                          label: const Text(
                            'WhatsApp',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff25D366),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      _showSnackBar('Could not launch phone dialer', Colors.red);
    }
  }

  Future<void> _sendEmail(String email) async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: email,
      query:
          'subject=Inquiry about your shop&body=Hello, I found your shop on the app.',
    );
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      _showSnackBar('Could not launch email app', Colors.red);
    }
  }

  Future<void> _sendWhatsAppMessage(String phoneNumber) async {
    final Uri whatsappUri = Uri.parse(
      'https://wa.me/$phoneNumber?text=Hello, I found your shop on the app and I\'m interested in your products.',
    );

    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
    } else {
      _showSnackBar('WhatsApp not available', Colors.red);
    }
  }

  Future<void> _messageShop() async {
    if (widget.shop?.id == null) return;

    try {
      final shopDoc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shop!.id)
          .get();

      String phoneNumber = '';
      if (shopDoc.exists) {
        phoneNumber =
            shopDoc.data()?['ownerPhone'] ?? shopDoc.data()?['phone'] ?? '';
      }

      if (phoneNumber.isNotEmpty) {
        await _sendWhatsAppMessage(phoneNumber);
      } else {
        _showSnackBar('Contact number not available', Colors.red);
      }
    } catch (e) {
      _showSnackBar('Error: ${e.toString()}', Colors.red);
    }
  }

  void _showSnackBar(String message, Color backgroundColor) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: const TextStyle(color: Colors.white)),
          backgroundColor: backgroundColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // Keep all other existing methods (_buildSearchBar, _buildCategoryTabs, _buildPriceFilter, _buildProductsSection, etc.)
  // Add remaining methods from original code here...

  void _toggleFavorite() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => FavoritesPage()));
  }

  // Add remaining build methods from your original file here...
  Widget _buildEmptyState(bool isLarge) {
    return Container(
      height: 300,
      margin: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.1),
            Colors.white.withValues(alpha: 0.05),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: isLarge ? 80 : 60,
            color: Colors.white.withValues(alpha: 0.6),
          ),
          SizedBox(height: isLarge ? 20 : 16),
          Text(
            _searchQuery.isNotEmpty
                ? 'No products found for "$_searchQuery"'
                : 'No products available',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: isLarge ? 20 : 16,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: isLarge ? 8 : 6),
          Text(
            _searchQuery.isNotEmpty
                ? 'Try different keywords or clear filters'
                : 'Check back later for new arrivals',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: isLarge ? 14 : 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Shopmodel product, bool isLarge) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                ProductDetailsScreen(product: product),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return SlideTransition(
                    position:
                        Tween<Offset>(
                          begin: const Offset(1.0, 0.0),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeInOutCubic,
                          ),
                        ),
                    child: child,
                  );
                },
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Colors.white, Color(0xFFF8F9FA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.8),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Section with Icons
            Expanded(
              flex: 3,
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: [
                      // Product Image
                      Image.network(
                        product.itemImagePath.isNotEmpty
                            ? product.itemImagePath
                            : 'https://via.placeholder.com/200',
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.image_not_supported,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Product Details
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Text(
                      product.itemBrand,
                      style: TextStyle(
                        fontSize: isLarge ? 14 : 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      product.itemDescription,
                      style: TextStyle(
                        fontSize: isLarge ? 12 : 10,
                        color: Colors.grey[600],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '₹${product.itemPrice}',
                          style: TextStyle(
                            fontSize: isLarge ? 16 : 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xff0F9D58),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            product.itemType,
                            style: TextStyle(
                              fontSize: isLarge ? 10 : 8,
                              color: Colors.blue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingGrid(bool isLarge) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isLarge ? 24 : 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isLarge ? 4 : 2,
          childAspectRatio: 0.75,
          crossAxisSpacing: isLarge ? 16 : 12,
          mainAxisSpacing: isLarge ? 16 : 12,
        ),
        itemCount: 8,
        itemBuilder: (context, index) => _buildShimmerCard(isLarge),
      ),
    );
  }

  Widget _buildShimmerCard(bool isLarge) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.1),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Expanded(
            flex: 3,
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Container(
                    height: 12,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  Container(
                    height: 10,
                    width: MediaQuery.of(context).size.width * 0.6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  Container(
                    height: 14,
                    width: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(7),
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // // Navigate to Favorites Screen
  // void _navigateToFavorites(Shopmodel product) async {
  //   try {
  //     HapticFeedback.lightImpact();

  //     // Add to favorites first
  //     await _toggleProductFavorite(product);

  //     // Navigate to favorites screen
  //     if (!mounted) return;
  //     Navigator.push(
  //       context,
  //       PageRouteBuilder(
  //         pageBuilder: (context, animation, secondaryAnimation) =>
  //             FavoritesPage(), // Your favorites screen
  //         transitionsBuilder: (context, animation, secondaryAnimation, child) {
  //           return SlideTransition(
  //             position:
  //                 Tween<Offset>(
  //                   begin: const Offset(0.0, 1.0),
  //                   end: Offset.zero,
  //                 ).animate(
  //                   CurvedAnimation(
  //                     parent: animation,
  //                     curve: Curves.easeInOutCubic,
  //                   ),
  //                 ),
  //             child: child,
  //           );
  //         },
  //         transitionDuration: const Duration(milliseconds: 400),
  //       ),
  //     );
  //   } catch (e) {
  //     debugPrint('Error navigating to favorites: $e');
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text("Error adding to favorites: $e"),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   }
  // }

  // Add to Cart and Navigate to MyCart Screen
  // FIXED: Add to Cart and Navigate to MyCart Screen with shopId
  void addToCartAndNavigate(Shopmodel product) async {
    try {
      HapticFeedback.lightImpact();

      //  FIXED: Create CartItem from Shopmodel with ALL required parameters
      final cartItem = CartItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        productId:
            product.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: product.itemBrand.isNotEmpty ? product.itemBrand : 'Product',
        category: product.itemType.isNotEmpty ? product.itemType : 'Fashion',
        price: double.tryParse(product.itemPrice) ?? 0.0,
        quantity: 1,
        imageUrl: product.itemImagePath,
        shopId:
            widget.shop?.id ??
            'unknown_shop', // ✅ ADDED: Required shopId parameter
      );

      // Add to cart using controller
      await _productController.addToCart(product);

      // Navigate to cart screen
      if (!mounted) return;

      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              MyCartScreen(initialItems: [cartItem]), // Pass cart item
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(1.0, 0.0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeInOutCubic,
                    ),
                  ),
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.itemBrand} added to cart!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('Error adding to cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error adding to cart: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // // Enhanced Toggle Product Favorite
  // Future<void> _toggleProductFavorite(Shopmodel product) async {
  //   try {
  //     final currentUser = FirebaseAuth.instance.currentUser;
  //     if (currentUser == null) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text("'Please login to add favorites',"),
  //           backgroundColor: Colors.red,
  //         ),
  //       );
  //       return;
  //     }

  //     // Add to Firebase favorites collection
  //     await FirebaseFirestore.instance
  //         .collection('users')
  //         .doc(currentUser.uid)
  //         .collection('favorites')
  //         .doc(product.id)
  //         .set({
  //           'productId': product.id,
  //           'itemBrand': product.itemBrand,
  //           'itemType': product.itemType,
  //           'itemPrice': product.itemPrice,
  //           'itemImagePath': product.itemImagePath,
  //           'itemDescription': product.itemDescription,
  //           'addedAt': FieldValue.serverTimestamp(),
  //         });

  //     debugPrint(' Product added to favorites: ${product.itemBrand}');
  //   } catch (e) {
  //     debugPrint(' Error toggling favorite: $e');
  //     rethrow;
  //   }
  // }
}
