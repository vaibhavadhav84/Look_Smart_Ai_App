# Look Smart AI

A Flutter app for AI-powered styling. It has three roles: **Customer**, **Store Owner** and **Admin**. The backend is Firebase (Auth, Firestore, Storage, Remote Config). AI features use Gemini, Replicate and Google ML Kit.

## Getting started

```bash
flutter pub get
cp .env.example .env        # then fill in API keys
flutter run
```

Firebase config is read from the native files (`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`). Put your own project's files there before you run the app.

## Project structure

The code is organised by **feature**, so everything for one screen flow lives together. Anything used by more than one feature goes in `core/` or `data/`.

```
lib/
├── main.dart                      # App entry: Firebase + dotenv init, MaterialApp
│
├── core/                          # Shared by all features, no feature-specific UI
│   ├── services/                  # Auth, AI, local DB (sqflite), location, share
│   ├── theme/                     # App themes and colours
│   ├── utils/                     # Pure helpers (image utils, ...)
│   └── widgets/                   # Reusable widgets (cards, snackbar, search bar)
│
├── data/                          # Data layer
│   ├── models/                    # Plain data classes + Firestore (de)serialisation
│   └── controllers/               # Business logic / Firestore access shared across features
│
└── features/
    ├── splash/                    # Splash screen + role routing
    ├── auth/
    │   ├── admin/                 # Admin sign in / sign up / forgot password
    │   ├── customer/              # Customer email + Google login
    │   └── store_owner/           # Store-owner auth
    ├── onboarding/                # First-run questionnaire (gender, style, brands...)
    │   └── screens/
    ├── customer/
    │   ├── home_page_screen.dart  # Bottom-nav shell
    │   ├── home/                  # Home feed + search
    │   ├── ai_tools/              # Face/body analysis, hairstyle, outfits, grooming
    │   ├── ai_chat/               # AI stylist chat
    │   ├── shop/                  # Shops, product details, try-on, favourites
    │   ├── cart/                  # Cart + cart checkout
    │   ├── checkout/              # Single-product checkout
    │   ├── orders/                # Order list + details
    │   └── profile/               # Profile + settings pages
    ├── store_owner/
    │   ├── store_owner_bottom_nav.dart
    │   ├── dashboard/             # Sales analytics
    │   ├── products/              # Add / edit / manage products
    │   ├── orders/                # Incoming orders + history
    │   └── profile/               # Shop profile
    └── admin/
        ├── admin_dashboard_screen.dart
        ├── dashboard/             # Charts and KPIs
        ├── application_data/      # Users, shops, AI-tool insights
        ├── store_owners/
        ├── products/              # Amazon affiliate products
        ├── orders/
        ├── reports/               # Issue reports and feature suggestions
        └── widgets/
```

### Conventions

- **File names** use `snake_case.dart`. Screens end in `_screen.dart` or `_page.dart`. Models end in `_model.dart`.
- **Imports** always use package imports (`package:advisor_app/...`). The `always_use_package_imports` lint enforces this.
- **Where new code goes:**
  - Used by one feature → put it inside that feature's folder (add `widgets/` or `controllers/` subfolders as needed).
  - Used by two or more features → put it in `core/` (UI and infrastructure) or `data/` (models and data access).
- Tests live in `test/` and mirror the `lib/` path of the code they test.

## Assets

```
assets/
├── icon/        # Launcher icon source
└── images/      # In-app images (logo/ for brand logos)
```

Regenerate launcher icons with `dart run flutter_launcher_icons`.
