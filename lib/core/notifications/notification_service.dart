import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../services/lot_service.dart';
import '../../services/product_service.dart';

/// Tarihi yaklaşan partiler için telefon bildirimi.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'expiry_reminders',
      'Tarih hatırlatmaları',
      channelDescription: 'Tarihi yaklaşan ürünler',
      importance: Importance.max,
      priority: Priority.high,
    ),
  );

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  /// İzin ister, hemen bir özet bildirimi gösterir ve tarihten bir gün önce
  /// saat 09:00 için hatırlatma planlar. Ekranda gösterilecek metni döndürür.
  Future<String> remind(String workspaceId) async {
    await _init();

    final allowed = await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    if (allowed == false) {
      return 'Bildirim izni kapalı. Telefon ayarlarından açabilirsin.';
    }

    final products = await ProductService().getProducts(workspaceId);
    final lots = await LotService().getLots(workspaceId);
    final names = {
      for (final p in products)
        if (!p.archived) p.id: p.name,
    };

    // Eski planları temizle, güncel stoğa göre yeniden kur.
    await _plugin.cancelAll();

    final now = tz.TZDateTime.now(tz.local);
    final today = DateTime.utc(now.year, now.month, now.day);
    final soon = <String>{};
    var id = 1;
    var planned = 0;

    for (final lot in lots) {
      final name = names[lot.productId];
      if (name == null || lot.quantity <= 0) continue;

      final expiry = lot.expiryDate.toLocal();
      final days = DateTime.utc(
        expiry.year,
        expiry.month,
        expiry.day,
      ).difference(today).inDays;
      if (days < 0) continue;
      if (days <= 3) soon.add(name);

      final when = tz.TZDateTime(
        tz.local,
        expiry.year,
        expiry.month,
        expiry.day - 1,
        9,
      );
      if (!when.isAfter(now)) continue;

      await _plugin.zonedSchedule(
        id: id++,
        title: 'Tarih yaklaşıyor',
        body: '$name için ${lot.dateType} tarihi yarın.',
        scheduledDate: when,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      planned++;
    }

    if (soon.isNotEmpty) {
      await _plugin.show(
        id: 0,
        title: 'Öncelikli tüket',
        body: 'Tarihi yaklaşan ürünler: ${soon.join(', ')}',
        notificationDetails: _details,
      );
    }

    return soon.isEmpty
        ? 'Yaklaşan tarih yok. $planned hatırlatma planlandı.'
        : '$planned hatırlatma planlandı.';
  }
}