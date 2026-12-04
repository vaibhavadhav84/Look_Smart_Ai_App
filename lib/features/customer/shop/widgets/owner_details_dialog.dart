import 'package:advisor_app/data/controllers/shop_controller.dart';
import 'package:advisor_app/data/models/owner_details_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// This dialog shows shop owner's complete contact details and profile information
// It appears as a popup when user taps on owner info from shop page
// The dialog is responsive and adjusts size based on device screen (phone/tablet)
class OwnerDetailsDialog extends StatelessWidget {
  // Owner data containing name, contact info, shop details etc
  final OwnerDetails ownerDetails;
  // Controller to handle phone calls, emails and WhatsApp actions
  final ShopController shopController;

  // Constructor requires owner details and shop controller to work properly
  const OwnerDetailsDialog({
    super.key,
    required this.ownerDetails,
    required this.shopController,
  });

  // Main build method that creates the complete dialog UI
  // Automatically adjusts dialog size based on device screen width
  // Uses gradient background with rounded corners and shadow effects
  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isLarge = screenSize.width > 600; // Check if tablet/desktop screen

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: isLarge ? 400 : screenSize.width * 0.9,
        padding: EdgeInsets.all(isLarge ? 24 : 20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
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
            _buildHeader(context, isLarge), // Dialog title and close button
            const SizedBox(height: 20),
            _buildOwnerProfile(isLarge), // Owner photo, name, shop name
            const SizedBox(height: 20),
            _buildContactDetails(isLarge), // Phone, email, hours, address
            const SizedBox(height: 20),
            _buildActionButtons(context, isLarge), // Call and WhatsApp buttons
          ],
        ),
      ),
    );
  }

  // Creates the top section with dialog title "Shop Owner Details" and close button
  // Close button allows user to dismiss the dialog by tapping X icon
  // Title size adjusts based on screen size for better readability
  Widget _buildHeader(BuildContext context, bool isLarge) {
    return Row(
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
          onPressed: () => Navigator.of(context).pop(), // Close dialog
          icon: const Icon(Icons.close, color: Colors.white),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: 0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  // Shows owner profile section with circular avatar photo, name and shop name
  // If no photo available, shows first letter of owner name as avatar
  // Uses semi-transparent container with border for modern look
  Widget _buildOwnerProfile(bool isLarge) {
    return Container(
      padding: EdgeInsets.all(isLarge ? 20 : 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          // Circular profile photo or initial letter avatar
          CircleAvatar(
            radius: isLarge ? 40 : 35,
            backgroundColor: Colors.white,
            backgroundImage: ownerDetails.hasOwnerImage
                ? NetworkImage(ownerDetails.ownerImage)
                : null,
            child: !ownerDetails.hasOwnerImage
                ? Text(
                    ownerDetails.name.isNotEmpty
                        ? ownerDetails.name[0].toUpperCase()
                        : 'O',
                    style: TextStyle(
                      fontSize: isLarge ? 24 : 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xff0F2027),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          // Owner's full name
          Text(
            ownerDetails.name,
            style: TextStyle(
              color: Colors.white,
              fontSize: isLarge ? 18 : 16,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          // Shop name below owner name
          Text(
            ownerDetails.shopName,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: isLarge ? 14 : 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Creates contact information section with phone, email, business hours and address
  // Each contact row has icon, label and value with optional tap functionality
  // Phone and email rows are tappable to make calls or send emails
  Widget _buildContactDetails(bool isLarge) {
    return Container(
      padding: EdgeInsets.all(isLarge ? 20 : 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contact Information',
            style: TextStyle(
              color: Colors.white,
              fontSize: isLarge ? 16 : 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          // Phone number row with tap to call functionality
          if (ownerDetails.hasPhone)
            _buildContactRow(
              Icons.phone,
              'Phone',
              ownerDetails.phone,
              Colors.green,
              () => shopController.makePhoneCall(ownerDetails.phone),
              isLarge,
            ),
          const SizedBox(height: 12),
          // Email row with tap to send email functionality
          if (ownerDetails.hasEmail)
            _buildContactRow(
              Icons.email,
              'Email',
              ownerDetails.email,
              Colors.blue,
              () => shopController.sendEmail(ownerDetails.email),
              isLarge,
            ),
          const SizedBox(height: 12),
          // Business hours display (not tappable)
          _buildContactRow(
            Icons.access_time,
            'Business Hours',
            ownerDetails.businessHours,
            Colors.orange,
            null,
            isLarge,
          ),
          const SizedBox(height: 12),
          // Shop address display (not tappable)
          _buildContactRow(
            Icons.location_on,
            'Address',
            ownerDetails.shopAddress,
            Colors.red,
            null,
            isLarge,
          ),
        ],
      ),
    );
  }

  // Helper method to create individual contact information rows
  // Each row has colored icon, label text, value text and optional tap action
  // Shows arrow icon only for tappable rows (phone/email)
  // Used by _buildContactDetails for consistent row styling
  Widget _buildContactRow(
    IconData icon, // Icon to display (phone, email, clock, location)
    String label, // Label text like "Phone", "Email" etc
    String value, // Actual value like phone number, email address etc
    Color iconColor, // Color for the icon and its background
    VoidCallback? onTap, // Optional function to call when row is tapped
    bool isLarge, // Screen size flag for responsive sizing
  ) {
    return GestureDetector(
      onTap: onTap, // Enable tapping only if onTap function is provided
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            // Colored icon container
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: isLarge ? 20 : 18),
            ),
            const SizedBox(width: 12),
            // Label and value text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: isLarge ? 12 : 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isLarge ? 14 : 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            // Arrow icon for tappable rows
            if (onTap != null)
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.white.withValues(alpha: 0.5),
                size: 16,
              ),
          ],
        ),
      ),
    );
  }

  // Creates bottom action buttons row for direct communication
  // Shows "Call Now" button if phone available and "WhatsApp" if WhatsApp available
  // Buttons automatically close dialog and trigger respective actions
  // Uses gradient styling with haptic feedback for better user experience
  Widget _buildActionButtons(BuildContext context, bool isLarge) {
    return Row(
      children: [
        // Call Now button (only if phone number exists)
        if (ownerDetails.hasPhone)
          Expanded(
            child: _buildActionButton(
              'Call Now',
              Icons.phone,
              Colors.green,
              () {
                Navigator.of(context).pop(); // Close dialog first
                shopController.makePhoneCall(ownerDetails.phone);
              },
              isLarge,
            ),
          ),
        // Spacing between buttons if both exist
        if (ownerDetails.hasPhone && ownerDetails.hasWhatsApp)
          const SizedBox(width: 12),
        // WhatsApp button (only if WhatsApp number exists)
        if (ownerDetails.hasWhatsApp)
          Expanded(
            child: _buildActionButton(
              'WhatsApp',
              Icons.chat,
              const Color(0xff25D366), // WhatsApp green color
              () {
                Navigator.of(context).pop(); // Close dialog first
                shopController.sendWhatsAppMessage(ownerDetails.whatsapp);
              },
              isLarge,
            ),
          ),
      ],
    );
  }

  // Helper method to create styled action buttons with gradient and shadow effects
  // Used by _buildActionButtons to create Call and WhatsApp buttons
  // Includes haptic feedback when pressed for better user interaction
  // Button size adjusts based on screen size for optimal touch targets
  Widget _buildActionButton(
    String text, // Button text like "Call Now", "WhatsApp"
    IconData icon, // Button icon (phone, chat)
    Color color, // Button color for gradient and shadow
    VoidCallback onPressed, // Function to call when button is pressed
    bool isLarge, // Screen size flag for responsive button sizing
  ) {
    return Container(
      height: isLarge ? 50 : 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticFeedback.lightImpact(); // Vibrate phone slightly when pressed
            onPressed();
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: isLarge ? 18 : 16),
              const SizedBox(width: 8),
              Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isLarge ? 14 : 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
