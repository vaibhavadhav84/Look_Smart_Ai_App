import 'dart:developer';
import 'dart:io';
import 'package:advisor_app/data/models/shop_item_model.dart';
import 'package:advisor_app/features/store_owner/products/add_product_form_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:advisor_app/features/store_owner/orders/orders_screen.dart';

class AddProduct extends StatefulWidget {
  const AddProduct({super.key});

  @override
  State createState() => AddProductState();
}

class AddProductState extends State<AddProduct> {
  List<Shopmodel> clothes = [];
  // Sqdatabase db = Sqdatabase(); // SQLite object
  // ImagePicker instance is used locally in dialogs when needed.
  // Animation helpers
  final Duration _staggerDuration = const Duration(milliseconds: 200);
  bool _expandedHeader = true;

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      log("User not logged in");
      return;
    }

    final shopOwnerId = user.uid;
    final firestore = FirebaseFirestore.instance;

    try {
      // 🔹 1. Fetch Firestore products
      final firestoreSnapshot = await firestore
          .collection('shops')
          .doc(shopOwnerId)
          .collection('products')
          .orderBy('createdAt', descending: true)
          .get();

      // 🔹 2. Convert Firestore data → Shopmodel
      List<Shopmodel> firestoreProducts = firestoreSnapshot.docs.map((doc) {
        final data = doc.data();
        return Shopmodel(
          id: doc.id, // Firestore doc ID
          itemBrand: data['name'] ?? 'No Brand',
          itemDescription: data['description'] ?? 'No Description',
          itemType: data['size'] ?? 'Unknown',
          itemPrice: data['price']?.toString() ?? '0',
          itemImagePath:
              data['image'] ?? 'https://via.placeholder.com/150', // fallback
        );
      }).toList();

      // 🔹 4. Combine Firestore + SQLite data
      clothes = [...firestoreProducts];

      setState(() {});
    } catch (e) {
      log("Error fetching products: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 250, 240, 244),
      appBar: AppBar(
        backgroundColor: const Color(0xff6A11CB),
        title: const Text('Shop Admin Panel'),
        actions: [
          IconButton(
            tooltip: 'Orders',
            onPressed: () async {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const OrdersScreen()));
            },
            icon: const Icon(Icons.receipt_long),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: fetchProducts,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          // Animated Top Shop Info (expand/collapse)
          GestureDetector(
            onTap: () => setState(() => _expandedHeader = !_expandedHeader),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(12),
              height: _expandedHeader ? 160 : 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xff6A11CB), Color(0xff2575FC)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  Hero(
                    tag: 'shop-logo',
                    child: CircleAvatar(
                      radius: _expandedHeader ? 48 : 28,
                      backgroundColor: Colors.white,
                      child: ClipOval(
                        child: Image.network(
                          "https://upload.wikimedia.org/wikipedia/commons/thumb/1/1c/Peter_England_logo.svg/640px-Peter_England_logo.svg.png",
                          fit: BoxFit.cover,
                          width: _expandedHeader ? 84 : 46,
                          height: _expandedHeader ? 84 : 46,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 300),
                          style: TextStyle(
                            fontSize: _expandedHeader ? 22 : 16,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          child: const Text('Peter England'),
                        ),
                        const SizedBox(height: 6),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 300),
                          opacity: _expandedHeader ? 1 : 0,
                          child: const Text(
                            'Posts: 300  |  Followers: 100',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Animated grid of products
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: GridView.builder(
                itemCount: clothes.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 0.55,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (context, index) {
                  final item = clothes[index];
                  final delay = _staggerDuration * (index % 6);
                  return _AnimatedProductCard(
                    item: item,
                    delay: delay,
                    onTap: () => showEditDialog(context, item),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const AddProductForm()),
          );
          await fetchProducts(); // Refresh after returning
        },
        child: const Icon(Icons.add, size: 30, color: Colors.black),
      ),
    );
  }

  // Upload a file to Firebase Storage and return the download URL
  Future<String?> _uploadFileToStorage(File file) async {
    try {
      final fileName = DateTime.now().millisecondsSinceEpoch.toString();
      final ref = FirebaseStorage.instance.ref().child(
        'product_images/$fileName.jpg',
      );
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      return url;
    } catch (e) {
      log('Error uploading file to storage: $e');
      return null;
    }
  }

  // 🔹 Edit product dialog
  void showEditDialog(BuildContext context, Shopmodel item) {
    final ImagePicker picker = ImagePicker();
    TextEditingController brandCtrl = TextEditingController(
      text: item.itemBrand,
    );
    TextEditingController descCtrl = TextEditingController(
      text: item.itemDescription,
    );
    TextEditingController priceCtrl = TextEditingController(
      text: item.itemPrice,
    );
    File? updatedImageFile;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
          content: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [Color(0xff6A11CB), Color(0xff2575FC)],
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Image picker
                    GestureDetector(
                      onTap: () async {
                        final XFile? image = await picker.pickImage(
                          source: ImageSource.gallery,
                        );
                        if (image != null) {
                          setState(() {
                            updatedImageFile = File(image.path);
                          });
                        }
                      },
                      child: Container(
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          image: DecorationImage(
                            image: updatedImageFile != null
                                ? FileImage(updatedImageFile!)
                                : item.itemImagePath.startsWith('http')
                                ? NetworkImage(item.itemImagePath)
                                      as ImageProvider
                                : FileImage(File(item.itemImagePath)),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Brand
                    TextField(
                      controller: brandCtrl,
                      decoration: InputDecoration(
                        labelText: "Brand",
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.1),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Description
                    TextField(
                      controller: descCtrl,
                      decoration: InputDecoration(
                        labelText: "Description",
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.1),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Price
                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "Price",
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.1),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () async {
                        // Update Firestore if document exists
                        if (item.id!.length > 5) {
                          final user = FirebaseAuth.instance.currentUser;
                          if (user != null) {
                            final shopOwnerId = user.uid;
                            String imageToSave = item.itemImagePath;
                            // If user selected a new image, upload it to Firebase Storage
                            if (updatedImageFile != null) {
                              final uploadedUrl = await _uploadFileToStorage(
                                updatedImageFile!,
                              );
                              if (uploadedUrl != null) {
                                imageToSave = uploadedUrl;
                              }
                            }

                            await FirebaseFirestore.instance
                                .collection('shops')
                                .doc(shopOwnerId)
                                .collection('products')
                                .doc(item.id)
                                .update({
                                  "name": brandCtrl.text,
                                  "description": descCtrl.text,
                                  "price": double.tryParse(priceCtrl.text) ?? 0,
                                  "image": imageToSave,
                                  "updatedAt": FieldValue.serverTimestamp(),
                                });
                          }
                        }
                        if (context.mounted) {
                          return Navigator.pop(context);
                        }
                        fetchProducts();
                      },
                      child: const Text("Save Changes"),
                    ),
                    const SizedBox(height: 8),
                    // Delete button
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: const Text('Delete product'),
                            content: const Text(
                              'Are you sure you want to delete this product?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(c, true),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          final user = FirebaseAuth.instance.currentUser;
                          if (user != null) {
                            final shopOwnerId = user.uid;
                            try {
                              // Attempt to remove storage file if it's a remote URL
                              if (item.itemImagePath.startsWith('http')) {
                                try {
                                  final ref = FirebaseStorage.instance
                                      .refFromURL(item.itemImagePath);
                                  await ref.delete();
                                } catch (e) {
                                  log(
                                    'Could not delete image from storage: $e',
                                  );
                                }
                              }

                              await FirebaseFirestore.instance
                                  .collection('shops')
                                  .doc(shopOwnerId)
                                  .collection('products')
                                  .doc(item.id)
                                  .delete();
                            } catch (e) {
                              log('Error deleting product: $e');
                            }
                          }
                          if (context.mounted) {
                            Navigator.pop(context);
                          }
                          fetchProducts();
                        }
                      },
                      child: const Text('Delete Product'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedProductCard extends StatefulWidget {
  final Shopmodel item;
  final Duration delay;
  final VoidCallback onTap;

  const _AnimatedProductCard({
    required this.item,
    required this.delay,
    required this.onTap,
  });

  @override
  State<_AnimatedProductCard> createState() => _AnimatedProductCardState();
}

class _AnimatedProductCardState extends State<_AnimatedProductCard> {
  bool _visible = false;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    if (widget.delay > Duration.zero) {
      Future.delayed(widget.delay, () {
        if (mounted) setState(() => _visible = true);
      });
    } else {
      _visible = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      opacity: _visible ? 1 : 0,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) {
            setState(() => _pressed = false);
            widget.onTap();
          },
          onTapCancel: () => setState(() => _pressed = false),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: widget.item.itemImagePath.startsWith('http')
                      ? Hero(
                          tag: widget.item.id ?? widget.item.itemBrand,
                          child: Image.network(
                            widget.item.itemImagePath,
                            height: 120,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Image.file(
                          File(widget.item.itemImagePath),
                          height: 120,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.itemBrand,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Rs.\$${widget.item.itemPrice}",
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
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
