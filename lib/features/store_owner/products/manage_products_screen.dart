import 'dart:io';
import 'package:advisor_app/data/models/shop_item_model.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:advisor_app/features/store_owner/products/add_edit_product_screen.dart';

class ManageProducts extends StatefulWidget {
  final List<Shopmodel> products;
  final void Function(String id) onDelete;
  final void Function(Shopmodel updated)? onUpdate;

  const ManageProducts({
    required this.products,
    required this.onDelete,
    this.onUpdate,
    super.key,
  });

  @override
  State<ManageProducts> createState() => _ManageProductsState();
}

class _ManageProductsState extends State<ManageProducts>
    with TickerProviderStateMixin {
  late List<Shopmodel> _products;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _isLoading = false;
  late AnimationController _listAnimationController;

  final List<String> _categories = [
    'All',
    'Jeans',
    'Shirts',
    'T-Shirts',
    'Eyewear',
    'Others',
  ];

  @override
  void initState() {
    super.initState();
    // Create a local copy so this screen can update immediately
    _products = List<Shopmodel>.from(widget.products);

    // Initialize animation controller
    _listAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _listAnimationController.forward();
  }

  @override
  void dispose() {
    _listAnimationController.dispose();
    super.dispose();
  }

  void _applyUpdatedProduct(Shopmodel updated) {
    final idx = _products.indexWhere((p) => p.id == updated.id);
    setState(() {
      if (idx != -1) {
        _products[idx] = updated;
      } else {
        // if not found, insert at top
        _products.insert(0, updated);
      }
    });
    // notify parent as well
    if (widget.onUpdate != null) widget.onUpdate!(updated);
  }

  void _applyDeletedProduct(String id) {
    setState(() {
      _products.removeWhere((p) => p.id == id);
    });
    widget.onDelete(id);
  }

  List<Shopmodel> get _filteredProducts {
    return _products.where((product) {
      final matchesSearch = product.itemBrand.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
      final matchesCategory =
          _selectedCategory == 'All' || product.itemType == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    // final screenHeight = MediaQuery.of(context).size.height;
    final isTablet = screenWidth > 600;
    final filteredProducts = _filteredProducts;

    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      appBar: AppBar(
        backgroundColor: const Color(0xff0F2027),
        title: const Text(
          'Manage Products',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.orange, size: 28),
            onPressed: () async {
              final res = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AddEditProductFirebase(),
                ),
              );
              if (res == true) {
                // Refresh the products list
                setState(() {});
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Product added successfully')),
                );
              }
            },
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            // Search and Filter Section
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(isTablet ? 24 : 16),
              child: Column(
                children: [
                  // Search Bar
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: TextField(
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                      decoration: InputDecoration(
                        hintText: 'Search products...',
                        hintStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Category Filter
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      itemBuilder: (context, index) {
                        final category = _categories[index];
                        final isSelected = _selectedCategory == category;

                        return Container(
                          margin: const EdgeInsets.only(right: 12),
                          child: FilterChip(
                            label: Text(
                              category,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.orange,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                _selectedCategory = category;
                              });
                            },
                            backgroundColor: Colors.transparent,
                            selectedColor: Colors.orange,
                            side: BorderSide(color: Colors.orange, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Products Count
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '${filteredProducts.length} Products Found',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Products List
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Colors.orange,
                        strokeWidth: 3,
                      ),
                    )
                  : filteredProducts.isEmpty
                  ? _buildEmptyState()
                  : AnimatedBuilder(
                      animation: _listAnimationController,
                      builder: (context, child) {
                        return FadeTransition(
                          opacity: _listAnimationController,
                          child: SlideTransition(
                            position:
                                Tween<Offset>(
                                  begin: const Offset(0, 0.3),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: _listAnimationController,
                                    curve: Curves.easeOut,
                                  ),
                                ),
                            child: isTablet
                                ? _buildGridView(filteredProducts)
                                : _buildListView(filteredProducts),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 80,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 20),
          Text(
            _searchQuery.isNotEmpty
                ? 'No products found for "$_searchQuery"'
                : 'No products available',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? 'Try a different search term'
                : 'Add some products to get started',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildListView(List<Shopmodel> products) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return _buildProductCard(product, index);
      },
    );
  }

  Widget _buildGridView(List<Shopmodel> products) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.85,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return _buildProductGridCard(product, index);
      },
    );
  }

  Widget _buildProductCard(Shopmodel product, int index) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Product Image
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white.withValues(alpha: 0.1),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: product.itemImagePath.isNotEmpty
                    ? (product.itemImagePath.startsWith('http')
                          ? Image.network(
                              product.itemImagePath,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _buildImageError(),
                            )
                          : Image.file(
                              File(product.itemImagePath),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _buildImageError(),
                            ))
                    : _buildImagePlaceholder(),
              ),
            ),

            const SizedBox(width: 16),

            // Product Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.itemBrand,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      product.itemType,
                      style: const TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₹${product.itemPrice}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Action Buttons
            Column(
              children: [
                _buildActionButton(
                  Icons.edit,
                  Colors.blue,
                  () => _editProduct(product),
                ),
                const SizedBox(height: 8),
                _buildActionButton(
                  Icons.delete,
                  Colors.red,
                  () => _deleteProduct(product),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductGridCard(Shopmodel product, int index) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image
          Expanded(
            flex: 3,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                color: Colors.white.withValues(alpha: 0.1),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                child: product.itemImagePath.isNotEmpty
                    ? (product.itemImagePath.startsWith('http')
                          ? Image.network(
                              product.itemImagePath,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _buildImageError(),
                            )
                          : Image.file(
                              File(product.itemImagePath),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _buildImageError(),
                            ))
                    : _buildImagePlaceholder(),
              ),
            ),
          ),

          // Product Info
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.itemBrand,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₹${product.itemPrice}',
                        style: const TextStyle(
                          color: Colors.green,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          _buildSmallActionButton(
                            Icons.edit,
                            Colors.blue,
                            () => _editProduct(product),
                          ),
                          const SizedBox(width: 8),
                          _buildSmallActionButton(
                            Icons.delete,
                            Colors.red,
                            () => _deleteProduct(product),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }

  Widget _buildSmallActionButton(
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          child: Icon(icon, color: color, size: 16),
        ),
      ),
    );
  }

  Widget _buildImageError() {
    return Container(
      color: Colors.grey[300],
      child: Icon(Icons.error, color: Colors.grey[600], size: 30),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: Colors.grey.withValues(alpha: 0.2),
      child: Icon(
        Icons.image_not_supported,
        color: Colors.grey.withValues(alpha: 0.6),
        size: 30,
      ),
    );
  }

  void _editProduct(Shopmodel product) async {
    // Open edit screen with existing product data
    final existing = {
      'id': product.id,
      'name': product.itemBrand,
      'description': product.itemDescription,
      'brand': product.itemBrand,
      'price': double.tryParse(product.itemPrice) ?? 0,
      'category': product.itemType,
      'image': product.itemImagePath,
    };

    final res = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditProductFirebase(existingProduct: existing),
      ),
    );

    if (res == true) {
      // Fetch the latest product doc and update local UI + parent
      try {
        setState(() {
          _isLoading = true;
        });

        final user = FirebaseAuth.instance.currentUser;
        if (user != null && product.id != null && product.id!.isNotEmpty) {
          final docRef = FirebaseFirestore.instance
              .collection('shops')
              .doc(user.uid)
              .collection('products')
              .doc(product.id);
          final doc = await docRef.get();
          if (doc.exists) {
            final data = doc.data()!;
            final updated = Shopmodel(
              id: doc.id,
              itemBrand: data['brand'] ?? data['name'] ?? '',
              itemDescription: data['description'] ?? '',
              itemType: data['category'] ?? data['size'] ?? '',
              itemPrice: (data['price'] ?? 0).toString(),
              itemImagePath: data['image'] ?? '',
            );
            _applyUpdatedProduct(updated);
          }
        }
      } catch (e) {
        debugPrint('Failed to refresh updated product: $e');
      } finally {
        setState(() {
          _isLoading = false;
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Product updated successfully'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _deleteProduct(Shopmodel product) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF2C5364),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Product',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "${product.itemBrand}"?',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (ok == true) {
      // Delete from Firestore and Storage
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Not authenticated'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );

        return;
      }

      try {
        setState(() {
          _isLoading = true;
        });

        if (product.id != null && product.id!.isNotEmpty) {
          final docRef = FirebaseFirestore.instance
              .collection('shops')
              .doc(user.uid)
              .collection('products')
              .doc(product.id);
          await docRef.delete();
        }

        final imageUrl = product.itemImagePath;
        if (imageUrl.isNotEmpty &&
            imageUrl.contains('firebasestorage.googleapis.com')) {
          try {
            final ref = FirebaseStorage.instance.refFromURL(imageUrl);
            await ref.delete();
          } catch (e) {
            debugPrint('Failed to delete storage image: $e');
          }
        }

        _applyDeletedProduct(product.id ?? '');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Product deleted successfully'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Delete failed: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
