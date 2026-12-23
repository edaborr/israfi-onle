import '../../models/lot_model.dart';
import '../../models/movement_model.dart';
import '../../models/product_model.dart';
import '../../models/shopping_item_model.dart';

import '../../services/critical_stock_service.dart';
import '../../services/lot_service.dart';
import '../../services/movement_service.dart';
import '../../services/priority_service.dart';
import '../../services/product_service.dart';
import '../../services/shopping_list_service.dart';


// ============================================================
// ANA SAYFADA GÖSTERİLECEK ÖNCELİKLİ ÜRÜNÜ TEMSİL EDİYOR
// ============================================================
//
// Bu bir ekran widget'ı değil.
// Sadece "öncelikli bir ürünün hangi bilgileri olsun?"
// sorusunun cevabını tutan veri sınıfı.
//
// Örneğin:
// Elma
// 2 kg
// 1 gün kaldı
// Öncelik: high
//
class HomePriorityItem {
  const HomePriorityItem({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.totalQuantity,
    required this.daysRemaining,
    required this.priorityScore,
    required this.priorityLevel,
    required this.hasExpiredTett,
    this.photoUrl = '',
  });

  // Ürünün Firebase'deki ID'si.
  final String productId;

  // Ekranda gösterilecek ürün adı.
  final String productName;

  // kg, adet, litre gibi birim.
  final String unit;

  // Ürünün toplam miktarı.
  final double totalQuantity;

  // Son tüketim tarihine kaç gün kaldığı.
  final int daysRemaining;

  // Öncelik hesabından çıkan sayısal puan.
  final double priorityScore;

  // Öncelik seviyesi: high / medium / low gibi.
  final String priorityLevel;

  // Ürünün son tüketim tarihi geçmiş mi?
  final bool hasExpiredTett;

  // Ürün fotoğrafının adresi.
  // Fotoğraf yoksa boş String kullanılıyor.
  final String photoUrl;
}


// ============================================================
// ANA SAYFANIN İHTİYAÇ DUYDUĞU TÜM ÖZET VERİLER
// ============================================================
//
// HomeScreen bu sınıftan gelen bilgileri kullanarak
// ekranda kartları ve ürünleri gösteriyor.
//
// Örneğin:
// totalProducts      → "Toplam ürün" kartındaki sayı
// toConsumeCount     → "Tüketilmeli" kartındaki sayı
// shoppingCount      → "Alışveriş listesi" kartındaki sayı
//
class HomeSummaryData {
  const HomeSummaryData({
    required this.totalProducts,
    required this.toConsumeCount,
    required this.shoppingCount,
    required this.criticalCount,
    required this.priorityItems,
    required this.shoppingPreview,
  });

  // Toplam aktif ürün sayısı.
  final int totalProducts;

  // Öncelikli olarak tüketilmesi gereken ürün sayısı.
  final int toConsumeCount;

  // Satın alınmamış alışveriş ürünü sayısı.
  final int shoppingCount;

  // Kritik stok durumundaki ürün sayısı.
  final int criticalCount;

  // Ana sayfada gösterilecek öncelikli ürünlerin listesi.
  final List<HomePriorityItem> priorityItems;

  // Alışveriş listesinden ana sayfada gösterilecek
  // kısa önizleme listesi.
  final List<ShoppingItemModel> shoppingPreview;
}


// ============================================================
// ANA SAYFA VERİLERİNİ TOPLAYAN SINIF
// ============================================================
//
// HomeScreen veriyi kendisi tek tek Firebase'den çekmiyor.
//
// HomeScreen şunu söylüyor:
//
//     _loader.load(workspace.id)
//
// HomeSummaryLoader da gerekli servisleri kullanarak
// bütün verileri topluyor ve HomeSummaryData olarak geri gönderiyor.
//
class HomeSummaryLoader {
  HomeSummaryLoader({
    ProductService? productService,
    LotService? lotService,
    MovementService? movementService,
    ShoppingListService? shoppingListService,
    PriorityService? priorityService,
    CriticalStockService? criticalStockService,
  })  : _productService = productService ?? ProductService(),
        _lotService = lotService ?? LotService(),
        _movementService = movementService ?? MovementService(),
        _shoppingListService = shoppingListService ?? ShoppingListService(),
        _priorityService = priorityService ?? PriorityService(),
        _criticalStockService = criticalStockService ?? CriticalStockService();


