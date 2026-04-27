import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'models/category.dart' as models;
import 'models/product.dart' as models;
import 'models/staff.dart' as models;
import 'models/order.dart' as models;

import 'providers/category_provider.dart';
import 'providers/product_provider.dart';
import 'providers/staff_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/theme_provider.dart';

import 'utils/router.dart';
import 'utils/app_localizations.dart';

import 'package:firebase_core/firebase_core.dart';
import 'models/license.dart' as models;
import 'providers/license_provider.dart';
import 'firebase_options.dart';



void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // NotificationService removed to resolve build issues. 
  // In-app alerts should be handled by providers.
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }

  // Initialize Hive in platform-specific directories:
  // Android: Android/data/<package_name>/files  (via getExternalStorageDirectory)
  // Windows: AppData/Roaming/<package_name>     (via getApplicationSupportDirectory)
  if (Platform.isAndroid) {
    final extDir = await getExternalStorageDirectory();
    Hive.init(extDir!.path);
  } else {
    final appDir = await getApplicationSupportDirectory();
    Hive.init(appDir.path);
  }
  
  Hive.registerAdapter(models.CategoryAdapter());
  Hive.registerAdapter(models.ProductAdapter());
  Hive.registerAdapter(models.StaffAdapter());
  Hive.registerAdapter(models.OrderItemAdapter());
  Hive.registerAdapter(models.OrderAdapter());
  Hive.registerAdapter(models.LicenseAdapter());

  await Hive.openBox<models.Category>('categories');
  await Hive.openBox<models.Product>('products');
  await Hive.openBox<models.Staff>('staff');
  await Hive.openBox<models.Order>('orders');
  await Hive.openBox<models.License>('license');
  await Hive.openBox('settings');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LicenseProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => StaffProvider()),
        ChangeNotifierProxyProvider<StaffProvider, AuthProvider>(
          create: (context) => AuthProvider(staffProvider: context.read<StaffProvider>()),
          update: (context, staffProvider, previous) {
            if (previous != null) {
              previous.updateStaffProvider(staffProvider);
              return previous;
            }
            return AuthProvider(staffProvider: staffProvider);
          },
        ),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProxyProvider<ProductProvider, OrderProvider>(
          create: (context) => OrderProvider(productProvider: context.read<ProductProvider>()),
          update: (context, productProvider, previous) {
            if (previous != null) {
              previous.updateProductProvider(productProvider);
              return previous;
            }
            return OrderProvider(productProvider: productProvider);
          },
        ),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const PharmacyApp(),
    ),
  );
}

class PharmacyApp extends StatefulWidget {
  const PharmacyApp({super.key});

  @override
  State<PharmacyApp> createState() => _PharmacyAppState();
}

class _PharmacyAppState extends State<PharmacyApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    // Initialize router once so it doesn't lose state on rebuilds
    final authProvider = context.read<AuthProvider>();
    final licenseProvider = context.read<LicenseProvider>();
    _router = createRouter(authProvider, licenseProvider);
  }

  TextTheme _buildTextTheme(Brightness brightness) {
    return GoogleFonts.outfitTextTheme(ThemeData(brightness: brightness).textTheme);
  }

  ThemeData _buildTheme(ColorScheme colorScheme) {
    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      textTheme: _buildTextTheme(colorScheme.brightness),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localeProvider = context.watch<LocaleProvider>();
    final themeProvider = context.watch<ThemeProvider>();

    final lightScheme = ColorScheme.fromSeed(
      seedColor: themeProvider.seedColor,
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: themeProvider.seedColor,
      brightness: Brightness.dark,
    );

    return MaterialApp.router(
      title: 'Pharmacy POS',
      theme: _buildTheme(lightScheme),
      darkTheme: _buildTheme(darkScheme),
      themeMode: themeProvider.themeMode,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      locale: localeProvider.locale,
      localizationsDelegates: const [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('my'),
      ],
    );
  }
}
