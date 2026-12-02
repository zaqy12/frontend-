import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:sweetcake_app/models/product_model.dart';
import 'package:sweetcake_app/models/user_model.dart';
import 'package:sweetcake_app/utils/formatters.dart';
import 'package:sweetcake_app/utils/validators.dart';
import 'package:sweetcake_app/widgets/common_widgets.dart';
import 'package:sweetcake_app/widgets/product_card.dart';

/// Pengujian unit untuk logika yang tidak butuh jaringan:
/// parsing model, format rupiah/tanggal, validasi form, dan widget kartu produk.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('ProductModel.fromJson', () {
    test('membaca kolom numerik yang datang sebagai string', () {
      // mysql2 mengirim DECIMAL sebagai string ("185000.00").
      final product = ProductModel.fromJson({
        'id': '1',
        'category_id': '2',
        'name': 'Brownies Fudgy',
        'description': 'Cokelat pekat',
        'price': '95000.00',
        'stock': '25',
        'image_url': '/uploads/brownies.jpg',
        'category': {'id': 2, 'name': 'Brownies'},
      });

      expect(product.id, 1);
      expect(product.categoryId, 2);
      expect(product.price, 95000);
      expect(product.stock, 25);
      expect(product.categoryName, 'Brownies');
      expect(product.inStock, isTrue);
    });

    test('menandai stok menipis dan stok habis', () {
      ProductModel build(int stock) => ProductModel.fromJson({
            'id': 3,
            'category_id': 1,
            'name': 'Donat',
            'price': 5000,
            'stock': stock,
          });

      expect(build(0).inStock, isFalse);
      expect(build(3).isLowStock, isTrue);
      expect(build(30).isLowStock, isFalse);
    });
  });

  group('UserModel', () {
    test('mengenali role admin dan user', () {
      const admin = UserModel(id: 1, name: 'Admin', email: 'a@b.c', role: 'admin');
      const user = UserModel(id: 2, name: 'Budi', email: 'b@b.c', role: 'user');

      expect(admin.isAdmin, isTrue);
      expect(user.isAdmin, isFalse);
    });
  });

  group('Formatters', () {
    test('formatRupiah memakai pemisah ribuan dan tanpa desimal', () {
      expect(formatRupiah(185000), 'Rp 185.000');
      expect(formatRupiah(0), 'Rp 0');
    });

    test('formatDateTime memakai nama bulan Indonesia', () {
      final text = formatDate(DateTime(2026, 11, 16));
      expect(text, contains('Nov'));
      expect(text, contains('2026'));
    });

    test('orderStatusLabel menerjemahkan status backend', () {
      expect(orderStatusLabel('pending'), 'Menunggu');
      expect(orderStatusLabel('completed'), 'Selesai');
      expect(orderStatusLabel('tidak-dikenal'), 'tidak-dikenal');
    });
  });

  group('Validators', () {
    test('email menolak format salah dan menerima format benar', () {
      expect(Validators.email('bukan-email'), isNotNull);
      expect(Validators.email('budi@sweetcake.test'), isNull);
      expect(Validators.email(''), isNotNull);
    });

    test('password minimal 8 karakter', () {
      expect(Validators.password('123'), isNotNull);
      expect(Validators.password('User1234!'), isNull);
    });

    test('konfirmasi password harus sama', () {
      expect(Validators.confirmPassword('abc12345', 'abc12345'), isNull);
      expect(Validators.confirmPassword('beda1234', 'abc12345'), isNotNull);
    });

    test('harga dan stok menolak nilai negatif', () {
      expect(Validators.price('-5'), isNotNull);
      expect(Validators.price('95000'), isNull);
      expect(Validators.stock('-1'), isNotNull);
      expect(Validators.stock('12'), isNull);
    });
  });

  group('Widget', () {
    testWidgets('ProductCard menampilkan nama, harga, dan stok habis', (tester) async {
      final product = ProductModel.fromJson({
        'id': 1,
        'category_id': 1,
        'name': 'Tart Strawberry Cream',
        'price': 210000,
        'stock': 0,
        'category': {'id': 1, 'name': 'Kue Ulang Tahun'},
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 200,
              height: 260,
              child: ProductCard(product: product),
            ),
          ),
        ),
      );

      expect(find.text('Tart Strawberry Cream'), findsOneWidget);
      // Kartu produk memakai format ringkas tanpa spasi setelah "Rp".
      expect(find.text('Rp210.000'), findsOneWidget);
      expect(find.text('Stok habis'), findsOneWidget);
    });

    testWidgets('StatusChip memakai label bahasa Indonesia', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: StatusChip(status: 'processing')),
        ),
      );

      expect(find.text('Diproses'), findsOneWidget);
    });

    testWidgets('EmptyState menampilkan aksi lanjutan', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmptyState(
              icon: Icons.cake_outlined,
              title: 'Belum ada produk',
              message: 'Tambahkan produk pertama.',
              actionLabel: 'Tambah produk',
              onAction: () {},
            ),
          ),
        ),
      );

      expect(find.text('Belum ada produk'), findsOneWidget);
      expect(find.text('Tambah produk'), findsOneWidget);
    });
  });
}
