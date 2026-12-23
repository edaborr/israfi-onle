import 'dart:ui' as ui show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/widgets.dart';
import '../../models/lot_model.dart';
import '../../models/product_model.dart';
import '../../services/lot_service.dart';
import '../../services/product_service.dart';
import 'product_detail_sheet.dart';


// Stok sayfasında kullanılan temel renkler.
const _linen = Color(0xFFEFE4D2);
const _forest = Color(0xFF183E2D);
const _softShadow = Color(0x624D361F);


// ============================================================
// BİR ÜRÜNÜN STOK SAYFASINDAKİ ÖZET BİLGİSİ
// ============================================================
//
// Bu bir Widget değildir.
// Ekrana doğrudan bir şey çizmez.
//
// Bir ürünün:
// - kendisini
// - lotlarını
// - toplam miktarını
// - lot sayısını
// - en yakın son kullanma tarihini
//
// birlikte tutar.
//
class _StockEntry {
  const _StockEntry({
    required this.product,
    required this.lots,
    required this.totalQuantity,
    required this.lotCount,
    this.earliestExpiry,
  });

  final ProductModel product;
  final List<LotModel> lots;
  final double totalQuantity;
  final int lotCount;
  final DateTime? earliestExpiry;
}


// ============================================================
// STOK SAYFASININ ANA WIDGET'I
// ============================================================
//
// StatefulWidget çünkü:
// - arama yazısı değişiyor,
// - kategori seçimi değişiyor,
// - ürünler yenileniyor,
// - Firebase'den gelen veriler değişiyor.
//
// Yani ekranın durumu zaman içinde değişiyor.
//
class StockScreen extends StatefulWidget {
  const StockScreen({super.key, this.refreshTick = 0});

  // Dışarıdan gelen yenileme bilgisi.
  final int refreshTick;

  @override
  State<StockScreen> createState() => _StockScreenState();
}


class _StockScreenState extends State<StockScreen> {

  // Ürünleri ve lotları Firebase/veri kaynağından almak için
  // ilgili servisleri kullanıyoruz.
  final ProductService _productService = ProductService();
  final LotService _lotService = LotService();

  // Arama kutusundaki yazıyı kontrol eder.
  final TextEditingController _searchController =
      TextEditingController();


  String? _loadedWorkspaceId;
  int _loadedTick = -1;

  // FutureBuilder'ın beklediği stok verisi.
  Future<List<_StockEntry>>? _stockFuture;

  // Kullanıcının arama kutusuna yazdığı kelime.
  String _searchQuery = '';

  // Seçili kategori.
  String _selectedCategory = 'Tümü';


