import 'dart:io';
import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class AddEditProductFirebase extends StatefulWidget {
  final Map<String, dynamic>? existingProduct; // for edit purpose
  const AddEditProductFirebase({this.existingProduct, super.key});

  @override
  State<AddEditProductFirebase> createState() => _AddEditProductFirebaseState();
}

class _AddEditProductFirebaseState extends State<AddEditProductFirebase> {
  final _nameCtr = TextEditingController();
  final _descCtr = TextEditingController();
  final _priceCtr = TextEditingController();
  final _brandCtr = TextEditingController();
  String category = 'Jeans';
  File? _image;
  final picker = ImagePicker();
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingProduct != null) {
      _nameCtr.text = widget.existingProduct!['name'] ?? '';
      _descCtr.text = widget.existingProduct!['description'] ?? '';
      _priceCtr.text = widget.existingProduct!['price']?.toString() ?? '';
      _brandCtr.text = widget.existingProduct!['brand'] ?? '';
      category = widget.existingProduct!['category'] ?? 'Jeans';
    }
  }

  // 🔹 Image picker bottom sheet
  Future<void> pickImageSource() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_library,
                color: Colors.blueAccent,
              ),
              title: const Text("Choose from Gallery"),
              onTap: () async {
                Navigator.pop(context);
                final file = await picker.pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 80,
                );
                if (file != null) setState(() => _image = File(file.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.deepPurple),
              title: const Text("Take a Photo"),
              onTap: () async {
                Navigator.pop(context);
                final file = await picker.pickImage(
                  source: ImageSource.camera,
                  imageQuality: 80,
                );
                if (file != null) setState(() => _image = File(file.path));
              },
            ),
          ],
        ),
      ),
    );
  }

  // 🔹 Upload product to Firebase
  Future<void> uploadProduct() async {
    if (_nameCtr.text.isEmpty ||
        _descCtr.text.isEmpty ||
        _priceCtr.text.isEmpty ||
        _brandCtr.text.isEmpty ||
        (_image == null && widget.existingProduct == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please fill all fields and select image"),
        ),
      );
      return;
    }

    try {
      setState(() => isLoading = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("User not logged in!")));
        return;
      }

      String imageUrl = widget.existingProduct?['image'] ?? '';

      // upload new image if selected
      if (_image != null) {
        final fileName = DateTime.now().millisecondsSinceEpoch.toString();
        final ref = FirebaseStorage.instance.ref().child(
          'product_images/$fileName.jpg',
        );
        await ref.putFile(_image!);
        imageUrl = await ref.getDownloadURL();
      }

      final productData = {
        'name': _nameCtr.text.trim(),
        'description': _descCtr.text.trim(),
        'brand': _brandCtr.text.trim(),
        'price': double.parse(_priceCtr.text),
        'category': category,
        'image': imageUrl,
        'createdAt': FieldValue.serverTimestamp(),
      };

      final firestore = FirebaseFirestore.instance;
      final shopRef = firestore.collection('shops').doc(user.uid);

      if (widget.existingProduct == null) {
        // New product
        await shopRef.collection('products').add(productData);
      } else {
        // Update existing product
        await shopRef
            .collection('products')
            .doc(widget.existingProduct!['id'])
            .update(productData);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existingProduct == null
                ? "Product added successfully!"
                : "Product updated successfully!",
          ),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      log("Error uploading product: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Enhanced input decoration with responsive sizing
  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.8),
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(icon, color: Colors.orange, size: 24),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.orange, width: 2),
      ),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.1),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingProduct != null;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // Responsive padding based on screen size
    final horizontalPadding = screenWidth > 600 ? 40.0 : 20.0;
    final verticalPadding = screenHeight > 800 ? 30.0 : 20.0;

    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          isEdit ? 'Edit Product' : 'Add Product',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(Icons.arrow_back_ios, color: Colors.white),
        ),
        backgroundColor: const Color(0xff0F2027),
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: Colors.orange,
                    strokeWidth: 3,
                  ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: verticalPadding,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(screenWidth > 600 ? 30 : 24),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(24),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Product Image Section - Enhanced
                        GestureDetector(
                          onTap: pickImageSource,
                          child: Container(
                            height: screenHeight > 800 ? 240 : 200,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.orange.withValues(alpha: 0.4),
                                width: 2,
                              ),
                            ),
                            child:
                                _image == null &&
                                    (widget.existingProduct == null ||
                                        widget.existingProduct!['image'] ==
                                            null)
                                ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo,
                                        size: screenWidth > 600 ? 60 : 50,
                                        color: Colors.orange,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        "Tap to upload product image",
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.8,
                                          ),
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  )
                                : ClipRRect(
                                    borderRadius: BorderRadius.circular(18),
                                    child: _image != null
                                        ? Image.file(
                                            _image!,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                          )
                                        : Image.network(
                                            widget.existingProduct!['image'],
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            errorBuilder: (_, _, _) =>
                                                Container(
                                                  color: Colors.grey[300],
                                                  child: const Icon(
                                                    Icons.error,
                                                    color: Colors.red,
                                                    size: 50,
                                                  ),
                                                ),
                                          ),
                                  ),
                          ),
                        ),

                        SizedBox(height: screenHeight > 800 ? 30 : 24),

                        // Product Name Field - Full Width
                        SizedBox(
                          width: double.infinity,
                          child: TextField(
                            controller: _nameCtr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: _inputDecoration(
                              'Product Name',
                              Icons.shopping_bag,
                            ),
                          ),
                        ),

                        SizedBox(height: screenHeight > 800 ? 24 : 20),

                        // Description Field - Full Width, Multi-line
                        SizedBox(
                          width: double.infinity,
                          child: TextField(
                            controller: _descCtr,
                            maxLines: 4,
                            minLines: 3,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: _inputDecoration(
                              'Product Description',
                              Icons.description,
                            ),
                          ),
                        ),

                        SizedBox(height: screenHeight > 800 ? 24 : 20),

                        // Price and Category Row - Responsive
                        screenWidth > 600
                            ? Row(
                                children: [
                                  // Price Field - Takes 40% width on larger screens
                                  Expanded(
                                    flex: 2,
                                    child: Container(
                                      child: TextField(
                                        controller: _priceCtr,
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        decoration: _inputDecoration(
                                          'Price (₹)',
                                          Icons.currency_rupee,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 20),
                                  // Category Dropdown - Takes 60% width on larger screens
                                  Expanded(
                                    flex: 3,
                                    child: Container(
                                      child: DropdownButtonFormField<String>(
                                        initialValue: category,
                                        dropdownColor: const Color(0xFF2C5364),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                        ),
                                        items:
                                            [
                                                  'Jeans',
                                                  'Shirts',
                                                  'T-Shirts',
                                                  'Hoodies',
                                                  'Others',
                                                ]
                                                .map(
                                                  (e) => DropdownMenuItem(
                                                    value: e,
                                                    child: Text(
                                                      e,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                        onChanged: (v) => setState(
                                          () => category = v ?? category,
                                        ),
                                        decoration: _inputDecoration(
                                          'Category',
                                          Icons.category,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  // Price Field - Full Width on smaller screens
                                  SizedBox(
                                    width: double.infinity,
                                    child: TextField(
                                      controller: _priceCtr,
                                      keyboardType: TextInputType.number,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      decoration: _inputDecoration(
                                        'Price (₹)',
                                        Icons.currency_rupee,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 20),
                                  // Category Dropdown - Full Width on smaller screens
                                  SizedBox(
                                    width: double.infinity,
                                    child: DropdownButtonFormField<String>(
                                      initialValue: category,
                                      dropdownColor: const Color(0xFF2C5364),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                      ),
                                      items:
                                          [
                                                'Jeans',
                                                'Shirts',
                                                'T-Shirts',
                                                'Hoodies',
                                                'Others',
                                              ]
                                              .map(
                                                (e) => DropdownMenuItem(
                                                  value: e,
                                                  child: Text(
                                                    e,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                      onChanged: (v) => setState(
                                        () => category = v ?? category,
                                      ),
                                      decoration: _inputDecoration(
                                        'Category',
                                        Icons.category,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                        SizedBox(height: screenHeight > 800 ? 24 : 20),

                        // Brand Field - Full Width
                        SizedBox(
                          width: double.infinity,
                          child: TextField(
                            controller: _brandCtr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: _inputDecoration(
                              'Brand Name',
                              Icons.local_offer,
                            ),
                          ),
                        ),

                        SizedBox(height: screenHeight > 800 ? 40 : 30),

                        // Save/Update Button - Full Width with Enhanced Design
                        Container(
                          width: double.infinity,
                          height: screenHeight > 800 ? 60 : 55,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Colors.orange, Color(0xFFFF6B35)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.orange.withValues(alpha: 0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: uploadProduct,
                              child: Center(
                                child: Text(
                                  isEdit ? 'Update Product' : 'Save Product',
                                  style: TextStyle(
                                    fontSize: screenWidth > 600 ? 18 : 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: screenHeight > 800 ? 20 : 16),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtr.dispose();
    _descCtr.dispose();
    _priceCtr.dispose();
    _brandCtr.dispose();
    super.dispose();
  }
}
