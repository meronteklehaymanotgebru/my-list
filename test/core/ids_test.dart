import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/ids.dart';

void main() {
  group('newId', () {
    final uuidV4 = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );

    test('looks like a version 4 UUID', () {
      for (var i = 0; i < 200; i++) {
        expect(newId(), matches(uuidV4));
      }
    });

    test('is different every time', () {
      final ids = {for (var i = 0; i < 2000; i++) newId()};
      expect(ids, hasLength(2000));
    });
  });
}
