import 'dart:developer';
import 'dart:io';
import 'package:advisor_app/core/services/local_database_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class AddProductForm extends StatefulWidget {
  const AddProductForm({super.key});

  @override
  State<AddProductForm> createState() => AddProductFormState();
}

class AddProductFormState extends State<AddProductForm> {
  final TextEditingController itembrandController = TextEditingController();
  final TextEditingController itemdesController = TextEditingController();
  final TextEditingController itempriceController = TextEditingController();

  File? selectedImage;
  final ImagePicker picker = ImagePicker();
  String? selectedType;
  final Sqdatabase db = Sqdatabase();

  // 🔹 Pick image from gallery
  Future<void> pickImage() async {
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() => selectedImage = File(pickedFile.path));
    }
  }

  void selectType(String type) {
    setState(() => selectedType = type);
  }

  // 🔹 Upload product
  Future<void> uploadProduct() async {
    // Validate fields
    if (itembrandController.text.isEmpty ||
        itemdesController.text.isEmpty ||
        selectedType == null ||
        itempriceController.text.isEmpty ||
        selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please fill all fields and select an image"),
        ),
      );
      return;
    }

    try {
      // Get current logged-in shop owner UID
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("User not logged in!")));
        return;
      }
      final String shopOwnerId = user.uid;

      // 1. Upload image to Firebase Storage
      final fileName = DateTime.now().millisecondsSinceEpoch.toString();
      final storageRef = FirebaseStorage.instance.ref().child(
        'product_images/$fileName.jpg',
      );
      await storageRef.putFile(selectedImage!);
      final String imageUrl = await storageRef.getDownloadURL();

      // 2. Save product data under shopOwnerID → shops/{uid}/products
      final firestore = FirebaseFirestore.instance;
      await firestore
          .collection('shops')
          .doc(shopOwnerId)
          .collection('products')
          .add({
            'name': itembrandController.text,
            'description': itemdesController.text,
            'size': selectedType,
            'price': double.parse(itempriceController.text),
            'image': imageUrl,
            'createdAt': FieldValue.serverTimestamp(),
          });

      // ✅ 3. Optional — Save locally using SQLite
      await db.inserData({
        'itemBrand': itembrandController.text,
        'itemDescription': itemdesController.text,
        'itemType': selectedType,
        'itemPrice': itempriceController.text,
        'itemImagePath': selectedImage!.path,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Product added successfully!")),
      );

      Navigator.pop(context, true);
    } catch (e) {
      log("Error adding product: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to add product: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromRGBO(111, 81, 255, 1),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff6A11CB), Color(0xff2575FC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 60),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const SizedBox(width: 50),
                  const Text(
                    "Add New Product",
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Item Brand
              _buildInputField("Item Brand", itembrandController),
              const SizedBox(height: 20),

              // Item Description
              _buildInputField(
                "Item Description",
                itemdesController,
                multiline: true,
              ),
              const SizedBox(height: 20),

              // Image Picker
              GestureDetector(
                onTap: pickImage,
                child: Center(
                  child: Container(
                    height: 250,
                    width: 200,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: selectedImage == null
                        ? const Icon(
                            Icons.camera_alt,
                            size: 50,
                            color: Colors.grey,
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              selectedImage!,
                              fit: BoxFit.cover,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                "Select Size",
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  selectSizeButton("M"),
                  selectSizeButton("L"),
                  selectSizeButton("XL"),
                ],
              ),
              const SizedBox(height: 20),

              // Price
              _buildInputField(
                "Item Price",
                itempriceController,
                inputType: TextInputType.number,
              ),
              const SizedBox(height: 30),

              // Submit Button
              Center(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 50,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: uploadProduct,
                  child: const Text(
                    "Submit",
                    style: TextStyle(
                      color: Colors.deepPurple,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // 🔹 Reusable TextField widget
  Widget _buildInputField(
    String label,
    TextEditingController controller, {
    bool multiline = false,
    TextInputType? inputType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        maxLines: multiline ? null : 1,
        keyboardType: inputType,
        decoration: InputDecoration(
          labelText: label,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 16,
          ),
        ),
      ),
    );
  }

  //  Select size button
  Widget selectSizeButton(String type) {
    final bool isSelected = selectedType == type;
    return GestureDetector(
      onTap: () => selectType(type),
      child: Container(
        height: 50,
        width: 70,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          type,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
