import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import '../../models/kategori_model.dart';
import '../../services/api_service.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/product_image_picker.dart';

class TambahProdukScreen extends StatefulWidget {
  const TambahProdukScreen({super.key});

  @override
  State<TambahProdukScreen> createState() => _TambahProdukScreenState();
}

class _TambahProdukScreenState extends State<TambahProdukScreen> {
  final _namaCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();
  final _stokCtrl = TextEditingController();
  final _deskCtrl = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  List<KategoriModel> _kategoris = [];
  int? _selectedKategoriId;
  XFile? _pickedImage;

  bool _loadingKategori = true;
  bool _loadingSimpan = false;

  @override
  void initState() {
    super.initState();
    _fetchKategori();
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hargaCtrl.dispose();
    _stokCtrl.dispose();
    _deskCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchKategori() async {
    setState(() => _loadingKategori = true);
    final data = await ApiService.getKategori();
    if (!mounted) return;
    setState(() {
      _kategoris = data;
      _loadingKategori = false;
      if (_selectedKategoriId == null && data.isNotEmpty) {
        _selectedKategoriId = data.first.id;
      }
    });
  }

  Future<void> _pilihGambar() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );
      if (picked != null && mounted) {
        setState(() => _pickedImage = picked);
      }
    } catch (_) {
      _pesan('Failed to pick an image. Try again.', isError: true);
    }
  }

  int? _bacaAngka(String teks) {
    final bersih = teks.replaceAll('.', '').replaceAll(',', '').trim();
    return int.tryParse(bersih);
  }

  Future<void> _simpan() async {
    final int? harga = _bacaAngka(_hargaCtrl.text);
    final int? stok = _bacaAngka(_stokCtrl.text);

    if (_namaCtrl.text.trim().isEmpty ||
        harga == null ||
        stok == null ||
        _selectedKategoriId == null ||
        _pickedImage == null) {
      _pesan('Complete all fields marked * including the product photo.');
      return;
    }

    if (harga <= 0 || stok < 0) {
      _pesan('Price must be greater than 0 and stock cannot be negative.');
      return;
    }

    setState(() => _loadingSimpan = true);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final success = await ApiService.createProduct(
      namaProduk: _namaCtrl.text.trim(),
      harga: harga,
      stok: stok,
      kategoriId: _selectedKategoriId!,
      deskripsi: _deskCtrl.text.trim(),
      pickedImage: _pickedImage!,
      token: token,
    );

    if (!mounted) return;
    setState(() => _loadingSimpan = false);

    if (success) {
      _pesan('Product added successfully!');
      Navigator.pop(context, true);
    } else {
      _pesan(
        'Failed to add product. Check your connection or token.',
        isError: true,
      );
    }
  }

  void _pesan(String teks, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          backgroundColor: isError ? AppColors.danger : AppColors.primaryDark,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Add Product'),
      ),
      bottomNavigationBar: FormSaveBar(
        label: 'Save Product',
        loading: _loadingSimpan,
        onPressed: _simpan,
      ),
      body: _loadingKategori
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormSectionLabel('Product Photo *'),
                  const SizedBox(height: AppSpacing.sm),
                  ProductImagePicker(
                    file: _pickedImage,
                    required: true,
                    onTap: _pilihGambar,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const FormSectionLabel('Product Information'),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.cardBorder,
                      boxShadow: AppShadows.soft,
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _namaCtrl,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Product Name *',
                            hintText: 'Example: Premium Rice 5 kg',
                            prefixIcon: Icon(Icons.inventory_2_outlined),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _hargaCtrl,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Price *',
                                  hintText: '12500',
                                  prefixText: 'Rp ',
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: TextField(
                                controller: _stokCtrl,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Stock *',
                                  hintText: '10',
                                  prefixIcon: Icon(Icons.numbers_rounded),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        DropdownButtonFormField<int>(
                          initialValue: _selectedKategoriId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category *',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: _kategoris
                              .map(
                                (k) => DropdownMenuItem<int>(
                                  value: k.id,
                                  child: Text(
                                    k.namaKategori,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedKategoriId = val),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          controller: _deskCtrl,
                          maxLines: 4,
                          maxLength: 500,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Product Description (optional)',
                            hintText:
                                'Describe the contents, size, or product highlights',
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const FormTips(
                    text:
                        'The product appears on the customer Home page right after saving. '
                        'Use a square photo so the grid looks neat.',
                  ),
                ],
              ),
            ),
    );
  }
}
