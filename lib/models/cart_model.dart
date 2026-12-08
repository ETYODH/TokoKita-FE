import 'product_model.dart';
import 'package:flutter/material.dart';

class CartItem {
  final ProductModel product;
  int qty;
  CartItem({required this.product, this.qty = 1});

  int get subtotal => product.harga * qty;
}

class CartState {
  static final ValueNotifier<List<CartItem>> items = ValueNotifier([]);

  /// Total jumlah barang (bukan total harga).
  static int get totalQty => items.value.fold(0, (sum, item) => sum + item.qty);

  /// Menambah 1 qty. Return false jika stok tidak mencukupi / habis.
  static bool add(ProductModel product) {
    if (product.stok <= 0) return false;

    final list = List<CartItem>.from(items.value);
    final index = list.indexWhere((e) => e.product.id == product.id);

    if (index >= 0) {
      if (list[index].qty >= product.stok) return false;
      list[index].qty++;
    } else {
      list.add(CartItem(product: product));
    }

    items.value = list;
    return true;
  }

  /// Mengubah qty sebesar [delta] (+1 / -1) dengan batas 1..stok.
  static void changeQty(int productId, int delta) {
    final list = List<CartItem>.from(items.value);
    final index = list.indexWhere((e) => e.product.id == productId);
    if (index < 0) return;

    final item = list[index];
    final next = (item.qty + delta).clamp(1, item.product.stok);
    if (next == item.qty) return;

    item.qty = next;
    items.value = list;
  }

  static void remove(int productId) {
    items.value = items.value.where((e) => e.product.id != productId).toList();
  }

  static void clear() => items.value = [];

  static int get total =>
      items.value.fold(0, (sum, e) => sum + (e.product.harga * e.qty));
}
