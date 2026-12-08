import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokokita_app/config/theme.dart';
import 'package:tokokita_app/models/cart_model.dart';
import 'package:tokokita_app/models/product_model.dart';
import 'package:tokokita_app/screens/admin/daftar_akun_screen.dart';
import 'package:tokokita_app/screens/admin/dashboard_admin_screen.dart';
import 'package:tokokita_app/screens/admin/tambah_akun_screen.dart';
import 'package:tokokita_app/screens/auth/login_staff_screen.dart';
import 'package:tokokita_app/screens/auth/login_user_screen.dart';
import 'package:tokokita_app/screens/auth/register_user_screen.dart';
import 'package:tokokita_app/screens/kasir/dashboard_kasir_screen.dart';
import 'package:tokokita_app/screens/kasir/edit_produk_screen.dart';
import 'package:tokokita_app/screens/kasir/kelola_produk_screen.dart';
import 'package:tokokita_app/screens/kasir/tambah_produk_screen.dart';
import 'package:tokokita_app/screens/landing_screen.dart';
import 'package:tokokita_app/screens/user/cart_screen.dart';
import 'package:tokokita_app/screens/user/product_detail_screen.dart';
import 'package:tokokita_app/screens/user/home_screen.dart';
import 'package:tokokita_app/screens/user/main_screen.dart';
import 'package:tokokita_app/screens/user/profile_screen.dart';
import 'package:tokokita_app/screens/user/search_screen.dart';
import 'package:tokokita_app/screens/user/struk_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    CartState.clear();
    SharedPreferences.setMockInitialValues({
      'token': 'dummy',
      'username': 'kasir1',
      'role': 'kasir',
    });
  });

  Future<void> pumpHalaman(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: page),
    );
    // Biarkan Future API selesai (gagal di test env -> empty state).
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  }

  testWidgets('Beranda pembeli tampil tanpa error', (tester) async {
    await pumpHalaman(tester, HomeScreen());
    expect(find.text('TokoKita'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);
  });

  testWidgets('Dashboard kasir tampil tanpa error', (tester) async {
    await pumpHalaman(tester, DashboardKasirScreen());
    expect(find.text('Quick Menu'), findsOneWidget);
    expect(find.text('Incoming Orders'), findsOneWidget);
  });

  testWidgets('Landing page tampil tanpa error', (tester) async {
    await pumpHalaman(tester, LandingScreen());
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Start Shopping'), findsOneWidget);
  });

  testWidgets('Login pembeli tampil tanpa error', (tester) async {
    await pumpHalaman(tester, LoginUserScreen());
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('Login staff tampil tanpa error', (tester) async {
    await pumpHalaman(tester, LoginStaffScreen());
    expect(find.text('Staff Login'), findsOneWidget);
    expect(find.text('Staff Username'), findsOneWidget);
  });

  testWidgets('Register pembeli tampil tanpa error', (tester) async {
    await pumpHalaman(tester, RegisterUserScreen());
    expect(find.text('Create Customer Account'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
  });

  testWidgets('Dashboard admin tampil tanpa error', (tester) async {
    await pumpHalaman(tester, AdminDashboardScreen());
    expect(find.text('Admin Menu'), findsOneWidget);
    expect(find.text('Revenue for the Last 7 Days'), findsOneWidget);
  });

  testWidgets('Kelola produk tampil tanpa error', (tester) async {
    await pumpHalaman(tester, KelolaProdukScreen());
    expect(find.text('Manage Products'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('Form tambah produk tampil tanpa error', (tester) async {
    await pumpHalaman(tester, TambahProdukScreen());
    expect(find.text('Product Photo *'), findsOneWidget);
    expect(find.text('Save Product'), findsOneWidget);
  });

  testWidgets('Form edit produk tampil tanpa error', (tester) async {
    await pumpHalaman(
      tester,
      EditProdukScreen(
        product: ProductModel(
          id: 1,
          namaProduk: 'Beras Premium',
          harga: 15000,
          stok: 8,
          kategoriId: 1,
          deskripsi: 'Beras pulen',
        ),
      ),
    );
    expect(find.text('Update Product'), findsOneWidget);
  });

  testWidgets('Form tambah akun staff tampil tanpa error', (tester) async {
    await pumpHalaman(tester, TambahAkunScreen());
    expect(find.text('Add Staff Account'), findsOneWidget);
    expect(find.text('Save Account'), findsOneWidget);
  });

  testWidgets('Daftar akun staff tampil tanpa error', (tester) async {
    await pumpHalaman(tester, DaftarAkunScreen());
    expect(find.text('Manage Staff Accounts'), findsOneWidget);
  });

  testWidgets('Detail produk tampil tanpa error', (tester) async {
    await pumpHalaman(
      tester,
      ProductDetailScreen(
        product: ProductModel(
          id: 2,
          namaProduk: 'Minyak Goreng 1L',
          harga: 18000,
          stok: 7,
          kategoriId: 2,
          deskripsi: 'Minyak goreng kemasan 1 liter.',
        ),
      ),
    );
    expect(find.text('Product Details'), findsOneWidget);
    expect(find.text('Add to Cart'), findsOneWidget);
  });

  testWidgets('Keranjang dengan produk tampil tanpa error', (tester) async {
    CartState.add(
      ProductModel(
        id: 3,
        namaProduk: 'Gula Pasir 1kg',
        harga: 12000,
        stok: 5,
        kategoriId: 2,
      ),
    );

    await pumpHalaman(tester, CartScreen());
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Payment'), findsOneWidget);
  });

  testWidgets('Pencarian produk tampil tanpa error', (tester) async {
    await pumpHalaman(tester, SearchScreen());
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('All Products'), findsOneWidget);
  });

  testWidgets('Navigasi bawah punya 4 tab', (tester) async {
    await pumpHalaman(tester, const MainScreen());
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('TokoKita'), findsOneWidget);
  });

  testWidgets('Profil pembeli tampil tanpa error', (tester) async {
    await pumpHalaman(tester, ProfileScreen());
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
  });

  testWidgets('Struk pembelian tampil tanpa error', (tester) async {
    await pumpHalaman(
      tester,
      StrukScreen(
        transaksiId: 12,
        totalHarga: 35000,
        namaPembeli: 'Siti',
        email: 'siti@email.com',
        alamat: 'Jl. Melati No. 5, Bandung',
        items: [
          CartItem(
            product: ProductModel(
              id: 1,
              namaProduk: 'Beras Premium 5kg',
              harga: 35000,
              stok: 10,
              kategoriId: 1,
            ),
            qty: 1,
          ),
        ],
      ),
    );
    expect(find.text('Payment Successful!'), findsOneWidget);
    expect(find.text('Back to Home'), findsOneWidget);
  });
}
