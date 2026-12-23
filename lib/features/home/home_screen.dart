import 'dart:ui' as ui show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/notifications/notification_service.dart';
import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_error_messages.dart';
import '../../core/widgets/app_images.dart';
import '../../core/widgets/widgets.dart';
import '../session/workspace_sheet.dart';
import 'home_summary_loader.dart';


// Bu widget ana sayfanın kendisi.
// StatefulWidget olmasının sebebi, ekrandaki verilerin yüklenme durumunun
// ve yenileme işlemlerinin zaman içinde değişebilmesi.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onNavigateTab, this.refreshTick = 0});

  // Ana ekrandan başka bir sekmeye geçmek gerektiğinde kullanılıyor.
  final ValueChanged<int>? onNavigateTab;

  // Dışarıdan gelen yenileme bilgisini tutuyor.
  final int refreshTick;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}


class _HomeScreenState extends State<HomeScreen> {

  // Bu sayfaya özel bazı renkler.
  static const _linen = Color(0xFFEFE4D2);
  static const _ink = Color(0xFF173D2C);
  static const _shadow = Color(0x69432F1D);

  // Ana sayfadaki özet bilgileri Firebase/veri kaynağından yükleyen servis.
  final HomeSummaryLoader _loader = HomeSummaryLoader();

  String? _loadedWorkspaceId;
  int _loadedTick = -1;

  // FutureBuilder aşağıdaki Future üzerinden verilerin yüklenmesini takip ediyor.
  Future<HomeSummaryData>? _summaryFuture;


  // Aynı çalışma alanı ve aynı refreshTick için tekrar tekrar veri çekmemek
  // amacıyla Future nesnesini hazırlıyor.
  void _ensureFuture(String workspaceId) {
    if (_loadedWorkspaceId != workspaceId ||
        _loadedTick != widget.refreshTick ||
        _summaryFuture == null) {
      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;

      // Burada gerçek veri yükleme işlemi başlıyor.
      _summaryFuture = _loader.load(workspaceId);
    }
  }


  // Kullanıcı ekranı aşağı çekerek yenilediğinde çalışıyor.
  Future<void> _refresh(String workspaceId) async {
    final future = _loader.load(workspaceId);

    // Yeni veriyi ekrana aktarıyoruz.
    setState(() {
      _loadedWorkspaceId = workspaceId;
      _loadedTick = widget.refreshTick;
      _summaryFuture = future;
    });

    await future;
  }


  // Miktarı ekranda düzgün göstermek için formatlıyor.
  // Örneğin 2.0 yerine "2 kg", 2.5 yerine "2.5 kg".
  String _formatQuantity(double value, String unit) {
    final isWhole = value == value.roundToDouble();

    final formatted =
        isWhole ? value.toInt().toString() : value.toStringAsFixed(1);

    return '$formatted $unit';
  }


  // Ürünün durumuna göre tarih/öncelik rengini belirliyor.
  Color _statusColorFor(HomePriorityItem item) {
    if (item.hasExpiredTett ||
        item.daysRemaining <= 1 ||
        item.priorityLevel == 'high') {
      return AppColors.alertRed;
    }

    if (item.priorityLevel == 'medium' || item.daysRemaining <= 3) {
      return AppColors.statusOrange;
    }

    return AppColors.statusGreen;
  }


