import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_expenses/views/widgets/category_icon.dart';

void main() {
  test('the icon comes from a word in the name', () {
    for (final (name, icon) in [
      ('Listrik', Icons.bolt),
      ('  LISTRIK rumah ', Icons.bolt),
      ('ShopeeFood', Icons.restaurant),
      ('Transfer Bank', Icons.account_balance_outlined),
      ('Transfer BCA', Icons.account_balance_outlined),
      ('Transfer', Icons.swap_horiz),
      ('Pinjam CC', Icons.credit_card),
      ('Pay back', Icons.handshake_outlined),
      ('Beli barang', Icons.shopping_bag_outlined),
      // The narrow meaning first.
      ('Rumah sakit', Icons.medical_services_outlined),
      ('Rumah', Icons.home_outlined),
    ]) {
      expect(categoryIconFor(name), icon, reason: name);
    }
  });

  test('a part of another word gives no icon', () {
    // "car" in Oscar, "air" in Fairuz, "les" in Wales.
    for (final name in ['Oscar', 'Fairuz', 'Wales', 'Budi', '日本', '']) {
      expect(categoryIconFor(name), isNull, reason: name);
    }
  });
}
