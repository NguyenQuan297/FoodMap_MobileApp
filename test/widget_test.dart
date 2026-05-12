import 'package:flutter_test/flutter_test.dart';

import 'package:foodmap_app/app_theme.dart';

void main() {
  test('AppTheme exposes 8 categories', () {
    expect(AppTheme.categories.length, 8);
    expect(AppTheme.categoryByKey('cafe').label, 'Coffee');
    expect(AppTheme.categoryByKey('unknown_key').key, 'other');
  });
}
