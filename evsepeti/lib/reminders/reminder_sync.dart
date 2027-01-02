import 'reminder_plan.dart';

/// Telefonun bildirim servisi; testler sahtesini verir.
abstract interface class NotificationGateway {
  Future<Set<int>> pendingIds();
  Future<void> schedule(PlannedNotification notification);
  Future<void> cancel(int id);
}

/// iOS en çok 64 bekleyen bildirim tutar.
const maxScheduled = 60;

/// Cihazdaki bildirimleri [planned] ile aynı yapar. [previous] daha önce
/// kurulanlardır (kimlik → imza). Yeni durum ve varsa ilk kurma hatası döner.
Future<(Map<int, String>, Object?)> syncNotifications(
  NotificationGateway gateway, {
  required List<PlannedNotification> planned,
  required Map<int, String> previous,
  required DateTime now,
}) async {
  final upcoming = [
    for (final n in planned)
      if (!n.isPast(now)) n,
  ]..sort((a, b) => a.at.compareTo(b.at));
  final wanted = upcoming.take(maxScheduled).toList();
  // Vakti geçen tek seferlik iptal edilmez: yaklaşık alarm henüz çalmamış
  // ya da bildirim panelde duruyor olabilir.
  final keep = {
    for (final n in wanted) n.id,
    for (final n in planned)
      if (n.isPast(now)) n.id,
  };
  for (final id in previous.keys) {
    if (!keep.contains(id)) await gateway.cancel(id);
  }
  final pending = await gateway.pendingIds();
  final result = {
    for (final MapEntry(:key, :value) in previous.entries)
      if (keep.contains(key)) key: value,
  };
  Object? error;
  for (final n in wanted) {
    if (previous[n.id] == n.signature && pending.contains(n.id)) continue;
    try {
      await gateway.schedule(n);
      result[n.id] = n.signature;
    } catch (e) {
      // Eski kayıt kalır: sonraki eşitlemede yeniden denenir.
      error ??= e;
    }
  }
  return (result, error);
}
