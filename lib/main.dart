import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'models/category.dart';
import 'models/product.dart';
import 'models/staff.dart';
import 'models/order.dart';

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
import 'models/license.dart';
import 'providers/license_provider.dart';
import 'firebase_options.dart';

import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  print('DEBUG: App starting...');
  
  try {
    if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)) {
      print('DEBUG: Initializing Notifications (Mobile)...');
      await NotificationService.instance.initialize();
      print('DEBUG: Notifications initialized.');
    } else {
      print('DEBUG: Skipping Notifications on this platform.');
    }
  } catch (e) {
    print('DEBUG: Notification initialization failed: $e');
  }
  
  try {
    print('DEBUG: Initializing Firebase...');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('DEBUG: Firebase initialized.');
  } catch (e, stack) {
    print('DEBUG: Firebase initialization failed: $e\n$stack');
  }

  print('DEBUG: Initializing Hive...');
  await Hive.initFlutter();
  Hive.registerAdapter(CategoryAdapter());
  Hive.registerAdapter(ProductAdapter());
  Hive.registerAdapter(StaffAdapter());
  Hive.registerAdapter(OrderItemAdapter());
  Hive.registerAdapter(OrderAdapter());
  Hive.registerAdapter(LicenseAdapter());

  print('DEBUG: Opening Hive boxes...');
  await Hive.openBox<Category>('categories');
  await Hive.openBox<Product>('products');
  await Hive.openBox<Staff>('staff');
  await Hive.openBox<Order>('orders');
  await Hive.openBox<License>('license');
  await Hive.openBox('settings');
  print('DEBUG: Boxes opened.');

  print('DEBUG: Launching UI...');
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
          update: (context, productProvider, previous) => OrderProvider(productProvider: productProvider),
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
      seedColor: const Color(0xFF00796B),
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00BFA5),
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
