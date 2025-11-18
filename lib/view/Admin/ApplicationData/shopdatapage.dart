import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ShopDataPage extends StatelessWidget {
  const ShopDataPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F6FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Shop Data",
          style: GoogleFonts.poppins(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('shops').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final shops = snapshot.data!.docs;

              if (shops.isEmpty) {
                return const Center(
                  child: Text(
                    "No shops available",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: shops.length,
                itemBuilder: (context, index) {
                  final shop = shops[index].data() as Map<String, dynamic>;
                  final id = shops[index].id;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [Color(0xffFDFBFB), Color(0xffEBEDEE)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12.withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 20,
                      ),
                      leading: CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.deepPurple.shade100,
                        child: const Icon(
                          Icons.storefront,
                          color: Colors.deepPurple,
                        ),
                      ),
                      title: Text(
                        shop['name'] ?? 'Unnamed Shop',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Row(
                        children: [
                          Icon(
                            Icons.star,
                            size: 16,
                            color: Colors.amber.shade700,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "${shop['rating'] ?? 'N/A'} Rating",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                      trailing: Wrap(
                        spacing: 6,
                        children: [
                          IconButton(
                            icon: Icon(
                              shop['verified'] == true
                                  ? Icons.verified
                                  : Icons.verified_outlined,
                              color: shop['verified'] == true
                                  ? Colors.green
                                  : Colors.grey,
                            ),
                            tooltip: "Verify Shop",
                            onPressed: () async {
                              await FirebaseFirestore.instance
                                  .collection('shops')
                                  .doc(id)
                                  .update({
                                    'verified': !(shop['verified'] ?? false),
                                  });
                            },
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_forever,
                              color: Colors.red,
                            ),
                            tooltip: "Delete Shop",
                            onPressed: () async {
                              await FirebaseFirestore.instance
                                  .collection('shops')
                                  .doc(id)
                                  .delete();
                            },
                          ),
                        ],
                      ),
                      onTap: () {
                        showModalBottomSheet(
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(24),
                            ),
                          ),
                          context: context,
                          builder: (_) => _ShopDetailsModal(shop: shop),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ShopDetailsModal extends StatelessWidget {
  final Map<String, dynamic> shop;
  const _ShopDetailsModal({required this.shop});

  @override
  Widget build(BuildContext context) {
    final products = List<Map<String, dynamic>>.from(shop['products'] ?? []);
    final reviews = List<Map<String, dynamic>>.from(shop['reviews'] ?? []);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                height: 5,
                width: 40,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Text(
              shop['name'] ?? 'Unnamed Shop',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.star, color: Colors.amber.shade700, size: 18),
                const SizedBox(width: 4),
                Text(
                  "${shop['rating'] ?? 'N/A'} / 5.0",
                  style: GoogleFonts.poppins(color: Colors.grey[700]),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Text(
              "🛍 Products",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            if (products.isEmpty)
              const Text(
                "No products listed",
                style: TextStyle(color: Colors.grey),
              )
            else
              ...products.map(
                (p) => Card(
                  elevation: 0,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: Colors.grey.shade50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.shopping_bag_outlined,
                      color: Colors.deepPurple,
                    ),
                    title: Text(
                      p['name'] ?? 'No name',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      "₹${p['price']} • ${p['category']}",
                      style: GoogleFonts.poppins(color: Colors.grey[700]),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 16),

            Text(
              "💬 Reviews",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            if (reviews.isEmpty)
              const Text("No reviews yet", style: TextStyle(color: Colors.grey))
            else
              ...reviews.map(
                (r) => Card(
                  elevation: 0,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: Colors.grey.shade50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Colors.deepPurple,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                    title: Text(
                      r['user'] ?? 'Anonymous',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      r['comment'] ?? '',
                      style: GoogleFonts.poppins(color: Colors.grey[700]),
                    ),
                    trailing: Text(
                      "${r['rating'] ?? 0} ⭐",
                      style: GoogleFonts.poppins(),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
