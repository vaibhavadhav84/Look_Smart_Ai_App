import 'dart:async';
import 'dart:io';

import 'package:advisor_app/Auth_Services/auth_services.dart';
import 'package:advisor_app/custom_widget/custom_snackbar.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Store_Owner)/storeowner_sign_in_withemailpass.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Add this import for input formatters
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

class StoreOwnerSignUp extends StatefulWidget {
  const StoreOwnerSignUp({super.key});

  @override
  State<StoreOwnerSignUp> createState() => _StoreOwnerSignUpState();
}

class _StoreOwnerSignUpState extends State<StoreOwnerSignUp>
    with SingleTickerProviderStateMixin {
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;
  late Timer _sliderTimer;
  final PageController _pageController = PageController();

  // Text Controllers
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController shopNameController = TextEditingController();
  final TextEditingController areaController = TextEditingController();
  final TextEditingController phonenumberController =
      TextEditingController(); // Already exists

  File? _pickedImage;
  bool _uploadingImage = false;
  bool _isLoading = false; // Add loading state

  @override
  void initState() {
    super.initState();

    // Floating logo animation
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _logoAnimation = Tween<double>(begin: 0, end: 15).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    // Auto-slide PageView every 3 seconds
    _sliderTimer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (_pageController.hasClients) {
        int nextPage = _pageController.page?.round() ?? 0;
        nextPage = (nextPage + 1) % 3;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _sliderTimer.cancel();
    _logoController.dispose();
    _pageController.dispose();
    emailController.dispose();
    passwordController.dispose();
    shopNameController.dispose();
    areaController.dispose();
    phonenumberController.dispose();
    super.dispose();
  }

  // Validation Methods
  bool _validateInputs() {
    if (shopNameController.text.trim().isEmpty) {
      _showError("Please enter shop name");
      return false;
    }
    if (areaController.text.trim().isEmpty) {
      _showError("Please enter area");
      return false;
    }
    if (phonenumberController.text.trim().isEmpty) {
      _showError("Please enter phone number");
      return false;
    }
    if (phonenumberController.text.trim().length < 10) {
      _showError("Please enter valid phone number");
      return false;
    }
    if (emailController.text.trim().isEmpty) {
      _showError("Please enter email");
      return false;
    }
    if (passwordController.text.trim().isEmpty) {
      _showError("Please enter password");
      return false;
    }
    if (passwordController.text.trim().length < 6) {
      _showError("Password should be at least 6 characters");
      return false;
    }
    return true;
  }

  void _showError(String message) {
    CustomSnackbar().showCustomSnacker(context, message, bgColor: Colors.red);
  }

  Future<void> _pickImage(ImageSource src) async {
    try {
      final ip = ImagePicker();
      final x = await ip.pickImage(
        source: src,
        maxWidth: 1200,
        imageQuality: 80,
      );
      if (x == null) return;
      setState(() => _pickedImage = File(x.path));
    } catch (e) {
      debugPrint('pick image error: $e');
    }
  }

  Future<String?> _uploadPickedImage(String uid) async {
    if (_pickedImage == null) return null;
    try {
      setState(() => _uploadingImage = true);
      final ref = FirebaseStorage.instance
          .ref()
          .child('shops')
          .child(uid)
          .child('profile.jpg');
      await ref.putFile(_pickedImage!);
      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint('upload image error: $e');
      return null;
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  Future<Position> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error(
        'Location permissions are permanently denied, cannot request.',
      );
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  Future<void> _handleSignUp() async {
    if (!_validateInputs()) return;

    setState(() => _isLoading = true);

    final authService = AuthService();
    try {
      final user = await authService.signUpWithEmail(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        phone: phonenumberController.text.trim(),
        role: "storeowner",
      );

      if (user != null) {
        Position position = await _determinePosition();
        String? uploadedUrl = await _uploadPickedImage(user.uid);

        // Enhanced Shop Data with Contact Information
        await FirebaseFirestore.instance.collection('shops').doc(user.uid).set({
          // Basic Shop Information
          'name': shopNameController.text.trim(),
          'area': areaController.text.trim(),
          'city': areaController.text.trim(), // Alternative field
          'location': areaController.text.trim(), // Alternative field
          'latitude': position.latitude,
          'longitude': position.longitude,
          'image':
              uploadedUrl ??
              'https://cdn-icons-png.flaticon.com/512/3515/3515583.png',
          'profileImage':
              uploadedUrl ??
              'https://cdn-icons-png.flaticon.com/512/3515/3515583.png',
          'time': 'Open', // Default status
          // Enhanced Contact Fields for Owner
          'ownerPhone': phonenumberController.text.trim(),
          'phone': phonenumberController.text.trim(), // Alternative field
          'contactNumber': phonenumberController.text
              .trim(), // Alternative field
          'whatsappNumber': phonenumberController.text
              .trim(), // Same as phone by default
          'ownerEmail': emailController.text.trim(),
          'email': emailController.text.trim(), // Alternative field
          'ownerName': shopNameController.text
              .trim(), // Shop name as owner name initially
          'ownerId': user.uid,
          'businessHours':
              'Mon-Sun 9:00 AM - 9:00 PM', // Default business hours
          // Enhanced Follow System Fields
          'followersCount': 0,
          'followers': [], // Empty array initially
          // Metadata
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        CustomSnackbar().showCustomSnacker(
          context,
          "Shop registered successfully!",
          bgColor: Colors.green,
        );

        // Clear form
        _clearForm();
        Navigator.of(context).pop();
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      CustomSnackbar().showCustomSnacker(
        context,
        error.message ?? "Signup failed",
        bgColor: Colors.red,
      );
    } catch (e) {
      if (!mounted) return;
      CustomSnackbar().showCustomSnacker(
        context,
        e.toString(),
        bgColor: Colors.red,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _clearForm() {
    emailController.clear();
    passwordController.clear();
    shopNameController.clear();
    areaController.clear();
    phonenumberController.clear();
    setState(() => _pickedImage = null);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 30),

                // Floating Logo Animation
                AnimatedBuilder(
                  animation: _logoAnimation,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, _logoAnimation.value),
                      child: child,
                    );
                  },
                  child: Center(
                    child: Container(
                      height: 120,
                      width: 120,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Colors.blueGrey, Colors.blueAccent],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(150),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(150),
                        child: Image.asset("assets/images/splash2.png"),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 25),

                // Register Form
                AnimatedContainer(
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeInOut,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        "Store Owner Register",
                        style: GoogleFonts.poppins(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 25),

                      // 🔹 Shop Name
                      _buildTextField(
                        controller: shopNameController,
                        labelText: "Shop Name",
                        hintText: "Enter your shop name",
                        prefixIcon: Icons.store,
                      ),
                      const SizedBox(height: 20),

                      // 🔹 Shop Area
                      _buildTextField(
                        controller: areaController,
                        labelText: "Area",
                        hintText: "Enter your shop area",
                        prefixIcon: Icons.location_city,
                      ),
                      const SizedBox(height: 20),

                      // 🔹 Phone Number Field (ENHANCED)
                      _buildTextField(
                        controller: phonenumberController,
                        labelText: "Phone Number",
                        hintText: "Enter contact number",
                        prefixIcon: Icons.phone,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // 🔹 Image picker
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _isLoading
                                ? null
                                : () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Camera'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff3f2b96),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: _isLoading
                                ? null
                                : () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Gallery'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff3f2b96),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (_uploadingImage)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(color: Colors.white),
                              SizedBox(width: 12),
                              Text(
                                "Uploading image...",
                                style: TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        ),

                      if (_pickedImage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          height: 120,
                          width: 120,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.grey.shade200,
                            border: Border.all(color: Colors.white, width: 2),
                            image: DecorationImage(
                              image: FileImage(_pickedImage!),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),

                      // Email
                      _buildTextField(
                        controller: emailController,
                        labelText: "Email",
                        hintText: "Enter your email",
                        prefixIcon: Icons.email,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 20),

                      // Password
                      _buildTextField(
                        controller: passwordController,
                        labelText: "Password",
                        hintText: "Enter your password",
                        prefixIcon: Icons.lock,
                        obscureText: true,
                      ),
                      const SizedBox(height: 25),

                      // Sign Up Button
                      SizedBox(
                        width: screenWidth * 0.7,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            backgroundColor: const Color(0xff3f2b96),
                            elevation: 8,
                          ),
                          onPressed: _isLoading ? null : _handleSignUp,
                          child: _isLoading
                              ? const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Text(
                                      "Creating Shop...",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  "Sign Up",
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Already Have Account
                GestureDetector(
                  onTap: _isLoading
                      ? null
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => StoreOwnerLoginwithEmail(),
                            ),
                          );
                        },
                  child: Text(
                    "Already have an account?",
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: _isLoading ? Colors.white54 : Colors.white,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Terms & Privacy
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                      children: const [
                        TextSpan(text: "By signing up, you agree to our "),
                        TextSpan(
                          text: "Terms ",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.lightBlueAccent,
                          ),
                        ),
                        TextSpan(text: "and "),
                        TextSpan(
                          text: "Privacy Policy",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color.fromARGB(255, 48, 79, 94),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Helper method to build consistent TextFields
  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required String hintText,
    required IconData prefixIcon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      enabled: !_isLoading,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixIcon: Icon(prefixIcon),
        filled: true,
        fillColor: _isLoading
            ? Colors.white.withValues(alpha: 0.5)
            : Colors.white.withValues(alpha: 0.9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xff3f2b96), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
    );
  }
}
