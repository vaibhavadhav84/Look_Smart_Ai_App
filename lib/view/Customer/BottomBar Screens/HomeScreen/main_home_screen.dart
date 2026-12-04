import 'dart:async';
import 'dart:ui';
import 'package:advisor_app/Auth_Services/ai_service.dart';
import 'package:advisor_app/model/shopmodel.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/AI%20Tools%20Screen/ai_tool_screen.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/AI%20Tools%20Screen/screen/ai_analysis_screen.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/AI%20Tools%20Screen/screen/body_shape_screen.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/AI%20Tools%20Screen/screen/grooming_tips_screen.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/AI%20Tools%20Screen/screen/hairstyle_screen.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/HomeScreen/search/search_result_screen.dart';
import 'package:advisor_app/view/StoreOwner/userHomefile/fav_screen.dart';
import 'package:advisor_app/view/StoreOwner/userHomefile/imagevirtual_button.dart';
import 'package:advisor_app/view/StoreOwner/userHomefile/shophomescreen.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:speech_to_text/speech_recognition_result.dart' as stt;
import 'package:speech_to_text/speech_to_text.dart' as stt;

class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen>
    with TickerProviderStateMixin {
  final _scrollController = ScrollController();
  late final AnimationController _suggestionAnimationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final stt.SpeechToText _speech;

  bool _speechInitializedOnce = false;
  bool _isListening = false;
  final bool _autoListen = true;
  String? _detectedBrand;
  int _activeIndex = 0;

  List<String> recentSearches = [];
  List<String> allSuggestions = [
    "Nike Air Shoes",
    "Adidas Hoodie",
    "Puma Running Jacket",
    "Zara Shirt",
    "Levi's Jeans",
    "Gucci Sunglasses",
    "H&M Pants",
    "Louis Vuitton Bag",
  ];
  List<String> filteredSuggestions = [];
  bool showSuggestions = false;

  final searchController = TextEditingController();
  final _localCarouselImages = [
    'assets/images/shirt1.png',
    'assets/images/watchimage.png',
    'assets/images/shoesimage.png',
  ];
  List<String> _carouselImages = [];

  final brandKeywords = [
    "Allen solly",
    "Nike",
    "Adidas",
    "Puma",
    "Levis",
    "zara",
    "Gucci",
    "H&M",
    "Louis Vuitton",
    "Reebok",
    "Under Armour",
  ];
  List<Map<String, dynamic>> _displayedProducts = [];

  // Gradient constants
  static const _darkGradient = LinearGradient(
    colors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const _headerGradient = LinearGradient(
    colors: [Color(0xFF0F2027), Color(0xFF203A43)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const _tryOnGradient = LinearGradient(
    colors: [Color(0xFF141E30), Color(0xFF243B55)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initSpeech();
    _initAnimations();
    _carouselImages = List.from(_localCarouselImages);
    _fetchCarouselFromFirestore();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    setState(() {
      _detectedBrand = null;
      _displayedProducts.clear();
      searchController.clear();
      showSuggestions = false;
    });
  }

  void _initAnimations() {
    _suggestionAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _suggestionAnimationController,
      curve: Curves.easeInOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.05),
      end: Offset.zero,
    ).animate(_fadeAnimation);
  }

  Future<void> _initSpeech() async {
    bool available = await _speech.initialize(
      onStatus: (status) async {
        if (status == 'done' || status == 'notListening') {
          if (mounted) setState(() => _isListening = false);

          if (_autoListen && mounted) {
            Future.delayed(const Duration(milliseconds: 30000), () {
              if (mounted && !_isListening) _startListening();
            });
          }
        }
      },
      onError: (error) => mounted ? setState(() => _isListening = false) : null,
    );

    //  Only start auto-listening once
    if (available && _autoListen && !_speechInitializedOnce) {
      _startListening();
      _speechInitializedOnce = true; // mark as done
    }
  }

  void _startListening() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    bool hasPermission =
        await _speech.hasPermission || await _speech.initialize();
    if (!hasPermission) return;

    setState(() => _isListening = true);
    await _speech.listen(
      localeId: 'en_US',
      // ignore: deprecated_member_use
      listenMode: stt.ListenMode.dictation,
      // ignore: deprecated_member_use
      partialResults: true,
      onResult: (stt.SpeechRecognitionResult result) async {
        final recognized = result.recognizedWords.trim();
        if (recognized.isEmpty) return;

        if (mounted) {
          setState(() {
            searchController.text = recognized;
            searchController.selection = TextSelection.fromPosition(
              TextPosition(offset: recognized.length),
            );
            showSuggestions = true;
          });
        }

        _fetchSuggestionsFromFirestore(recognized);
        final brand = _detectBrand(recognized);
        if (mounted) setState(() => _detectedBrand = brand);
        if (brand != null) await _loadDisplayedProductsForBrand(brand);
      },
    );
  }

  String? _detectBrand(String text) =>
      brandKeywords
          .firstWhere(
            (b) => text.toLowerCase().contains(b.toLowerCase()),
            orElse: () => '',
          )
          .isNotEmpty
      ? brandKeywords.firstWhere(
          (b) => text.toLowerCase().contains(b.toLowerCase()),
        )
      : null;

  Future<void> _fetchCarouselFromFirestore() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('carousel')
          .orderBy('order', descending: false)
          .limit(6)
          .get();
      if (!mounted) return;
      final images = snapshot.docs
          .map((doc) => doc.data()['image'].toString())
          .where((s) => s.isNotEmpty)
          .toList();
      if (images.isNotEmpty) setState(() => _carouselImages = images);
    } catch (e) {
      debugPrint('Carousel fetch error: $e');
    }
  }

  Future<List<String>> _fetchTrendingBrands() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('trending_brands')
          .limit(10)
          .get();
      return snapshot.docs
          .map((doc) => doc.data()['name'].toString())
          .where((s) => s.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('Trending fetch error: $e');
      return [];
    }
  }

  Future<void> _fetchSuggestionsFromFirestore(String query) async {
    if (query.isEmpty) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('suggestions')
          .where('name', isGreaterThanOrEqualTo: query)
          .where('name', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(6)
          .get();
      final dynamicSuggestions = snapshot.docs
          .map((doc) => doc.data()['name'].toString())
          .toList();
      if (!mounted) return;
      setState(() {
        allSuggestions = <String>{
          ...allSuggestions,
          ...dynamicSuggestions,
        }.toList();
        filteredSuggestions = allSuggestions
            .where((item) => item.toLowerCase().contains(query.toLowerCase()))
            .toList();
      });
    } catch (e) {
      debugPrint('Error fetching suggestions: $e');
    }
  }

  Future<void> _loadDisplayedProductsForBrand(
    String brand, [
    String? name,
  ]) async {
    try {
      final List<Shopmodel> loadedProducts = [];

      final shopSnapshot = await FirebaseFirestore.instance
          .collection('shops')
          .where('name', isEqualTo: name)
          .get();

      for (var shopDoc in shopSnapshot.docs) {
        final productSnapshot = await shopDoc.reference
            .collection('products')
            .where('brand', isEqualTo: brand)
            .get();

        for (var product in productSnapshot.docs) {
          final data = product.data();
          loadedProducts.add(Shopmodel.fromFirestore(data, product.id));
        }
      }

      if (mounted) {
        setState(() {
          _displayedProducts = loadedProducts.map((e) => e.toMap()).toList();
        });
      }
    } catch (e) {
      debugPrint(' Error loading products for brand $brand: $e');
      if (mounted) setState(() => _displayedProducts = []);
    }
  }

  void _onSearchSubmit(String query) {
    if (query.trim().isEmpty) return;
    final detected = brandKeywords.firstWhere(
      (brand) => query.toLowerCase().contains(brand.toLowerCase()),
      orElse: () => '',
    );

    setState(() {
      _detectedBrand = detected.isNotEmpty ? detected : null;
      recentSearches.remove(query);
      recentSearches.insert(0, query);
      if (recentSearches.length > 5) {
        recentSearches = recentSearches.sublist(0, 5);
      }
      showSuggestions = false;
    });
    _suggestionAnimationController.reverse();
    searchController.text = query;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SearchResultsScreen(query: query, brand: _detectedBrand),
      ),
    );
  }

  @override
  void dispose() {
    _suggestionAnimationController.dispose();
    searchController.dispose();
    _speech.stop();
    _speech.cancel();
    super.dispose();
  }

  Widget _buildTryItOnSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: _tryOnGradient,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withValues(alpha: 0.18),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            "Try It On",
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          CarouselSlider.builder(
            itemCount: _carouselImages.length,
            itemBuilder: (context, index, realIndex) =>
                _buildCarouselImage(_carouselImages[index]),
            options: CarouselOptions(
              height: 200,
              autoPlay: true,
              enlargeCenterPage: true,
              viewportFraction: 0.8,
              onPageChanged: (index, reason) =>
                  setState(() => _activeIndex = index),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _carouselImages.length,
              (i) => _buildCarouselIndicator(i),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TryOnScreen()),
            ),
            icon: const Icon(Icons.camera_alt_rounded, color: Colors.white),
            label: const Text(
              "Try It On",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent.shade700,
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarouselImage(String image) {
    final isNetwork = image.startsWith('http');
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: isNetwork
          ? Image.network(
              image,
              width: double.infinity,
              height: 400,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => _buildImageError(),
            )
          : Image.asset(
              image,
              width: double.infinity,
              height: 400,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => _buildImageError(),
            ),
    );
  }

  Widget _buildImageError() => Container(
    color: Colors.grey[300],
    alignment: Alignment.center,
    child: const Icon(Icons.broken_image),
  );

  Widget _buildCarouselIndicator(int index) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 4),
    width: _activeIndex == index ? 12 : 8,
    height: 8,
    decoration: BoxDecoration(
      color: _activeIndex == index ? Colors.cyanAccent : Colors.white30,
      borderRadius: BorderRadius.circular(6),
    ),
  );

  Widget _buildAiMenuBar() {
    final aiTools = [
      {
        "icon": Icons.face_retouching_natural_sharp,
        "title": "AI Analysis",
        "color": Colors.white,
        "screen": AiAnalysisScreen(aiService: AIService()),
      },
      {
        "icon": Icons.accessibility_new,
        "title": "Body Shape Analysis",
        "color": Colors.white,
        "screen": BodyShapeScreen(aiService: AIService()),
      },
      {
        "icon": Icons.face,
        "title": "Hairstyle Recommendations",
        "color": Colors.white,
        "screen": HairstyleScreen(aiService: AIService()),
      },
      {
        "icon": Icons.spa,
        "title": "Grooming Tips",
        "color": Colors.white,
        "screen": GroomingTipsScreen(),
      },
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: _darkGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                " AI Tools",
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AiToolScreen()),
                ),
                child: Text(
                  "View All",
                  style: GoogleFonts.poppins(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: aiTools.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 17,
              crossAxisSpacing: 7,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (context, index) =>
                _buildAiFeatureCard(aiTools[index]),
          ),
        ],
      ),
    );
  }

  Widget _buildAiFeatureCard(Map<String, dynamic> tool) {
    final icon = tool['icon'] as IconData;
    final title = tool['title'] as String;
    final color = tool['color'] as Color;
    final screen = tool['screen'] as Widget?;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => screen ?? const AiToolScreen()),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.25),
              color.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.18),
              blurRadius: 10,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: Colors.white24, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [color.withValues(alpha: 0.5), Colors.transparent],
                    radius: 0.8,
                  ),
                ),
                child: Icon(icon, color: color, size: 36),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendedLookSection(String brand) {
    final products = _displayedProducts;
    if (products.isEmpty) return const SizedBox();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: _darkGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Recommended Look – $brand",
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemCount: products.length,
              itemBuilder: (context, index) =>
                  _buildProductCard(context, products[index]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    Map<String, dynamic> productData,
  ) {
    final product = Shopmodel.fromMap(productData);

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
        width: 150,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                product.itemImagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: Colors.grey[850],
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.image_not_supported_outlined,
                    color: Colors.white38,
                    size: 48,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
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
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "₹${product.itemPrice}",
                      style: GoogleFonts.poppins(
                        color: Colors.cyanAccent,
                        fontSize: 12,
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
  }

  Widget _modernIcon(IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, color: Colors.white, size: 26),
      ),
    );
  }

  Widget _buildStaticHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: const BoxDecoration(gradient: _headerGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Look",
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    "Smart",
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.cyanAccent,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  _modernIcon(
                    Icons.favorite_outline_rounded,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => FavoritesPage()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _modernIcon(
                    Icons.shopify_rounded,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => Shoppage()),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSearchBar(),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Stack(
      children: [
        Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                controller: searchController,
                style: const TextStyle(color: Colors.white),
                cursorColor: Colors.cyanAccent,
                decoration: InputDecoration(
                  hintText: 'Search for brands, outfits, or AI tools...',
                  hintStyle: const TextStyle(color: Colors.white54),
                  prefixIcon: const Icon(Icons.search, color: Colors.white70),
                  suffixIcon: _buildMicButton(),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: _handleSearchChange,
                onTap: () {
                  setState(() => showSuggestions = true);
                  _suggestionAnimationController.forward();
                },
                onSubmitted: _onSearchSubmit,
              ),
            ),
            if (_detectedBrand != null) _buildSuggestionsDropdown(),
          ],
        ),
      ],
    );
  }

  Widget _buildMicButton() {
    return GestureDetector(
      onTap: () {
        if (_isListening) {
          try {
            _speech.stop();
          } catch (_) {}
          setState(() => _isListening = false);
        } else {
          _startListening();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(shape: BoxShape.circle),
        child: Icon(
          _isListening ? Icons.mic : Icons.mic_none,
          color: Colors.white70,
        ),
      ),
    );
  }

  void _handleSearchChange(String query) async {
    setState(() {
      showSuggestions = query.isNotEmpty;
      filteredSuggestions = allSuggestions
          .where((item) => item.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });

    if (showSuggestions) {
      _suggestionAnimationController.forward();
    } else {
      _suggestionAnimationController.reverse();
    }

    final brand = _detectBrand(query);
    if (brand != null) {
      setState(() => _detectedBrand = brand);
      _loadDisplayedProductsForBrand(brand);
    } else {
      setState(() => _detectedBrand = null);
    }

    await _fetchSuggestionsFromFirestore(query);
  }

  Widget _buildSuggestionsDropdown() {
    return SizeTransition(
      sizeFactor: _fadeAnimation,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                constraints: const BoxConstraints(maxHeight: 180),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: filteredSuggestions.isNotEmpty
                      ? filteredSuggestions.length
                      : recentSearches.length,
                  itemBuilder: (context, index) {
                    final suggestion = filteredSuggestions.isNotEmpty
                        ? filteredSuggestions[index]
                        : recentSearches[index];
                    return ListTile(
                      leading: Icon(
                        filteredSuggestions.isNotEmpty
                            ? Icons.search
                            : Icons.history,
                        color: Colors.white60,
                      ),
                      title: Text(
                        suggestion,
                        style: const TextStyle(color: Colors.white),
                      ),
                      onTap: () => _onSearchSubmit(suggestion),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      body: SafeArea(
        child: Column(
          children: [
            _buildStaticHeader(),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(18),
                children: [
                  _buildTryItOnSection(),
                  const SizedBox(height: 30),
                  FutureBuilder<List<String>>(
                    future: _fetchTrendingBrands(),
                    builder: (context, snap) {
                      if (snap.hasData && snap.data!.isNotEmpty) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Trending Brands',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 48,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemBuilder: (c, i) => GestureDetector(
                                    onTap: () => _onSearchSubmit(snap.data![i]),
                                    child: Chip(
                                      backgroundColor: Colors.white12,
                                      label: Text(
                                        snap.data![i],
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemCount: snap.data!.length,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return const SizedBox();
                    },
                  ),
                  if (_detectedBrand != null)
                    _buildRecommendedLookSection(_detectedBrand!),
                  _buildAiMenuBar(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TryOnScreen extends StatelessWidget {
  final String? brand;
  const TryOnScreen({super.key, this.brand});

  @override
  Widget build(BuildContext context) {
    final title = brand == null ? 'Try It On' : 'Try It On - $brand';
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: GoogleFonts.poppins()),
        backgroundColor: const Color(0xFF0F2027),
      ),
      backgroundColor: const Color(0xff0F2027),
      body: Center(
        child: Text(
          'Try-on feature placeholder\nreplace with your implementation',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(color: Colors.white70, fontSize: 16),
        ),
      ),
    );
  }
}
