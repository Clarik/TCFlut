import 'package:material_ui/material_ui.dart';

import '../../models/category.dart';

/// The icons and the words, English and Indonesian, that give them. The
/// first line with a word in the category's name wins, so the narrow ones
/// stand above the wide ones: "Rumah sakit" is a hospital, not a house.
const _icons = <(IconData, List<String>)>[
  (
    Icons.medical_services_outlined,
    [
      'rumah sakit', 'dokter', 'doctor', 'hospital', 'klinik', 'clinic', //
      'kesehatan', 'health', 'medical', 'dentist', 'gigi',
    ],
  ),
  (Icons.medication_outlined, ['obat', 'medicine', 'apotek', 'pharmacy']),
  (Icons.credit_card, ['cc', 'kartu kredit', 'credit card', 'credit']),
  (Icons.bolt, ['listrik', 'electricity', 'electric', 'pln', 'token']),
  (Icons.water_drop_outlined, ['air', 'pdam', 'water']),
  (Icons.wifi, ['internet', 'wifi', 'indihome']),
  (Icons.phone_android, ['pulsa', 'phone', 'telepon', 'hp', 'kuota']),
  (
    Icons.restaurant,
    [
      'makan', 'makanan', 'food', 'shopeefood', 'gofood', 'grabfood', //
      'restaurant', 'restoran', 'lunch', 'dinner', 'breakfast', 'jajan',
    ],
  ),
  (Icons.local_cafe_outlined, ['kopi', 'coffee', 'cafe', 'kafe', 'minum']),
  (Icons.payments_outlined, ['gaji', 'salary', 'income', 'bonus', 'thr']),
  (Icons.local_gas_station_outlined, ['bensin', 'fuel', 'petrol', 'gasoline']),
  (Icons.flight, ['liburan', 'holiday', 'travel', 'trip', 'pesawat', 'hotel']),
  (
    Icons.directions_car_outlined,
    [
      'kendaraan', 'mobil', 'motor', 'bengkel', 'parkir', 'parking', 'car', //
      'vehicle', 'transport', 'transportasi', 'taxi', 'taksi', 'ojek', 'tol',
    ],
  ),
  (
    Icons.shopping_cart_outlined,
    [
      'belanja', 'groceries', 'grocery', 'pasar', 'supermarket', 'sembako', //
    ],
  ),
  (Icons.checkroom, ['baju', 'pakaian', 'clothes', 'clothing', 'sepatu']),
  (
    Icons.school_outlined,
    [
      'sekolah', 'school', 'kuliah', 'kursus', 'les', 'buku', 'book', //
      'books', 'education', 'pendidikan',
    ],
  ),
  (Icons.card_giftcard, ['hadiah', 'kado', 'gift', 'gifts', 'angpao']),
  (
    Icons.volunteer_activism_outlined,
    [
      'donasi', 'donation', 'sedekah', 'zakat', 'charity', //
    ],
  ),
  (
    Icons.sports_esports_outlined,
    [
      'game', 'games', 'hiburan', 'entertainment', 'film', 'movie', //
    ],
  ),
  (Icons.fitness_center, ['olahraga', 'sport', 'sports', 'gym']),
  (Icons.pets, ['hewan', 'kucing', 'anjing', 'pet', 'pets']),
  (Icons.shield_outlined, ['asuransi', 'insurance', 'bpjs']),
  (Icons.percent, ['pajak', 'tax', 'taxes']),
  (Icons.receipt_long_outlined, ['tagihan', 'bill', 'bills', 'cicilan']),
  (Icons.savings_outlined, ['tabungan', 'saving', 'savings', 'investasi']),
  (Icons.home_outlined, ['rumah', 'house', 'home', 'kos', 'sewa', 'rent']),
  (Icons.account_balance_wallet_outlined, ['saldo', 'balance']),
  (Icons.local_atm, ['cash', 'tunai', 'tarik', 'atm']),
  (
    Icons.account_balance_outlined,
    [
      'bank', 'bca', 'bni', 'bri', 'mandiri', 'dbs', 'uob', 'permata', //
    ],
  ),
  (Icons.swap_horiz, ['transfer', 'tf']),
  (
    Icons.handshake_outlined,
    [
      'pinjam', 'pinjaman', 'loan', 'utang', 'hutang', 'pay back', 'bayar', //
    ],
  ),
  (
    Icons.shopping_bag_outlined,
    [
      'beli', 'buy', 'barang', 'shopping', 'online', 'shopee', 'tokopedia', //
    ],
  ),
];

/// The icon for a category name, by the words in it. Null when no word is
/// known, such as a person's name.
IconData? categoryIconFor(String name) {
  final key = categoryKey(name);
  final words = key.split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)).toSet();
  for (final (icon, known) in _icons) {
    if (known.any(
      (k) => k.contains(' ') ? key.contains(k) : words.contains(k),
    )) {
      return icon;
    }
  }
  return null;
}

/// The sign of a category: its icon, or the first letter of a name with no
/// known word. Screen readers skip it: the name is always next to it.
class CategorySign extends StatelessWidget {
  const CategorySign(
    this.group,
    this.name, {
    super.key,
    this.size = 20,
    this.color,
  });

  const CategorySign.named(String this.name, {super.key, this.size = 20})
    : group = CategoryGroup.named,
      color = null;

  final CategoryGroup group;

  /// Set only for [CategoryGroup.named].
  final String? name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    final trimmed = name?.trim() ?? '';
    final icon = switch (group) {
      CategoryGroup.none => Icons.label_off_outlined,
      CategoryGroup.deleted => Icons.delete_outline,
      CategoryGroup.named =>
        trimmed.isEmpty ? Icons.label_outline : categoryIconFor(trimmed),
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: icon != null
            ? Icon(icon, size: size, color: tone)
            : Center(
                child: Text(
                  trimmed.characters.first.toUpperCase(),
                  // As big as the icons: it does not grow with the text size.
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: size * 0.8,
                    height: 1,
                    fontWeight: FontWeight.w500,
                    color: tone,
                  ),
                ),
              ),
      ),
    );
  }
}

/// A [CategorySign] in a quiet round circle, 32 wide, for lists.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.group, this.name, {super.key});

  final CategoryGroup group;
  final String? name;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 16,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: CategorySign(group, name, size: 18),
  );
}