  @override
  Widget build(BuildContext context) {

    // Provider üzerinden aktif oturum bilgilerini alıyoruz.
    final session = context.watch<SessionController>();
    final workspace = session.activeWorkspace;


    // Eğer çalışma alanı seçilmemişse normal ana sayfa yerine
    // kullanıcıya "çalışma alanı seçilmedi" mesajı gösteriliyor.
    if (workspace == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.folder_open_outlined,
          title: 'Çalışma alanı seçilmedi',
        ),
      );
    }


    // Gerekli verilerin yüklenmesi için Future hazırlanıyor.
    _ensureFuture(workspace.id);


    // Scaffold = bu sayfanın ana iskeleti.
    // İçinde AppBar, body gibi ana bölümleri tutuyor.
    return Scaffold(
      backgroundColor: _linen,

      // APPBAR:
      // Ekranın en üstündeki başlık bölümü.
      appBar: AppBar(
        backgroundColor: _linen,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: _ink,
        centerTitle: false,
        titleSpacing: 20,

        // AppBar'ın title bölümünün içine bir Row koyuyoruz.
        // Row = çocuklarını YAN YANA dizer.
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [

            // Logo
            Image.memory(
              appImage('logo'),
              width: 34,
            ),

            // Logo ile yazı arasındaki boşluk.
            const SizedBox(width: 10),

            // AppBar içindeki başlık yazısı.
            const Text(
              'İsrafı Önle',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F3D2B),
              ),
            ),
          ],
        ),

        // AppBar'ın sağ tarafındaki butonlar.
        actions: [
          // IconButton = sadece ikon şeklindeki tıklanabilir buton.
          IconButton(
            tooltip: 'Tarih hatırlatmaları',

            // Butona basılınca bildirim hatırlatmaları kuruluyor.
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);

              try {
                final text = await NotificationService.instance.remind(
                  workspace.id,
                );

                // İşlem başarılıysa SnackBar gösteriliyor.
                // SnackBar = ekranın alt tarafında kısa süre görünen mesaj.
                messenger.showSnackBar(
                  SnackBar(content: Text(text)),
                );
              } catch (e) {
                debugPrint('Bildirim hatası: $e');

                // Hata olduğunda da kullanıcıya SnackBar ile bilgi veriliyor.
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Hatırlatmalar kurulamadı.'),
                  ),
                );
              }
            },

            // Butonun görünen kısmı bu ikon.
            icon: const Icon(Icons.notifications_none_outlined),
          ),
        ],
      ),


      // BODY:
      // AppBar'ın altında kalan ana sayfa içeriği.
      body: FutureBuilder<HomeSummaryData>(
        future: _summaryFuture,

        // FutureBuilder verinin yüklenme durumuna göre
        // hangi içeriğin gösterileceğini belirliyor.
        builder: (context, snapshot) {
          return RefreshIndicator(
            // Kullanıcı aşağı çektiğinde sayfayı yenile.
            onRefresh: () => _refresh(workspace.id),

            child: ListView(
              padding: const EdgeInsets.all(20),

              // ListView'un içindeki children ekranın bölümleridir.
              children: [

                // Üst bölüm:
                // Solda kullanıcı bilgileri,
                // sağda zeytin dalı görseli bulunuyor.
                Row(
                  children: [

                    // Expanded kalan alanı mümkün olduğunca kaplıyor.
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          // Kullanıcıya gösterilen büyük başlık.
                          Text(
                            'Merhaba, ${session.firstName}',
                            style: const TextStyle(
                              fontSize: 25,
                              color: _ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),

                          const SizedBox(height: 6),

                          // Açıklama yazısı.
                          const Text(
                            'Daha bilinçli bir tüketim için\nstoklarını takip et.',
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),


                          // InkWell = üzerine tıklanabilen alan.
                          // Buraya tıklanınca çalışma alanı seçme paneli açılıyor.
                          InkWell(
                            onTap: () => showWorkspaceSheet(context),

                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),

                              // Çalışma alanı adı ve aşağı ok yan yana.
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [

                                  Flexible(
                                    child: Text(
                                      '${workspace.name} · ${session.roleLabel}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.primaryGreen,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),

                                  // Çalışma alanı seçilebilir olduğunu
                                  // göstermek için aşağı ok.
                                  const Icon(
                                    Icons.expand_more,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 6),

                    // Sağ taraftaki zeytin dalı görseli.
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: Image.asset(
                        'assets/images/olive_branch.png',
                        width: MediaQuery.sizeOf(context).width * 0.30,
                        fit: BoxFit.contain,
                        opacity: const AlwaysStoppedAnimation<double>(0.84),
                        excludeFromSemantics: true,
                      ),
                    ),
                  ],
                ),


                const SizedBox(height: 16),


                // VERİ YÜKLENİYORSA:
                // Henüz veri gelmediyse dönen yükleme işareti gösteriliyor.
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),

                    // CircularProgressIndicator = dönen yükleniyor işareti.
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  )


                // VERİ YÜKLENİRKEN HATA OLDUYSA:
                else if (snapshot.hasError)
                  Column(
                    children: [

                      // Hata mesajı.
                      ErrorBanner(
                        message: authErrorMessage(snapshot.error!),
                      ),

                      const SizedBox(height: 12),

                      // Normal bir buton.
                      ElevatedButton(
                        // Basıldığında veriler tekrar yükleniyor.
                        onPressed: () => _refresh(workspace.id),

                        // Butonun içindeki yazı.
                        child: const Text('Tekrar dene'),
                      ),
                    ],
                  )


                // VERİ BAŞARIYLA GELDİYSE:
                else ...[

                  // Üstteki 3 özet kartını oluşturuyor.
                  _buildSummaryRow(snapshot.data!),

                  const SizedBox(height: 20),


                  // "Öncelikli tüket" başlığı.
                  SectionHeader(
                    title: 'Öncelikli tüket',
                    actionLabel: 'Tümünü gör',

                    // "Tümünü gör"e basınca stok sekmesine geçiyor.
                    onAction: () => widget.onNavigateTab?.call(1),
                  ),

                  const SizedBox(height: 10),


                  // Öncelikli ürün kartlarını oluşturuyor.
                  _buildPrioritySection(snapshot.data!),

                  const SizedBox(height: 16),


                  // Kullanıcının ürün yönetme yetkisi varsa
                  // "Ürün ekle" butonu gösteriliyor.
                  if (session.canManageProducts) ...[

                    // ElevatedButton.icon =
                    // Yazı + ikon içeren normal buton.
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        elevation: 6,
                        shadowColor: const Color(0x8828422B),
                        backgroundColor: const Color(0xFF166139),
                        foregroundColor: Colors.white,

                        // Butonun köşelerini yuvarlatıyoruz.
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),

                      // Butona basılınca stok sekmesine gidiliyor.
                      onPressed: () => widget.onNavigateTab?.call(1),

                      // Butonun solundaki ikon.
                      icon: const Icon(Icons.add_circle_outline),

                      // Butonun üzerindeki yazı.
                      label: const Text('Ürün Ekle'),
                    ),

                    const SizedBox(height: 16),
                  ],


                  // Buradaki Card gerçek bir KUTUDUR.
                  //
                  // Yani ekranda gördüğümüz:
                  // "Gıda israfını azaltmak..." bölümünün dış kutusu Card.
                  Card(
                    elevation: 4,
                    shadowColor: _shadow,
                    surfaceTintColor: Colors.transparent,
                    color: const Color(0xFFE2E8D5),

                    // Card'ın içine ListTile koyuyoruz.
                    // ListTile hazır bir satır düzenidir.
                    child: ListTile(

                      // Kartın tamamına tıklanabilirlik veriyoruz.
                      onTap: () => widget.onNavigateTab?.call(2),

                      // Sol taraftaki ikon.
                      leading: const Icon(
                        Icons.eco,
                        color: AppColors.primaryGreen,
                      ),

                      // Kartın ana yazısı.
                      title: const Text(
                        'Gıda israfını azaltmak için küçük adımlar büyük fark yaratır.',
                        style: TextStyle(fontSize: 13),
                      ),

                      // Sağ taraftaki ok ikonu.
                      trailing: const Icon(Icons.chevron_right),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }


  // ============================================================
  // ÖZET KARTLARI
  // ============================================================

  Widget _buildSummaryRow(HomeSummaryData data) {

    // Buradaki card() fonksiyonu tek bir özet kartının
    // nasıl oluşturulacağını belirliyor.
    Widget card(
      IconData icon,
      String label,
      int value,
      int tab,
      bool urgent,
    ) {

      // Expanded:
      // Row içinde kartın kendisine mümkün olduğunca eşit alan verir.
      return Expanded(
        child: DecoratedBox(

          // DecoratedBox burada kartın arkasındaki
          // dekorasyon/gölge/yuvarlak köşe kısmını oluşturuyor.
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),

            boxShadow: const [
              BoxShadow(
                color: Color(0x2249321D),
                blurRadius: 12,
                spreadRadius: -2,
                offset: Offset(0, 6),
              ),
            ],
          ),

          // Asıl içerik SummaryCard widget'ının içinde.
          child: SummaryCard(
            icon: icon,
            label: label,
            value: '$value',
            urgent: urgent,

            // Karta basınca ilgili sekmeye geçiyor.
            onTap: () => widget.onNavigateTab?.call(tab),
          ),
        ),
      );
    }


    // Row = bu üç kartı YAN YANA dizer.
    //
    // ÖNEMLİ:
    // Row önce kartları oluşturup sonra içine yazı koymuyor.
    //
    // Burada her "card(...)" çağrısı kendi kart widget'ını
    // ve o kartın içeriğini birlikte oluşturuyor.
    return Row(
      children: [

        // 1. kart
        card(
          Icons.inventory_2_outlined,
          'Toplam ürün',
          data.totalProducts,
          1,
          false,
        ),

        const SizedBox(width: 20),

        // 2. kart
        card(
          Icons.warning_amber_rounded,
          'Tüketilmeli',
          data.toConsumeCount,
          1,
          data.toConsumeCount > 0,
        ),

        const SizedBox(width: 10),

        // 3. kart
        card(
          Icons.format_list_bulleted,
          'Alışveriş listesi',
          data.shoppingCount,
          2,
          false,
        ),
      ],
    );
  }


  // ============================================================
  // ÖNCELİKLİ ÜRÜNLER
  // ============================================================

  Widget _buildPrioritySection(HomeSummaryData data) {

    // Hiç öncelikli ürün yoksa tek bir Card gösteriyoruz.
    if (data.priorityItems.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),

          // Card'ın içindeki yazı.
          child: Text(
            'Öncelikli tüketilecek ürün bulunmuyor.',
          ),
        ),
      );
    }


    // En fazla 2 ürün gösteriliyor.
    final items = data.priorityItems.take(2).toList();


    // İki ürün kartını YAN YANA yerleştiriyoruz.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // İlk ürün kartı.
        Expanded(
          child: _buildPriorityCard(items[0]),
        ),

        const SizedBox(width: 12),

        // İkinci ürün varsa ikinci kartı göster.
        Expanded(
          child: items.length > 1
              ? _buildPriorityCard(items[1])
              : const SizedBox.shrink(),
        ),
      ],
    );
  }


  // ============================================================
  // TEK BİR ÖNCELİKLİ ÜRÜN KARTI
  // ============================================================

  Widget _buildPriorityCard(HomePriorityItem item) {
    final now = DateTime.now();

    final date = DateTime(
      now.year,
      now.month,
      now.day + item.daysRemaining,
    );

    final color = _statusColorFor(item);


    // BURASI GERÇEK ÜRÜN KUTUSU.
    //
    // Card = dış kutu.
    return Card(
      color: Colors.white,
      elevation: 6,
      shadowColor: _shadow,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,

      // Kutunun köşelerini yuvarlatıyoruz.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),

      // İçerik köşelerin dışına taşmasın.
      clipBehavior: Clip.antiAlias,


      // Card'ın içine InkWell koyduk.
      // Böylece kartın tamamına tıklanabiliyor.
      child: InkWell(
        onTap: () => widget.onNavigateTab?.call(1),

        // Padding = Card'ın içeriğinin kenarlara yapışmasını önlüyor.
        child: Padding(
          padding: const EdgeInsets.all(8),

          // Column = kartın içindeki elemanları ALT ALTA dizer.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // 1. KART İÇERİĞİ:
              // Ürünün fotoğrafı.
              _SoftPhoto(
                child: ProductVisual(
                  name: item.productName,
                  imageUrl: item.photoUrl,
                  width: double.infinity,
                  height: 136,
                ),
              ),


              const SizedBox(height: 9),


              // 2. KART İÇERİĞİ:
              // Ürün adı ve "Son Tarih" yazısı YAN YANA.
              Row(
                children: [

                  // Ürün adı kalan alanı kaplasın.
                  Expanded(
                    child: Text(
                      item.productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  const SizedBox(width: 4),

                  // Sağ taraftaki küçük "Son Tarih" yazısı.
                  const Text(
                    'Son Tarih',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),


              const SizedBox(height: 5),


              // 3. KART İÇERİĞİ:
              // Takvim ikonu ve tarih YAN YANA.
              Row(
                children: [

                  // Takvim ikonu.
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: color,
                  ),

                  const SizedBox(width: 5),

                  // Tarih yazısı.
                  Flexible(
                    child: Text(
                      '${date.day.toString().padLeft(2, '0')}.'
                      '${date.month.toString().padLeft(2, '0')}.${date.year}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),


              const SizedBox(height: 6),


              // 4. KART İÇERİĞİ:
              // Miktarı gösteren küçük renkli kutu.
              //
              // Burada Container = küçük kutunun kendisi.
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),

                // Container'ın arka plan rengi ve köşe şekli.
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F1E2),
                  borderRadius: BorderRadius.circular(20),
                ),

                // Küçük kutunun içindeki yazı.
                child: Text(
                  _formatQuantity(
                    item.totalQuantity,
                    item.unit,
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: _ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ============================================================
// FOTOĞRAF İÇİN ÖZEL WIDGET
// ============================================================

// Bu widget ürün fotoğrafının kenarlarını yumuşatmak için kullanılıyor.
// İçine başka bir widget (child) alıyor.
class _SoftPhoto extends StatelessWidget {
  const _SoftPhoto({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {

    // ClipRRect = içindeki widget'ın köşelerini kırpar/yuvarlatır.
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),

      // Stack = widget'ları üst üste koymak için kullanılır.
      child: Stack(
        children: [

          // Önceden gönderilen fotoğraf widget'ı burada gösteriliyor.
          child,


          // Fotoğrafın üzerine efekt uygulayan bölüm.
          Positioned.fill(
            child: IgnorePointer(
              child: ClipPath(
                clipper: const _PhotoRim(),

                // Fotoğrafın kenarlarına blur efekti uygulanıyor.
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(
                    sigmaX: 2.4,
                    sigmaY: 2.4,
                  ),

                  child: const ColoredBox(
                    color: Color(0x16FFFFFF),
                  ),
                ),
              ),
            ),
          ),


          // Fotoğrafın üzerine kenarlarda hafif beyaz geçişler ekleniyor.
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
                      stops: [0, 0.07, 0.93, 1],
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


// Fotoğrafın hangi kısmının kırpılacağını belirleyen özel sınıf.
class _PhotoRim extends CustomClipper<Path> {
  const _PhotoRim();

  @override
  Path getClip(Size size) {

    // Fotoğrafın tamamını kapsayan alan.
    final bounds = Offset.zero & size;

    // Dış alanı oluşturup ortada iç boşluk bırakıyoruz.
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds)
      ..addRRect(
        RRect.fromRectAndRadius(
          bounds.deflate(7),
          const Radius.circular(7),
        ),
      );
  }

  // Bu kırpma şekli değişmediği için tekrar hesaplanmasına gerek yok.
  @override
  bool shouldReclip(_PhotoRim oldClipper) => false;
}