  // Sayfa kapatıldığında TextEditingController temizlenir.
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }


  // ==========================================================
  // STOK VERİLERİNİ YÜKLE
  // ==========================================================
  //
  // Ürünleri ve lotları getirip tek bir _StockEntry listesine
  // dönüştürüyoruz.
  //
  Future<List<_StockEntry>> _loadEntries(String workspaceId) async {

    // Ürünleri ve lotları aynı anda istiyoruz.
    final results = await Future.wait<dynamic>([
      _productService.getProducts(workspaceId),
      _lotService.getLots(workspaceId),
    ]);


    // Arşivlenmiş ürünleri stok listesinden çıkarıyoruz.
    final products = (results[0] as List<ProductModel>)
        .where((product) => !product.archived)
        .toList();

    final lots = results[1] as List<LotModel>;


    // Her ürünün lotlarını ürün ID'sine göre grupluyoruz.
    //
    // Örneğin:
    //
    // elmaID → [lot1, lot2, lot3]
    // sutID  → [lot4, lot5]
    //
    final lotsByProduct = <String, List<LotModel>>{};

    for (final lot in lots) {
      lotsByProduct
          .putIfAbsent(lot.productId, () => [])
          .add(lot);
    }


    // Her ürün için ekranda kullanacağımız stok bilgisini oluşturuyoruz.
    final entries = products.map((product) {

      // Bu ürüne ait lotları bul.
      final productLots =
          lotsByProduct[product.id] ?? const <LotModel>[];


      double totalQty = 0;
      DateTime? earliest;


      // Ürünün bütün lotlarını dolaşıyoruz.
      for (final lot in productLots) {

        // Her lotun miktarını toplam stok miktarına ekle.
        totalQty += lot.quantity;


        // Tükenmiş lotun tarihi dikkate alınmaz.
        if (lot.quantity <= 0) continue;


        final exp = lot.expiryDate;

        // Şimdiye kadar bulunan en erken son kullanma tarihini tut.
        if (earliest == null || exp.isBefore(earliest)) {
          earliest = exp;
        }
      }


      // Artık bu ürünün stok sayfasında kullanacağı
      // bütün bilgileri tek nesnede topluyoruz.
      return _StockEntry(
        product: product,
        lots: productLots,
        totalQuantity: totalQty,
        lotCount: productLots.length,
        earliestExpiry: earliest,
      );
    }).toList();


    // Ürünleri alfabetik olarak sıralıyoruz.
    entries.sort(
      (a, b) => a.product.name
          .toLowerCase()
          .compareTo(b.product.name.toLowerCase()),
    );

    return entries;
  }


  // Aynı workspace ve aynı refreshTick için gereksiz yere
  // tekrar veri çekilmesini önlüyor.
  void _ensureFuture(String workspaceId) {
    if (_loadedWorkspaceId != workspaceId ||
        _loadedTick != widget.refreshTick ||
        _stockFuture == null) {

      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;

      // Stok verilerini yüklemeye başla.
      _stockFuture = _loadEntries(workspaceId);
    }
  }


  // Kullanıcı yenileme yaptığında stokları tekrar getirir.
  Future<void> _refresh(String workspaceId) async {

    final future = _loadEntries(workspaceId);

    // Yeni Future'ı ekrana tanıtıyoruz.
    setState(() {
      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;
      _stockFuture = future;
    });

    await future;
  }


  // Miktarı ekranda düzgün göstermek için formatlar.
  //
  // Örneğin:
  // 5.0 → 5 adet
  // 2.5 → 2.5 kg
  String _formatQuantity(double value, String unit) {
    final isWhole = value == value.roundToDouble();

    final formatted = isWhole
        ? value.toInt().toString()
        : value.toStringAsFixed(1);

    return '$formatted $unit';
  }


  // Tarihi ekranda GG.AA.YYYY formatına çevirir.
  String _formatExpiry(DateTime? expiry) {
    if (expiry == null) return 'Parti yok';

    return '${expiry.day.toString().padLeft(2, '0')}.'
        '${expiry.month.toString().padLeft(2, '0')}.${expiry.year}';
  }


  // Bugünden son kullanma tarihine kaç gün kaldığını hesaplar.
  int? _daysLeft(_StockEntry entry) {
    final exp = entry.earliestExpiry;

    // Tarih yoksa hesaplama yapılamaz.
    if (exp == null) return null;

    final now = DateTime.now();

    return DateTime.utc(exp.year, exp.month, exp.day)
        .difference(
          DateTime.utc(now.year, now.month, now.day),
        )
        .inDays;
  }


  // Ürünün durumuna göre renk belirler.
  //
  // Kırmızı → kritik stok veya tarih çok yakın
  // Turuncu → tarih yaklaşıyor
  // Yeşil → normal
  Color _statusColor(_StockEntry entry) {

    // Stok minimum seviyenin altındaysa kırmızı.
    if (entry.product.minimumStock > 0 &&
        entry.totalQuantity <= entry.product.minimumStock) {
      return AppColors.alertRed;
    }

    final exp = entry.earliestExpiry;

    if (exp != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      final diff = DateTime(
        exp.year,
        exp.month,
        exp.day,
      ).difference(today).inDays;

      if (diff <= 1) return AppColors.alertRed;
      if (diff <= 3) return AppColors.statusOrange;
    }

    return AppColors.statusGreen;
  }


  // ==========================================================
  // "ÜRÜN EKLE" BUTONUNA BASILINCA
  // ==========================================================
  //
  // Burada BottomSheet açılıyor.
  //
  // Yani ekranın altından yukarı doğru açılan
  // "Yeni ürün ekle" panelini burada açıyoruz.
  //
  Future<void> _openAddProductSheet(String workspaceId) async {

    final added = await showModalBottomSheet<bool>(
      context: context,

      // Klavye açıldığında BottomSheet'in küçülmemesi
      // ve içeriğin yukarı doğru kayabilmesi için.
      isScrollControlled: true,

      // BottomSheet'in içinde gösterilecek widget.
      builder: (context) => _AddProductSheet(
        workspaceId: workspaceId,
        productService: _productService,
      ),
    );


    // Ürün gerçekten eklendiyse:
    if (added == true && mounted) {

      // Kullanıcıya kısa bir bilgi mesajı göster.
      //
      // SnackBar = ekranın alt tarafında kısa süre görünen mesaj.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ürün eklendi.'),
        ),
      );

      // Ürün eklendikten sonra stok listesini yenile.
      await _refresh(workspaceId);
    }
  }


  // Ürün arşivlendikten sonra kullanıcıya bilgi verir.
  void _showArchivedMessage(
    String workspaceId,
    ProductModel product,
  ) {
    final messenger = ScaffoldMessenger.of(context);

    // SnackBar ekranın altında çıkar.
    messenger.showSnackBar(
      SnackBar(
        content: Text('${product.name} listeden kaldırıldı.'),

        // SnackBar'ın sağ tarafında kapatma ikonu gösterir.
        showCloseIcon: true,

        // SnackBar içinde "Geri al" adlı bir işlem butonu.
        action: SnackBarAction(
          label: 'Geri al',

          // Geri al'a basıldığında ürünü tekrar aktif yap.
          onPressed: () async {
            try {
              await _productService.setArchived(
                workspaceId,
                product.id,
                false,
              );

              if (mounted) {
                await _refresh(workspaceId);
              }
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(
                  content: Text(authErrorMessage(e)),
                ),
              );
            }
          },
        ),
      ),
    );
  }


  // ==========================================================
  // STOK SAYFASININ GÖRSEL KISMI
  // ==========================================================
  @override
  Widget build(BuildContext context) {

    // Provider'dan aktif kullanıcı/oturum bilgilerini alıyoruz.
    final session = context.watch<SessionController>();

    // Kullanıcının seçtiği çalışma alanı.
    final workspace = session.activeWorkspace;


    // Çalışma alanı seçilmemişse stok ekranını göstermiyoruz.
    if (workspace == null) {
      return const Scaffold(
        backgroundColor: _linen,

        body: EmptyState(
          icon: Icons.folder_open_outlined,
          title: 'Çalışma alanı seçilmedi',
        ),
      );
    }


    // Stok verilerinin yüklenmesini hazırla.
    _ensureFuture(workspace.id);


    // ========================================================
    // SCAFFOLD
    // ========================================================
    //
    // Scaffold = sayfanın ana iskeleti.
    //
    // İçinde:
    // - AppBar
    // - body
    // - FloatingActionButton
    //
    // gibi ana bölümler bulunur.
    //
    return Scaffold(
      backgroundColor: _linen,


      // ======================================================
      // APPBAR
      // ======================================================
      //
      // Sayfanın EN ÜST kısmındaki başlık bölümü.
      //
      // Ekranda "Stoklarım" yazısının bulunduğu yer burası.
      //
      appBar: AppBar(
        backgroundColor: _linen,
        foregroundColor: _forest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        toolbarHeight: 64,

        // AppBar'ın ortasındaki başlık.
        title: const Text(
          'Stoklarım',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),

        // AppBar'ın içine zeytin dalı görseli yerleştiriliyor.
        flexibleSpace: SafeArea(
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 18),
              child: Image.asset(
                'assets/images/olive_branch.png',
                width: 62,
                height: 62,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                opacity: const AlwaysStoppedAnimation<double>(0.86),
              ),
            ),
          ),
        ),
      ),


      // ======================================================
      // SAĞ ALTTAKİ "ÜRÜN EKLE" BUTONU
      // ======================================================
      //
      // Burası senin aradığın ÜRÜN EKLE butonu.
      //
      // FloatingActionButton = genellikle ekranın sağ alt
      // tarafında duran özel buton türüdür.
      //
      // Burada "extended" kullanıldığı için sadece + ikonu değil,
      // ikon + "Ürün ekle" yazısı birlikte gösteriliyor.
      //
      floatingActionButton: !session.canManageProducts
          ? null
          : FloatingActionButton.extended(

              // Butona basılınca BottomSheet açılıyor.
              onPressed: () => _openAddProductSheet(workspace.id),

              // Butonun arka plan rengi.
              backgroundColor: AppColors.primaryGreen,

              // İkon ve yazının rengi.
              foregroundColor: Colors.white,

              // Butonun gölgesi.
              elevation: 6,

              // Butonun köşelerini yuvarlatıyor.
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),

              // Butonun solundaki + ikonu.
              icon: const Icon(Icons.add),

              // Butonun üzerinde görünen yazı.
              label: const Text(
                'Ürün ekle',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),


      // ======================================================
      // SAYFANIN ANA İÇERİĞİ
      // ======================================================
      body: FutureBuilder<List<_StockEntry>>(
        future: _stockFuture,

        // FutureBuilder verinin durumuna göre ekranı oluşturur.
        builder: (context, snapshot) {

          // Veriler geldiyse kullan.
          // Gelmediyse boş liste kullan.
          final allEntries =
              snapshot.data ?? const <_StockEntry>[];


          // Ürünlerden kategori listesini oluştur.
          final categories = <String>{
            'Tümü',
            'Yaklaşan',
            'Tarihi geçti',

            // Ürünlerin özel kategorilerini de ekle.
            for (final e in allEntries)
              if (e.product.category.trim().isNotEmpty &&
                  e.product.category.trim() != 'Genel')
                e.product.category.trim(),
          }.toList();


          // Arama + kategori filtresinden geçen ürünleri bul.
          final filtered = allEntries.where((entry) {

            final days = _daysLeft(entry);


            // Seçilen kategoriye uygun mu?
            final matchesCategory = switch (_selectedCategory) {
              'Tümü' => true,

              'Yaklaşan' =>
                days != null &&
                days >= 0 &&
                days <= 3,

              'Tarihi geçti' =>
                days != null &&
                days < 0,

              _ =>
                entry.product.category.trim() ==
                    _selectedCategory,
            };


            // Arama kelimesini küçültüyoruz.
            final q = _searchQuery.trim().toLowerCase();


            // Ürün adı, kategori veya barkod içerisinde
            // aranan kelime var mı?
            final matchesQuery =
                q.isEmpty ||
                entry.product.name
                    .toLowerCase()
                    .contains(q) ||
                entry.product.category
                    .toLowerCase()
                    .contains(q) ||
                entry.product.barcode
                    .toLowerCase()
                    .contains(q);


            return matchesCategory && matchesQuery;
          }).toList();


          // Kullanıcı aşağı çektiğinde yenileme yapılabilsin.
          return RefreshIndicator(
            onRefresh: () => _refresh(workspace.id),

            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),

              // Sayfanın kenar boşlukları.
              //
              // En alttaki 100 ise FloatingActionButton'a
              // içerik tarafından yer bırakıyor.
              padding: const EdgeInsets.fromLTRB(
                18,
                8,
                18,
                100,
              ),

              children: [

                // ==================================================
                // ARAMA KUTUSU
                // ==================================================
                //
                // TextField = kullanıcının klavyeden yazı girdiği kutu.
                //
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x184C3219),
                        offset: Offset(0, 3),
                        blurRadius: 8,
                      ),
                    ],
                  ),

                  child: TextField(

                    // Yazılan metni kontrol eder.
                    controller: _searchController,

                    // Kullanıcı her harf yazdığında arama değişir.
                    onChanged: (value) =>
                        setState(() => _searchQuery = value),

                    // TextField'ın görünümünü belirliyoruz.
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,

                      // Normal durumdaki çerçeve.
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(
                          color: Color(0xFFE6DAC9),
                        ),
                      ),

                      // Kullanıcı TextField'a tıklayınca
                      // çerçevenin rengi değişir.
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(
                          color: _forest,
                          width: 1.5,
                        ),
                      ),

                      // Kullanıcı henüz yazı yazmadığında görünen ipucu.
                      hintText: 'Ürün ara...',

                      // Sol taraftaki arama ikonu.
                      prefixIcon: const Icon(Icons.search),

                      // Kullanıcı bir şey yazdıysa sağda X çıkar.
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),

                              // X'e basınca arama temizlenir.
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            ),
                    ),
                  ),
                ),


                // ==================================================
                // KATEGORİ BUTONLARI
                // ==================================================
                //
                // ChoiceChip = küçük seçim butonu/etiketi.
                //
                // Örneğin:
                //
                // [ Tümü ] [ Yaklaşan ] [ Tarihi geçti ]
                //
                if (categories.length > 1) ...[
                  const SizedBox(height: 12),

                  SizedBox(
                    height: 46,

                    // Yatay kaydırılabilir kategori listesi.
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,

                      // Kategori butonları arasındaki boşluk.
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: 8),

                      itemBuilder: (context, index) {

                        final cat = categories[index];

                        // Bu kategori seçili mi?
                        final selected =
                            _selectedCategory == cat;


                        // ChoiceChip = ekrandaki kategori seçim butonu.
                        return ChoiceChip(
                          label: Text(
                            cat,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),

                          // Seçili olup olmadığı.
                          selected: selected,

                          // Seçili olduğunda yeşil.
                          selectedColor:
                              AppColors.primaryGreen,

                          showCheckmark: false,
                          backgroundColor: Colors.white,
                          surfaceTintColor: Colors.transparent,
                          shape: const StadiumBorder(),
                          side: BorderSide.none,
                          elevation: 2,
                          shadowColor: _softShadow,
                          selectedShadowColor: _softShadow,

                          // Kategoriye basılınca seçilen kategori değişir.
                          onSelected: (_) => setState(
                            () => _selectedCategory = cat,
                          ),
                        );
                      },
                    ),
                  ),
                ],


                const SizedBox(height: 16),


                // ==================================================
                // VERİ YÜKLENİYORSA
                // ==================================================
                if (snapshot.connectionState ==
                        ConnectionState.waiting &&
                    !snapshot.hasData)

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),

                    // CircularProgressIndicator =
                    // dönen yükleniyor işareti.
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  )


                // ==================================================
                // VERİ YÜKLENİRKEN HATA OLDUYSA
                // ==================================================
                else if (snapshot.hasError)

                  Column(
                    children: [

                      // Hata mesajı.
                      ErrorBanner(
                        message:
                            authErrorMessage(snapshot.error!),
                      ),

                      const SizedBox(height: 12),

                      // Hata olduğunda tekrar deneme butonu.
                      ElevatedButton(
                        onPressed: () =>
                            _refresh(workspace.id),

                        child: const Text('Tekrar dene'),
                      ),
                    ],
                  )


                // ==================================================
                // ÜRÜN YOKSA / ARAMA SONUCU BOŞSA
                // ==================================================
                else if (filtered.isEmpty)

                  EmptyState(
                    icon: Icons.inventory_2_outlined,

                    title: allEntries.isEmpty
                        ? 'Henüz ürün yok'
                        : 'Eşleşen ürün bulunamadı',

                    message: allEntries.isEmpty
                        ? (
                            session.canManageProducts
                                ? 'Sağ alttaki Ürün ekle butonu ile ilk ürününü ekleyebilirsin.'
                                : 'Ürünleri sahip veya yönetici ekleyebilir.'
                          )
                        : 'Arama veya kategori filtresini değiştirmeyi dene.',
                  )


                // ==================================================
                // ÜRÜNLER VARSA
                // ==================================================
                else ...[

                  // Filtrelenmiş bütün ürünleri tek tek göster.
                  for (final entry in filtered) ...[

                    // Her ürün için _StockTile adlı özel widget oluştur.
                    _StockTile(
                      name: entry.product.name,

                      quantityText: _formatQuantity(
                        entry.totalQuantity,
                        entry.product.unit,
                      ),

                      dateText: entry.totalQuantity <= 0
                          ? 'Stok yok'
                          : _formatExpiry(
                              entry.earliestExpiry,
                            ),

                      statusColor: entry.totalQuantity <= 0
                          ? AppColors.textSecondary
                          : _statusColor(entry),

                      imageUrl: entry.product.photoUrl,


                      // Ürün kartına tıklanınca detay BottomSheet'i aç.
                      onTap: () async {

                        var archived = false;

                        final changed =
                            await showProductDetailSheet(
                          context: context,
                          workspaceId: workspace.id,
                          product: entry.product,
                          lots: entry.lots,

                          // Kullanıcının ürün yönetme yetkisi var mı?
                          canManage: context
                              .read<SessionController>()
                              .canManageProducts,

                          lotService: _lotService,

                          // Ürün arşivlenirse true yapılır.
                          onArchived: () => archived = true,
                        );


                        // Detay ekranında değişiklik yapıldıysa
                        // stok listesini yenile.
                        if (changed == true && mounted) {
                          await _refresh(workspace.id);
                        }


                        // Ürün arşivlendiyse kullanıcıya mesaj göster.
                        if (archived && mounted) {
                          _showArchivedMessage(
                            workspace.id,
                            entry.product,
                          );
                        }
                      },
                    ),

                    // Ürün kartları arasındaki boşluk.
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}


// ============================================================
// YENİ ÜRÜN EKLEME BOTTOM SHEET'İ
// ============================================================
//
// Kullanıcı sağ alttaki "Ürün ekle" butonuna basınca
// bu widget BottomSheet'in içinde açılıyor.
//
// StatefulWidget çünkü:
// - form alanları değişiyor,
// - kaydetme durumu değişiyor,
// - hata mesajı oluşabiliyor.
//
class _AddProductSheet extends StatefulWidget {
  const _AddProductSheet({
    required this.workspaceId,
    required this.productService,
  });

  final String workspaceId;
  final ProductService productService;

  @override
  State<_AddProductSheet> createState() =>
      _AddProductSheetState();
}


class _AddProductSheetState extends State<_AddProductSheet> {

  // Formun doğrulanmasını kontrol eder.
  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  // Formdaki yazıları kontrol eden controller'lar.
  final TextEditingController _nameController =
      TextEditingController();

  final TextEditingController _categoryController =
      TextEditingController(text: 'Genel');

  final TextEditingController _unitController =
      TextEditingController(text: 'adet');

  final TextEditingController _minStockController =
      TextEditingController(text: '1');

  final TextEditingController _unitCostController =
      TextEditingController(text: '0');


  // Kaydetme sırasında true olur.
  bool _saving = false;

  // Formda hata varsa burada tutulur.
  String? _error;


  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _unitController.dispose();
    _minStockController.dispose();
    _unitCostController.dispose();
    super.dispose();
  }


  // ==========================================================
  // ÜRÜNÜ KAYDET
  // ==========================================================
  Future<void> _submit() async {

    // Formdaki zorunlu alanlar doğru doldurulmamışsa
    // kaydetme işlemini başlatma.
    if (!_formKey.currentState!.validate()) return;


    // Kaydetme başladı.
    setState(() {
      _saving = true;
      _error = null;
    });


    // Minimum stok değerini yazıdan sayıya çevir.
    final minStock = double.tryParse(
          _minStockController.text
              .trim()
              .replaceAll(',', '.'),
        ) ??
        0;


    // Birim maliyeti yazıdan sayıya çevir.
    final unitCost = double.tryParse(
          _unitCostController.text
              .trim()
              .replaceAll(',', '.'),
        ) ??
        0;


    // Formdan alınan bilgileri ProductModel nesnesine çeviriyoruz.
    final product = ProductModel(
      id: '',

      name: _nameController.text.trim(),

      barcode: '',

      unit: _unitController.text.trim().isEmpty
          ? 'adet'
          : _unitController.text.trim(),

      minimumStock: minStock < 0 ? 0 : minStock,

      unitCost: unitCost < 0 ? 0 : unitCost,

      category: _categoryController.text.trim().isEmpty
          ? 'Genel'
          : _categoryController.text.trim(),

      photoUrl: '',
    );


    try {

      // Ürünü ProductService aracılığıyla veri kaynağına kaydet.
      await widget.productService.addProduct(
        widget.workspaceId,
        product,
      );


      // Kaydetme başarılıysa BottomSheet'i kapat.
      //
      // pop(true) içindeki true, yukarıdaki
      // _openAddProductSheet() fonksiyonuna
      // "ürün başarıyla eklendi" bilgisini gönderir.
      if (mounted) {
        Navigator.of(context).pop(true);
      }

    } catch (e) {

      // Kaydetme sırasında hata olduysa ekranda hata göster.
      if (mounted) {
        setState(() {
          _saving = false;
          _error = authErrorMessage(e);
        });
      }
    }
  }


  @override
  Widget build(BuildContext context) {

    // Klavye açıldığında klavyenin kapladığı alanı öğreniyoruz.
    final bottomInset =
        MediaQuery.of(context).viewInsets.bottom;


    // BottomSheet'in dış kenar boşluğu.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + bottomInset,
      ),

      // Form = bütün giriş alanlarını bir grup halinde yönetir.
      child: Form(
        key: _formKey,

        // İçerik fazla uzunsa kaydırılabilsin.
        child: SingleChildScrollView(

          // Formdaki alanları ALT ALTA dizer.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                CrossAxisAlignment.stretch,

            children: [

              // BottomSheet başlığı.
              Text(
                'Yeni ürün ekle',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),


              const SizedBox(height: 14),


              // Hata varsa hata kutusunu göster.
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 12),
              ],


              // ==================================================
              // ÜRÜN ADI GİRİŞ KUTUSU
              // ==================================================
              //
              // TextFormField = kullanıcıdan bilgi almak için
              // kullanılan yazı giriş widget'ı.
              //
              TextFormField(
                controller: _nameController,

                // Buradaki labelText alanın ne olduğunu gösterir.
                decoration: const InputDecoration(
                  labelText: 'Ürün adı',
                ),

                // Ürün adı boş bırakılamaz.
                validator: (value) =>
                    (value == null ||
                            value.trim().isEmpty)
                        ? 'Ürün adı zorunlu'
                        : null,
              ),


              const SizedBox(height: 12),


              // ==================================================
              // KATEGORİ + BİRİM
              // ==================================================
              //
              // Row = iki TextFormField'ı YAN YANA koyuyor.
              //
              Row(
                children: [

                  // Expanded = kalan alanın yarısını kullanıyor.
                  Expanded(
                    child: TextFormField(
                      controller: _categoryController,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                      ),
                    ),
                  ),


                  const SizedBox(width: 12),


                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      decoration: const InputDecoration(
                        labelText: 'Birim',
                      ),
                    ),
                  ),
                ],
              ),


              const SizedBox(height: 12),


              // ==================================================
              // MİNİMUM STOK + BİRİM MALİYET
              // ==================================================
              Row(
                children: [

                  Expanded(
                    child: TextFormField(
                      controller: _minStockController,

                      // Bu alan sayı girişi için.
                      keyboardType:
                          const TextInputType
                              .numberWithOptions(
                        decimal: true,
                      ),

                      decoration: const InputDecoration(
                        labelText: 'Minimum stok',
                      ),
                    ),
                  ),


                  const SizedBox(width: 12),


                  Expanded(
                    child: TextFormField(
                      controller: _unitCostController,

                      // Bu alan da sayı girişi için.
                      keyboardType:
                          const TextInputType
                              .numberWithOptions(
                        decimal: true,
                      ),

                      decoration: const InputDecoration(
                        labelText: 'Birim maliyet',
                      ),
                    ),
                  ),
                ],
              ),


              const SizedBox(height: 12),


              // ==================================================
              // KAYDET BUTONU
              // ==================================================
              //
              // ElevatedButton = normal dolu buton.
              //
              // Buradaki buton "Ürün ekle" butonu DEĞİL.
              //
              // Bu, BottomSheet açıldıktan sonra formun
              // içindeki "Kaydet" butonudur.
              //
              ElevatedButton(

                // Kaydetme devam ediyorsa buton devre dışı.
                onPressed: _saving ? null : _submit,

                // Kaydetme sırasında dönen yükleme işareti,
                // normalde "Kaydet" yazısı gösteriliyor.
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Kaydet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ============================================================
// TEK BİR STOK ÜRÜNÜNÜN EKRANDAKİ KARTI
// ============================================================
//
// Bu widget stok listesindeki TEK BİR ÜRÜNÜ oluşturuyor.
//
// Örneğin:
// ┌──────────────────────────────────┐
// │ 🍌  Muz                5 adet → │
// │     22.12.2026                   │
// └──────────────────────────────────┘
//
// Bu kutunun tamamı Card.
//
class _StockTile extends StatelessWidget {
  const _StockTile({
    required this.name,
    required this.quantityText,
    required this.dateText,
    required this.statusColor,
    required this.imageUrl,
    required this.onTap,
  });

  final String name;
  final String quantityText;
  final String? dateText;
  final Color? statusColor;
  final String? imageUrl;

  // Ürün kartına tıklanınca çalışacak fonksiyon.
  final VoidCallback onTap;


  @override
  Widget build(BuildContext context) {

    // ========================================================
    // ÜRÜN ADI + MİKTAR
    // ========================================================
    //
    // Column = bu iki yazıyı ALT ALTA koyuyor.
    //
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [

        // Ürün adı.
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1D3026),
          ),
        ),


        const SizedBox(height: 2),


        // Ürün miktarı.
        Text(
          quantityText,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );


    // ========================================================
    // ÜRÜNÜN TARİH DURUMU
    // ========================================================
    //
    // Row = ikon + tarih bilgisini YAN YANA koyuyor.
    //
    final status = Row(
      mainAxisSize: MainAxisSize.min,
      children: [

        if (dateText != null) ...[

          // Durumu gösteren küçük nokta.
          Icon(
            Icons.circle,
            size: 8,
            color: statusColor ??
                AppColors.textSecondary,
          ),


          const SizedBox(width: 5),


          // Son kullanma tarihi.
          Flexible(
            child: Text(
              dateText!,
              style: const TextStyle(
                fontSize: 13,
              ),
            ),
          ),
        ],
      ],
    );


    // ========================================================
    // ÜRÜNÜN DIŞ KUTUSU
    // ========================================================
    //
    // Card = ekranda gördüğümüz ürün kutusunun kendisi.
    //
    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shadowColor: _softShadow,
      elevation: 5,
      margin: EdgeInsets.zero,

      // Kartın köşelerini yuvarlatıyor.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),

      // İçerik yuvarlak köşelerin dışına taşmasın.
      clipBehavior: Clip.antiAlias,


      // InkWell = Card'ın tamamını tıklanabilir hale getiriyor.
      child: InkWell(
        onTap: onTap,

        // Kartın içeriği kenarlara yapışmasın.
        child: Padding(
          padding: const EdgeInsets.all(8),

          // Row = fotoğraf, bilgiler ve ok
          // YAN YANA yerleştiriliyor.
          child: Row(
            children: [

              // ==================================================
              // ÜRÜN FOTOĞRAFI
              // ==================================================
              _SoftPhoto(
                child: ProductVisual(
                  name: name,
                  imageUrl: imageUrl,
                ),
              ),


              const SizedBox(width: 11),


              // ==================================================
              // ÜRÜN BİLGİLERİ
              // ==================================================
              //
              // Expanded = fotoğraf ve ok arasında kalan
              // alanı kullanmasını sağlar.
              //
              Expanded(
                child: LayoutBuilder(
                  builder: (context, bounds) {

                    // Kullanıcının yazı büyüklüğüne göre
                    // alanın yeterli olup olmadığını hesaplıyor.
                    final scale =
                        MediaQuery.textScalerOf(context)
                                .scale(13) /
                            13;


                    // Alan çok darsa:
                    //
                    // Ürün bilgileri ALT ALTA gösteriliyor.
                    if (bounds.maxWidth < 188 * scale) {
                      return Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          details,
                          const SizedBox(height: 4),
                          status,
                        ],
                      );
                    }


                    // Alan yeterliyse:
                    //
                    // Ürün bilgileri ve tarih YAN YANA.
                    return Row(
                      children: [

                        Expanded(
                          child: details,
                        ),

                        const SizedBox(width: 6),

                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 102 * scale,
                          ),
                          child: status,
                        ),
                      ],
                    );
                  },
                ),
              ),


              const SizedBox(width: 3),


              // Kartın sağındaki yön oku.
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ============================================================
// ÜRÜN FOTOĞRAFININ ETRAFINDAKİ YUMUŞAK EFEKT
// ============================================================
//
// Bu da bir Widget.
// Fotoğrafı alıyor ve kenarlarına blur/geçiş efekti uyguluyor.
//
class _SoftPhoto extends StatelessWidget {
  const _SoftPhoto({
    required this.child,
  });

  // İçine gönderilen fotoğraf widget'ı.
  final Widget child;


  @override
  Widget build(BuildContext context) {

    // ClipRRect = fotoğrafın köşelerini yuvarlatır.
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),

      // Stack = widget'ları ÜST ÜSTE koymak için kullanılır.
      child: Stack(
        children: [

          // En altta gerçek fotoğraf.
          child,


          // Fotoğrafın üzerine blur efekti.
          Positioned.fill(
            child: IgnorePointer(
              child: ClipPath(
                clipper: const _PhotoRim(),

                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(
                    sigmaX: 1.7,
                    sigmaY: 1.7,
                  ),

                  child: const ColoredBox(
                    color: Color(0x16FFFFFF),
                  ),
                ),
              ),
            ),
          ),


          // Fotoğrafın kenarlarına beyaz geçiş efekti.
          for (final axis in [
            Alignment.centerLeft,
            Alignment.topCenter,
          ])
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: axis,
                      end: -axis,
                      colors: const [
                        Color(0xC0FFFFFF),
                        Color(0x00FFFFFF),
                        Color(0x00FFFFFF),
                        Color(0xC0FFFFFF),
                      ],
                      stops: const [
                        0,
                        0.10,
                        0.90,
                        1,
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}


// Fotoğrafın kenarındaki özel kırpma alanını oluşturuyor.
class _PhotoRim extends CustomClipper<Path> {
  const _PhotoRim();

  @override
  Path getClip(Size size) {

    // Fotoğrafın tamamını kapsayan alan.
    final bounds = Offset.zero & size;

    // Dış alanı oluşturup iç tarafta boşluk bırakıyoruz.
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds)
      ..addRRect(
        RRect.fromRectAndRadius(
          bounds.deflate(4),
          const Radius.circular(7),
        ),
      );
  }


  // Kırpma şekli değişmediği için tekrar hesaplamaya gerek yok.
  @override
  bool shouldReclip(_PhotoRim oldClipper) => false;
}