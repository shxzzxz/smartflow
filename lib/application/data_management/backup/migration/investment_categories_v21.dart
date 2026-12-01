/// Fixed wire identities shared by the initial seed and the v20 backup upgrade.
List<Map<String, Object?>> investmentCategoriesV21(
  List<Map<String, Object?>> existing,
) {
  final rows = [for (final row in existing) Map<String, Object?>.of(row)];
  String add(String key, String name, String type, String? parent, int order) {
    final fixed = rows.where((r) => r['systemKey'] == key).firstOrNull;
    if (fixed != null) return fixed['id'] as String;
    final old = key == 'investmentIncome'
        ? rows
              .where(
                (r) =>
                    r['accountType'] == 'income' &&
                    r['name'] == name &&
                    r['source'] == 'builtin' &&
                    r['parentId'] == null &&
                    r['systemKey'] == null,
              )
              .firstOrNull
        : null;
    if (old != null) {
      old['systemKey'] = key;
      return old['id'] as String;
    }
    final id = 'builtin-investment-$key';
    rows.add({
      'id': id,
      'name': name,
      'accountType': type,
      'accountSubtype': null,
      'accountProfileKey': null,
      'parentId': parent,
      'balanceMinor': 0,
      'iconKey': 'builtin:category:rounded-line:funds-line',
      'note': null,
      'sortOrder': order,
      'isHidden': false,
      'archivedAt': null,
      'systemKey': key,
      'source': 'builtin',
      'version': 0,
      'createdAt': 0,
      'updatedAt': 0,
    });
    return id;
  }

  final income = add('investmentIncome', '投资收益', 'income', null, 30);
  add('capitalGain', '资本利得', 'income', income, 10);
  add('distributionIncome', '分红派息', 'income', income, 20);
  add('investmentInterest', '利息收益', 'income', income, 30);
  final expense = add('investmentExpense', '投资理财', 'expense', null, 110);
  add('capitalLoss', '资本损失', 'expense', expense, 10);
  add('investmentCost', '投资费用', 'expense', expense, 20);
  return rows;
}
