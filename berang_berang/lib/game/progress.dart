import 'package:shared_preferences/shared_preferences.dart';

class ShopItem {
  const ShopItem(this.id, this.name, this.info, this.price);
  final String id, name, info;
  final int price;
}

const shopItems = [
  ShopItem('ban', 'Ban renang', 'Hiasan ban merah putih', 60),
  ShopItem('topi', 'Topi jerami', 'Hiasan kepala', 100),
  ShopItem('magnet', 'Magnet tetesan', 'Menarik tetesan dan koin', 220),
  ShopItem('nyawa', 'Nyawa tambahan', 'Mulai dengan 4 nyawa', 300),
];

/// Kemajuan pemain yang disimpan di HP.
class Progress {
  static SharedPreferences? _p;
  static Future<void> init() async => _p = await SharedPreferences.getInstance();

  static int get coins => _p?.getInt('coins') ?? 0;
  static int stars(int level) => _p?.getInt('star$level') ?? 0;
  static int best(int level) => _p?.getInt('best$level') ?? 0;
  static bool unlocked(int level) => level == 0 || stars(level - 1) > 0;
  static bool owns(String id) => _p?.getBool('own_$id') ?? false;
  static bool get sound => _p?.getBool('sound') ?? true;
  static Future<void> setSound(bool v) async => _p?.setBool('sound', v);

  /// Mengembalikan true bila skor level ini rekor baru.
  static bool finish(int level, int starCount, int score, int reward) {
    final p = _p;
    if (p == null) return false;
    p.setInt('coins', coins + reward);
    if (starCount > stars(level)) p.setInt('star$level', starCount);
    if (score <= best(level)) return false;
    p.setInt('best$level', score);
    return true;
  }

  static bool buy(ShopItem it) {
    final p = _p;
    if (p == null || owns(it.id) || coins < it.price) return false;
    p.setInt('coins', coins - it.price);
    p.setBool('own_${it.id}', true);
    return true;
  }
}
