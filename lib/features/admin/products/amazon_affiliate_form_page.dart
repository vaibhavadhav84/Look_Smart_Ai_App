import 'dart:io';
import 'package:advisor_app/data/controllers/amazon_affiliate_controller.dart';
import 'package:advisor_app/data/models/amazon_affiliate_model.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

// This class creates a form screen where admin can add Amazon affiliate products
class AmazonAffiliateFormPage extends StatefulWidget {
  // This variable holds data if we are editing an existing product
  final AmazonAffiliateModel? existingProduct;
  // This boolean tells if we are in editing mode or adding new product
  final bool isEditing;

  const AmazonAffiliateFormPage({
    super.key,
    this.existingProduct,
    this.isEditing = false,
  });

  @override
  State<AmazonAffiliateFormPage> createState() =>
      _AmazonAffiliateFormPageState();
}

// This class manages the form state and handles all form operations
class _AmazonAffiliateFormPageState extends State<AmazonAffiliateFormPage> {
  // This key is used to validate the entire form before submission
  final _formKey = GlobalKey<FormState>();
  // This controller handles all Amazon product related operations like save, update, validate
  final AmazonAffiliateAdminController _controller =
      AmazonAffiliateAdminController();

  // This instance handles image picking from gallery or camera
  final ImagePicker _imagePicker = ImagePicker();

  // This controller manages the product name text input field
  final TextEditingController _productNameController = TextEditingController();
  // This controller manages the product description text input field
  final TextEditingController _productDescriptionController =
      TextEditingController();
  // This controller manages the brand name text input field
  final TextEditingController _brandController = TextEditingController();
  // This controller manages the Amazon ASIN text input field
  final TextEditingController _asinController = TextEditingController();
  // This controller manages the affiliate URL text input field
  final TextEditingController _affiliateUrlController = TextEditingController();
  // This controller manages the original price text input field
  final TextEditingController _originalPriceController =
      TextEditingController();
  // This controller manages the sale price text input field
  final TextEditingController _salePriceController = TextEditingController();
  // This controller manages the image URL text input field
  final TextEditingController _imageUrlController = TextEditingController();
  // This controller manages the Amazon rating text input field
  final TextEditingController _amazonRatingController = TextEditingController();

  // This variable stores the currently selected category from dropdown
  String _selectedCategory = 'shirts';
  // This variable stores the currently selected size from dropdown
  String _selectedSize = 'M';
  // This variable stores the currently selected color from dropdown
  String _selectedColor = 'Black';
  // This variable stores the currently selected gender from dropdown
  String _selectedGender = 'Men';
  // This variable stores whether the product is active or inactive
  bool _isActive = true;
  // This variable stores whether the product is featured or not
  bool _isFeatured = false;
  // This variable tracks if form is being submitted to show loading indicator
  bool _isLoading = false;
  // This variable tracks if image is being uploaded to Firebase Storage
  bool _isImageUploading = false;

  // This variable holds the selected image file from gallery
  File? _selectedImageFile;
  // This variable stores the uploaded image URL from Firebase Storage
  String? _uploadedImageUrl;

  // This list contains all available category options for dropdown
  final List<String> _categories = [
    'shirts',
    't-shirts',
    'hoodies',
    'sweatshirts',
    'jeans',
  ];
  // This list contains all available size options for dropdown
  final List<String> _sizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
  // This list contains all available color options for dropdown
  final List<String> _colors = [
    'Black',
    'White',
    'Blue',
    'Red',
    'Green',
    'Grey',
    'Navy',
    'Other',
  ];
  // This list contains all available gender options for dropdown
  final List<String> _genders = ['Men', 'Women', 'Unisex'];

  // This method runs when the screen is first loaded and sets up initial data
  @override
  void initState() {
    super.initState();
    if (widget.isEditing && widget.existingProduct != null) {
      _fillFormWithExistingData();
    }
  }

