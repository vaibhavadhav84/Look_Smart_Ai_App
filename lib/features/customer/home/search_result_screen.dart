import 'package:advisor_app/features/customer/shop/product_details_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:advisor_app/data/models/shop_item_model.dart';

class SearchResultsScreen extends StatefulWidget {
  final String query;
  final String? brand;

  const SearchResultsScreen({super.key, required this.query, this.brand});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  List<Shopmodel> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final List<Shopmodel> loadedProducts = [];

      final shopSnapshot = await FirebaseFirestore.instance
          .collection('shops')
          .get();

      for (var shopDoc in shopSnapshot.docs) {
        final productsRef = shopDoc.reference.collection('products');

        QuerySnapshot<Map<String, dynamic>> productSnapshot;

        if (widget.brand != null && widget.brand!.isNotEmpty) {
          // 🔹 Filter by brand
          productSnapshot = await productsRef
              .where('brand', isEqualTo: widget.brand)
              .get();
        } else {
          // 🔹 Filter by product name (case-insensitive match)
          productSnapshot = await productsRef
              .where('name', isGreaterThanOrEqualTo: widget.query)
              .where('name', isLessThanOrEqualTo: '${widget.query}\uf8ff')
              .get();
        }

        for (var productDoc in productSnapshot.docs) {
          final data = productDoc.data();
          loadedProducts.add(Shopmodel.fromFirestore(data, productDoc.id));
        }
      }

      setState(() {
        _products = loadedProducts;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error loading products: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      appBar: AppBar(
        backgroundColor: const Color(0xff0F2027),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.brand != null
              ? 'Results for "${widget.brand}"'
              : 'Results for "${widget.query}"',
          style: GoogleFonts.poppins(
            color: Colors.cyanAccent,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.cyanAccent),
            )
          : _products.isEmpty
          ? Center(
              child: Text(
                "No products found",
                style: GoogleFonts.poppins(color: Colors.white),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _products.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.75,
              ),
              itemBuilder: (context, index) {
                final product = _products[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductDetailsScreen(product: product),
                      ),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            product.itemImagePath,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: Colors.grey[800],
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.image_not_supported,
                                color: Colors.white54,
                              ),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.7),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 8,
                            left: 8,
                            right: 8,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.itemBrand,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "₹${product.itemPrice}",
                                  style: GoogleFonts.poppins(
                                    color: Colors.cyanAccent,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
