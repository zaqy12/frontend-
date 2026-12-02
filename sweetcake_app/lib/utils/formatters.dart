import 'package:intl/intl.dart';

final NumberFormat _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

/// 185000 -> "Rp185.000"
String formatRupiah(num value) => _rupiah.format(value).replaceAll('Rp', 'Rp ');

/// Format tanpa spasi setelah Rp, untuk label yang sempit.
String formatRupiahCompact(num value) => _rupiah.format(value);

final DateFormat _dateTime = DateFormat('d MMM yyyy, HH:mm', 'id_ID');
final DateFormat _dateOnly = DateFormat('d MMM yyyy', 'id_ID');

String formatDateTime(DateTime? value) => value == null ? '-' : _dateTime.format(value.toLocal());

String formatDate(DateTime? value) => value == null ? '-' : _dateOnly.format(value.toLocal());

/// Label ramah untuk status pesanan.
String orderStatusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'Menunggu';
    case 'paid':
      return 'Dibayar';
    case 'processing':
      return 'Diproses';
    case 'shipped':
      return 'Dikirim';
    case 'completed':
      return 'Selesai';
    case 'cancelled':
      return 'Dibatalkan';
    default:
      return status;
  }
}

/// 12 -> "12 pcs", 0 -> "Habis"
String stockLabel(int stock) {
  if (stock <= 0) return 'Stok habis';
  if (stock <= 5) return 'Sisa $stock';
  return 'Stok $stock';
}
