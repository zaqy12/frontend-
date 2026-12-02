import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'models/product_model.dart';
import 'providers/auth_provider.dart';
import 'providers/category_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/order_provider.dart';
import 'providers/product_provider.dart';
import 'screens/cart_screen.dart';
import 'screens/category_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/product_detail_screen.dart';
import 'screens/product_form_screen.dart';
import 'screens/register_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/category_service.dart';
import 'services/dashboard_service.dart';
import 'services/order_service.dart';
import 'services/product_service.dart';
import 'widgets/shell_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Format tanggal bahasa Indonesia ("16 Nov 2026") butuh data locale intl;
  // tanpa ini DateFormat('...', 'id_ID') melempar LocaleDataException.
  await initializeDateFormatting('id_ID');

  final api = ApiClient();
  final authService = AuthService(api);

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<AuthService>.value(value: authService),
        ChangeNotifierProvider(create: (_) => AuthProvider(authService, api)..restoreSession()),
        ChangeNotifierProvider(create: (_) => CategoryProvider(CategoryService(api))),
        ChangeNotifierProvider(create: (_) => ProductProvider(ProductService(api))),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider(OrderService(api))),
        ChangeNotifierProvider(create: (_) => DashboardProvider(DashboardService(api))),
      ],
      child: const SweetCakeApp(),
    ),
  );
}

class SweetCakeApp extends StatelessWidget {
  const SweetCakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SweetCake',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) {
        // Batasi lebar konten di layar besar (web/desktop) agar tetap nyaman dibaca.
        final media = MediaQuery.of(context);
        if (media.size.width <= 720) return child ?? const SizedBox.shrink();
        return ColoredBox(
          color: const Color(0xFFF3EAE0),
          child: Center(
            child: ClipRect(
              child: SizedBox(
                width: 520,
                child: MediaQuery(
                  data: media.copyWith(size: const Size(520, 800)),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        );
      },
      home: const ShellScreen(),
      onGenerateRoute: (settings) {
        switch (settings.name) {
          // Dibuka dari tombol "Daftar sekarang" di halaman login.
          case '/register':
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const RegisterScreen(),
            );
          case '/product-detail':
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => ProductDetailScreen(product: settings.arguments! as ProductModel),
            );
          case '/product-form':
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => ProductFormScreen(product: settings.arguments as ProductModel?),
            );
          case '/order-detail':
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => OrderDetailScreen(orderId: settings.arguments! as int),
            );
          case '/categories':
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const CategoryScreen(standalone: true),
            );
          case '/cart':
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const CartScreen(),
            );
          default:
            return null;
        }
      },
    );
  }
}
