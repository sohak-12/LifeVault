import 'package:flutter_test/flutter_test.dart';
import 'package:lifevault/models.dart';
import 'package:lifevault/vault.dart';
import 'package:cryptography/cryptography.dart';
import 'dart:convert';

void main() {
  test('entry round-trip and search', () {
    final x = Entry.create('Expense', page: 'laptop').copy(
        {'title': 'Laptop receipt', 'amount': 95000.0, 'tags': 'warranty'});
    final y = Entry.fromJson(x.toJson());
    expect(y.id, x.id);
    expect(y.amount, 95000);
    expect(y.matches('WARRANTY'), true);
    expect(y.page, 'laptop');
  });
  test('AES-GCM roundtrip and tamper detection', () async {
    final key = SecretKey(List<int>.generate(32, (i) => i));
    final raw = utf8.encode('private note');
    final enc = await seal(raw, key);
    expect(utf8.decode(await unseal(enc, key)), 'private note');
    enc[enc.length - 1] ^= 1;
    await expectLater(unseal(enc, key), throwsA(anything));
  });
}