  // Bu servisler gerçek verileri getiren/hesaplayan sınıflar.
  //
  // HomeSummaryLoader'ın görevi:
  //
  // ProductService       → ürünleri getir
  // LotService           → lotları getir
  // MovementService      → stok hareketlerini getir
  // ShoppingListService  → alışveriş listesini getir
  // PriorityService      → öncelik hesabı yap
  // CriticalStockService → kritik stokları bul
  //
  final ProductService _productService;
  final LotService _lotService;
  final MovementService _movementService;
  final ShoppingListService _shoppingListService;
  final PriorityService _priorityService;
  final CriticalStockService _criticalStockService;


  // ==========================================================
  // ANA İŞLEM BURADA BAŞLIYOR
  // ==========================================================
  //
  // workspaceId = hangi Ev/İşletme çalışma alanının verilerini
  // istediğimizi söylüyor.
  //
  // Örneğin:
  // workspaceId = "ev123"
  //
  // demek:
  // "Ev123 çalışma alanının ürünlerini, lotlarını,
  // stok hareketlerini ve alışveriş listesini getir."
  //
  Future<HomeSummaryData> load(String workspaceId) async {

    // DÖRT FARKLI VERİYİ AYNI ANDA İSTİYORUZ.
    //
    // Future.wait sayesinde birinin bitmesini bekleyip
    // diğerine geçmek yerine hepsinin sonucunu birlikte bekliyoruz.
    //
    // 0 → ürünler
    // 1 → lotlar
    // 2 → stok hareketleri
    // 3 → alışveriş listesi
    //
    final results = await Future.wait<dynamic>([
      _productService.getProducts(workspaceId),
      _lotService.getLots(workspaceId),
      _movementService.getMovements(workspaceId),
      _shoppingListService.getItems(workspaceId),
    ]);


    // ----------------------------------------------------------
    // GELEN SONUÇLARI KENDİ TİPLERİNE AYIRIYORUZ
    // ----------------------------------------------------------

    // Ürünlerden archived=true olanları çıkarıyoruz.
    //
    // Yani arşivlenmiş ürünleri ana sayfada aktif ürün olarak
    // kabul etmiyoruz.
    final products = (results[0] as List<ProductModel>)
        .where((product) => !product.archived)
        .toList();


    // Lot bilgileri.
    final lots = results[1] as List<LotModel>;

    // Stok hareketleri.
    final movements = results[2] as List<MovementModel>;

    // Alışveriş listesi.
    final shoppingItems = results[3] as List<ShoppingItemModel>;


    // ==========================================================
    // ÜRÜNLERİ ID'LERİNE GÖRE HIZLI BULABİLECEĞİMİZ BİR MAP
    // OLUŞTURUYORUZ
    // ==========================================================
    //
    // Örneğin:
    //
    // "urun123" → Elma
    // "urun456" → Süt
    //
    // Böylece daha sonra sadece productId geldiğinde
    // o ürünü kolayca bulabiliyoruz.
    //
    final productMap = {
      for (final p in products)
        p.id: p
    };


    // ==========================================================
    // ÖNCELİKLİ ÜRÜNLERİ HESAPLA
    // ==========================================================
    //
    // Burada HomeSummaryLoader kendi başına öncelik hesabı
    // yapmıyor.
    //
    // Bu işi PriorityService'e bırakıyor.
    //
    // Ona:
    // - ürünleri
    // - lotları
    // - stok hareketlerini
    //
    // veriyoruz.
    //
    final rawPriorities = _priorityService.calculatePriorities(
      products: products,
      lots: lots,
      movements: movements,
    );


    // PriorityService'in döndürdüğü ham veriyi
    // HomePriorityItem nesnelerine çeviriyoruz.
    //
    // Yani:
    //
    // Firebase/veri → PriorityService → HomePriorityItem
    //
    final priorityItems = rawPriorities.map((row) {

      // Öncelik sonucundaki ürün ID'sini alıyoruz.
      final productId = row['productId'] as String;

      // Bu ID'ye sahip gerçek ürünü buluyoruz.
      final product = productMap[productId];


      // Kaç gün kaldığını alıyoruz.
      //
      // Eğer değer yoksa 999 kullanılıyor.
      // Yani "çok uzun süre var" gibi davranıyoruz.
      final days =
          (row['daysRemaining'] as num?)?.toInt() ?? 999;


      // Öncelik puanı yoksa 0 kabul ediyoruz.
      final score =
          (row['priorityScore'] as num?)?.toDouble() ?? 0;


      // Öncelik seviyesi yoksa low kabul ediyoruz.
      final level =
          (row['priorityLevel'] as String?) ?? 'low';


      // Son tüketim tarihi geçmiş bilgisi yoksa false.
      final expiredTett =
          (row['hasExpiredTett'] as bool?) ?? false;


      // Artık HomeScreen'in kullanabileceği
      // düzenli bir HomePriorityItem oluşturuyoruz.
      return HomePriorityItem(
        productId: productId,

        // Öncelik servisinden isim geldiyse onu kullan.
        // Gelmezse product içindeki ismi kullan.
        // İkisi de yoksa boş bırak.
        productName:
            (row['productName'] as String?) ??
            product?.name ??
            '',

        // Aynı mantık birim için de geçerli.
        unit:
            (row['unit'] as String?) ??
            product?.unit ??
            '',

        // Toplam miktar yoksa 0 kabul et.
        totalQuantity:
            (row['totalQuantity'] as num?)?.toDouble() ?? 0,

        daysRemaining: days,
        priorityScore: score,
        priorityLevel: level,
        hasExpiredTett: expiredTett,

        // Ürünün fotoğrafı varsa al,
        // yoksa boş String.
        photoUrl: product?.photoUrl ?? '',
      );
    }).toList();


    // ==========================================================
    // "TÜKETİLMELİ" SAYISINI HESAPLA
    // ==========================================================
    //
    // Her öncelikli ürün "tüketilmeli" sayılmıyor.
    //
    // Şu şartlardan biri varsa tüketilmeli kabul ediliyor:
    //
    // 1. Öncelik seviyesi high
    // 2. Son tüketim tarihi geçmiş
    // 3. 2 gün veya daha az kalmış
    //
    final toConsumeCount = priorityItems.where((item) {
      return item.priorityLevel == 'high' ||
          item.hasExpiredTett ||
          item.daysRemaining <= 2;
    }).length;


    // ==========================================================
    // KRİTİK STOKLARI BUL
    // ==========================================================
    //
    // Buradaki hesaplamayı CriticalStockService yapıyor.
    final criticalProducts = _criticalStockService.getCriticalProducts(
      products: products,
      lots: lots,
    );


    // ==========================================================
    // SATIN ALINMAMIŞ ALIŞVERİŞ ÜRÜNLERİNİ BUL
    // ==========================================================
    //
    // isPurchased == false olanlar hâlâ alınması gereken ürünler.
    final pendingShopping = shoppingItems
        .where((item) => !item.isPurchased)
        .toList();


    // ==========================================================
    // EN SON HOME SCREEN'E VERİYİ GÖNDER
    // ==========================================================
    //
    // Burada artık bütün hesaplamalar bitti.
    //
    // HomeScreen'e:
    //
    // Toplam ürün sayısı
    // Tüketilmesi gereken ürün sayısı
    // Alışveriş sayısı
    // Kritik stok sayısı
    // Öncelikli ürünler
    // Alışveriş önizlemesi
    //
    // tek bir HomeSummaryData içinde gönderiliyor.
    //
    return HomeSummaryData(
      totalProducts: products.length,

      toConsumeCount: toConsumeCount,

      shoppingCount: pendingShopping.length,

      criticalCount: criticalProducts.length,

      priorityItems: priorityItems,

      // Ana sayfada alışveriş listesinin en fazla
      // ilk 4 elemanı kullanılacak.
      shoppingPreview: pendingShopping.take(4).toList(),
    );
  }
}