  // This method fills the form fields with existing product data when editing
  void _fillFormWithExistingData() {
    final product = widget.existingProduct!;
    _productNameController.text = product.productName;
    _productDescriptionController.text = product.productDescription;
    _brandController.text = product.brand;
    _asinController.text = product.amazonASIN;
    _affiliateUrlController.text = product.affiliateUrl;
    _originalPriceController.text = product.originalPrice;
    _salePriceController.text = product.salePrice;
    _imageUrlController.text = product.imageUrl;
    _amazonRatingController.text = product.amazonRating;

    _selectedCategory = product.category;
    _selectedSize = product.size;
    _selectedColor = product.color;
    _selectedGender = product.gender;
    _isActive = product.isActive;
    _isFeatured = product.isFeatured;
  }

  // This method cleans up resources when the screen is closed to prevent memory leaks
  @override
  void dispose() {
    _productNameController.dispose();
    _productDescriptionController.dispose();
    _brandController.dispose();
    _asinController.dispose();
    _affiliateUrlController.dispose();
    _originalPriceController.dispose();
    _salePriceController.dispose();
    _imageUrlController.dispose();
    _amazonRatingController.dispose();
    super.dispose();
  }

  // This method handles image selection from gallery
  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedImageFile = File(pickedFile.path);
        });

        // Upload image to Firebase Storage
        await _uploadImageToFirebase();
      }
    } catch (e) {
      _showErrorMessage('Error selecting image: $e');
    }
  }

  // This method uploads selected image to Firebase Storage and gets download URL
  Future<void> _uploadImageToFirebase() async {
    if (_selectedImageFile == null) return;

    setState(() {
      _isImageUploading = true;
    });

    try {
      // Create unique filename
      final String fileName =
          'amazon_products/${DateTime.now().millisecondsSinceEpoch}.jpg';

      // Upload to Firebase Storage
      final Reference storageRef = FirebaseStorage.instance.ref().child(
        fileName,
      );
      final UploadTask uploadTask = storageRef.putFile(_selectedImageFile!);

      // Wait for upload completion
      final TaskSnapshot snapshot = await uploadTask;

      // Get download URL
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      setState(() {
        _uploadedImageUrl = downloadUrl;
        _imageUrlController.text = downloadUrl;
        _isImageUploading = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Image uploaded successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      setState(() {
        _isImageUploading = false;
      });
      _showErrorMessage('Error uploading image: $e');
    }
  }

  // This method builds and displays the complete form UI on screen
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit Amazon Product' : 'Add Amazon Product',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.deepPurple,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(30),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _createSectionTitle('Product Information'),
                        _createProductInfoSection(),
                        const SizedBox(height: 30),

                        _createSectionTitle('Amazon Details'),
                        _createAmazonDetailsSection(),
                        const SizedBox(height: 30),

                        _createSectionTitle('Pricing & Images'),
                        _createPricingImageSection(),
                        const SizedBox(height: 30),

                        _createSectionTitle('Product Attributes'),
                        _createAttributesSection(),
                        const SizedBox(height: 30),

                        _createSectionTitle('Status Settings'),
                        _createStatusSection(),
                        const SizedBox(height: 40),

                        _createSubmitButton(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  // This method creates a section title with underline for visual separation
  Widget _createSectionTitle(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.deepPurple,
          ),
        ),
        const SizedBox(height: 4),
        Container(height: 2, width: 50, color: Colors.deepPurple),
        const SizedBox(height: 20),
      ],
    );
  }

  // This method creates the product information input section with name, description, category, brand
  Widget _createProductInfoSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _createTextInput(
            controller: _productNameController,
            labelText: 'Product Name *',
            hintText: 'Enter product name (e.g., Levis Men Casual Shirt)',
            validationFunction: (value) {
              if (value == null || value.isEmpty) {
                return 'Product name is required';
              }
              if (value.length < 5) {
                return 'Product name must be at least 5 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),

          _createTextInput(
            controller: _productDescriptionController,
            labelText: 'Product Description *',
            hintText: 'Enter detailed product description',
            maxLines: 4,
            validationFunction: (value) {
              if (value == null || value.isEmpty) {
                return 'Description is required';
              }
              if (value.length < 20) {
                return 'Description must be at least 20 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _createDropdown(
                    labelText: 'Category *',
                    currentValue: _selectedCategory,
                    optionsList: _categories,
                    onChangeFunction: (value) {
                      setState(() {
                        _selectedCategory = value!;
                      });
                    },
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: 5,
                  ), // This padding prevents overflow on left side
                  child: _createTextInput(
                    controller: _brandController,
                    labelText: 'Brand *',
                    hintText: 'e.g., Levis, Nike, Adidas',
                    validationFunction: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Brand is required';
                      }
                      return null;
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // This method creates Amazon specific details section with ASIN, affiliate URL, rating
  Widget _createAmazonDetailsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _createTextInput(
            controller: _asinController,
            labelText: 'Amazon ASIN *',
            hintText: 'e.g., B08XYZ1234 (10 characters)',
            validationFunction: (value) {
              if (value == null || value.isEmpty) {
                return 'ASIN is required';
              }
              if (!_controller.isValidASIN(value)) {
                return 'Invalid ASIN format (should be 10 alphanumeric characters)';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),

          _createTextInput(
            controller: _affiliateUrlController,
            labelText: 'Amazon Affiliate URL *',
            hintText: 'https://www.amazon.in/dp/B08XYZ1234/?tag=yourtag-21',
            maxLines: 3,
            validationFunction: (value) {
              if (value == null || value.isEmpty) {
                return 'Affiliate URL is required';
              }
              if (!_controller.isValidAffiliateUrl(value)) {
                return 'Invalid affiliate URL format';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),

          _createTextInput(
            controller: _amazonRatingController,
            labelText: 'Amazon Rating',
            hintText: 'e.g., 4.2',
            inputType: const TextInputType.numberWithOptions(decimal: true),
            validationFunction: (value) {
              if (value != null && value.isNotEmpty) {
                final rating = double.tryParse(value);
                if (rating == null || rating < 0 || rating > 5) {
                  return 'Rating must be between 0.0 and 5.0';
                }
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  // This method creates pricing and image section with gallery option
  Widget _createPricingImageSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    right: 10,
                  ), // This padding prevents overflow on right side
                  child: _createTextInput(
                    controller: _originalPriceController,
                    labelText: 'Original Price *',
                    hintText: '1999',
                    inputType: TextInputType.number,
                    validationFunction: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Original price is required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Enter valid price';
                      }
                      return null;
                    },
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: 5,
                  ), // This padding prevents overflow on left side
                  child: _createTextInput(
                    controller: _salePriceController,
                    labelText: 'Sale Price *',
                    hintText: '1499',
                    inputType: TextInputType.number,
                    validationFunction: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Sale price is required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Enter valid price';
                      }
                      return null;
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Image URL Input Field
          _createTextInput(
            controller: _imageUrlController,
            labelText: 'Product Image URL *',
            hintText: 'https://m.media-amazon.com/images/I/... or use gallery',
            validationFunction: (value) {
              if (value == null || value.isEmpty) {
                return 'Image URL is required';
              }

              // This pattern checks if URL is valid and has proper image extension
              final validUrlPattern = RegExp(
                r'^https?://.*\.(jpg|jpeg|png|gif|webp)(\?.*)?$',
                caseSensitive: false,
              );

              if (!validUrlPattern.hasMatch(value)) {
                return 'Enter valid image URL (jpg, png, gif, webp)';
              }

              return null;
            },
          ),
          const SizedBox(height: 16),

          // Gallery Selection Button and Preview Section
          Row(
            children: [
              // Gallery Button
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isImageUploading ? null : _pickImageFromGallery,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: _isImageUploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.photo_library),
                  label: Text(
                    _isImageUploading ? 'Uploading...' : 'Select from Gallery',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),

              // Image Preview (if selected)
              if (_selectedImageFile != null) ...[
                const SizedBox(width: 16),
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.deepPurple, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.file(_selectedImageFile!, fit: BoxFit.cover),
                  ),
                ),
              ],
            ],
          ),

          // Upload Status Message
          if (_uploadedImageUrl != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Image uploaded successfully!',
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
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

  // This method creates product attributes section with size, color, gender dropdowns
  Widget _createAttributesSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    right: 10,
                  ), // This padding prevents overflow on right side
                  child: _createDropdown(
                    labelText: 'Size *',
                    currentValue: _selectedSize,
                    optionsList: _sizes,
                    onChangeFunction: (value) {
                      setState(() {
                        _selectedSize = value!;
                      });
                    },
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: 5,
                  ), // This padding prevents overflow on left side
                  child: _createDropdown(
                    labelText: 'Color *',
                    currentValue: _selectedColor,
                    optionsList: _colors,
                    onChangeFunction: (value) {
                      setState(() {
                        _selectedColor = value!;
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          _createDropdown(
            labelText: 'Gender *',
            currentValue: _selectedGender,
            optionsList: _genders,
            onChangeFunction: (value) {
              setState(() {
                _selectedGender = value!;
              });
            },
          ),
        ],
      ),
    );
  }

  // This method creates status toggles section for active and featured product settings
  Widget _createStatusSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _createToggleSwitch(
            titleText: 'Product Active',
            subtitleText: 'Show this product to users',
            currentValue: _isActive,
            onChangeFunction: (value) {
              setState(() {
                _isActive = value;
              });
            },
          ),
          const Divider(),
          _createToggleSwitch(
            titleText: 'Featured Product',
            subtitleText: 'Mark as featured for better visibility',
            currentValue: _isFeatured,
            onChangeFunction: (value) {
              setState(() {
                _isFeatured = value;
              });
            },
          ),
        ],
      ),
    );
  }

  // This method creates the submit button that saves the product to Firebase
  Widget _createSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleFormSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(
                widget.isEditing ? 'Update Product' : 'Add Product',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  // This method creates a text input field with validation and styling
  Widget _createTextInput({
    required TextEditingController controller,
    required String labelText,
    required String hintText,
    TextInputType? inputType,
    int maxLines = 1,
    String? Function(String?)? validationFunction,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: inputType,
      maxLines: maxLines,
      validator: validationFunction,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  // This method creates a dropdown field with options list and validation
  Widget _createDropdown({
    required String labelText,
    required String currentValue,
    required List<String> optionsList,
    required void Function(String?) onChangeFunction,
  }) {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: currentValue,
      items: optionsList.map((item) {
        return DropdownMenuItem(value: item, child: Text(item));
      }).toList(),
      onChanged: onChangeFunction,
      decoration: InputDecoration(
        labelText: labelText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  // This method creates a toggle switch for boolean values like active/inactive
  Widget _createToggleSwitch({
    required String titleText,
    required String subtitleText,
    required bool currentValue,
    required void Function(bool) onChangeFunction,
  }) {
    return SwitchListTile(
      title: Text(
        titleText,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitleText),
      value: currentValue,
      onChanged: onChangeFunction,
      activeThumbColor: Colors.deepPurple,
    );
  }

  // This method handles form submission, validates data, and saves to Firebase
  Future<void> _handleFormSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('Admin not authenticated');
      }

      final product = AmazonAffiliateModel(
        id: widget.existingProduct?.id,
        productName: _productNameController.text.trim(),
        productDescription: _productDescriptionController.text.trim(),
        category: _selectedCategory,
        brand: _brandController.text.trim(),
        amazonASIN: _asinController.text.trim().toUpperCase(),
        affiliateUrl: _affiliateUrlController.text.trim(),
        originalPrice: _originalPriceController.text.trim(),
        salePrice: _salePriceController.text.trim(),
        imageUrl: _imageUrlController.text.trim(),
        amazonRating: _amazonRatingController.text.trim().isEmpty
            ? '0.0'
            : _amazonRatingController.text.trim(),
        size: _selectedSize,
        color: _selectedColor,
        gender: _selectedGender,
        isActive: _isActive,
        isFeatured: _isFeatured,
        addedBy: currentUser.uid,
      );

      bool isSuccess;
      if (widget.isEditing) {
        isSuccess = await _controller.updateAmazonProduct(
          widget.existingProduct!.id!,
          product,
        );
      } else {
        isSuccess = await _controller.addAmazonProduct(product);
      }

      if (isSuccess) {
        _showSuccessMessage();
      }
    } catch (e) {
      _showErrorMessage(e.toString());
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // This method shows success dialog when product is saved successfully
  void _showSuccessMessage() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Success'),
        content: Text(
          widget.isEditing
              ? 'Product updated successfully!'
              : 'Product added successfully!',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // This method shows error dialog when there is an issue saving product
  void _showErrorMessage(String errorText) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text('Failed to save product: $errorText'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
