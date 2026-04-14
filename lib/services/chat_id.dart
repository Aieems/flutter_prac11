String chatIdFor(String uid1, String uid2) {
  final a = uid1.compareTo(uid2) <= 0 ? uid1 : uid2;
  final b = uid1.compareTo(uid2) <= 0 ? uid2 : uid1;
  return '${a}_$b';
}

