import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'models.dart';

final secure = FlutterSecureStorage();
final cipher = AesGcm.with256bits();
Uint8List randomBytes(int n) {
  final r = Random.secure();
  return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
}

Future<SecretKey> derive(String password, List<int> salt) =>
    Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 600000, bits: 256)
        .deriveKeyFromPassword(password: password, nonce: salt);
Future<Uint8List> seal(List<int> data, SecretKey key) async {
  final box = await cipher.encrypt(data, secretKey: key);
  return Uint8List.fromList(
      [...box.nonce, ...box.mac.bytes, ...box.cipherText]);
}

Future<Uint8List> unseal(List<int> data, SecretKey key) async {
  if (data.length < 28) throw const FormatException('Invalid ciphertext');
  return Uint8List.fromList(await cipher.decrypt(
      SecretBox(data.sublist(28),
          nonce: data.sublist(0, 12), mac: Mac(data.sublist(12, 28))),
      secretKey: key));
}

class Vault extends ChangeNotifier {
  final String scope;
  final SecretKey key;
  final bool cloud;
  final Directory? dir;
  Vault._(this.scope, this.key, this.cloud, this.dir);
  final Map<String, Entry> _entries = {};
  final Set<String> dirty = {};
  bool syncing = false;
  String status = '';
  bool get hasPending => dirty.isNotEmpty;
  List<Entry> get entries => _entries.values.where((e) => !e.deleted).toList()
    ..sort((a, b) => b.updated.compareTo(a.updated));
  bool isPrivate(Entry e) =>
      e.private || (e.page.isNotEmpty && (_entries[e.page]?.private ?? false));
  Entry? get(String id) => _entries[id]?.deleted == false ? _entries[id] : null;
  CollectionReference<Map<String, dynamic>> get remote =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(scope)
          .collection('entries');
  Reference blob(String id) =>
      FirebaseStorage.instance.ref('users/$scope/files/$id');
  File get state => File(p.join(dir!.path, 'vault.enc'));
  static Future<Directory> directory(String scope) async {
    final root = await getApplicationSupportDirectory();
    return Directory(p.join(root.path, 'vault_$scope'))
      ..createSync(recursive: true);
  }

  static Future<Vault> local() async {
    final prefs = kIsWeb ? await SharedPreferences.getInstance() : null;
    var raw = kIsWeb
        ? prefs!.getString('local_vault_key')
        : await secure.read(key: 'local_vault_key');
    if (raw == null) {
      raw = base64Encode(randomBytes(32));
      if (kIsWeb) {
        await prefs!.setString('local_vault_key', raw);
      } else {
        await secure.write(key: 'local_vault_key', value: raw);
      }
    }
    final v = Vault._('local', SecretKey(base64Decode(raw)), false,
        kIsWeb ? null : await directory('local'));
    await v.load();
    return v;
  }

  static Future<Vault> online(String uid, String passphrase) async {
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('meta')
        .doc('vault');
    final meta = await FirebaseFirestore.instance
        .runTransaction<Map<String, dynamic>>((tx) async {
      final doc = await tx.get(ref);
      if (doc.exists) return doc.data()!;
      final salt = randomBytes(32);
      final key = await derive(passphrase, salt);
      final data = {
        'salt': base64Encode(salt),
        'check': base64Encode(await seal(utf8.encode('LifeVault:v1:$uid'), key))
      };
      tx.set(ref, data);
      return data;
    });
    final key = await derive(passphrase, base64Decode(meta['salt'] as String));
    if (utf8.decode(await unseal(base64Decode(meta['check'] as String), key)) !=
        'LifeVault:v1:$uid') {
      throw StateError('Wrong vault passphrase');
    }
    final v = Vault._(uid, key, true, await directory(uid));
    await v.load();
    return v;
  }

  Future<void> load() async {
    final bytes = kIsWeb
        ? base64Decode((await SharedPreferences.getInstance())
                .getString('vault_${scope}_state') ??
            '')
        : await state.exists()
            ? await state.readAsBytes()
            : <int>[];
    if (bytes.isNotEmpty) {
      final j = jsonDecode(utf8.decode(await unseal(bytes, key)))
          as Map<String, dynamic>;
      for (final item in j['entries'] as List) {
        final e = Entry.fromJson(Map<String, dynamic>.from(item));
        _entries[e.id] = e;
      }
      dirty.addAll(List<String>.from(j['dirty'] ?? []));
    }
  }

  Future<void> _queue = Future.value();
  Future<void> persist() {
    final data = utf8.encode(jsonEncode({
      'entries': _entries.values.map((e) => e.toJson()).toList(),
      'dirty': dirty.toList()
    }));
    final job = _queue.catchError((Object _) {}).then((_) async {
      final bytes = await seal(data, key);
      if (kIsWeb) {
        await (await SharedPreferences.getInstance())
            .setString('vault_${scope}_state', base64Encode(bytes));
      } else {
        final temp = File('${state.path}.tmp');
        await temp.writeAsBytes(bytes, flush: true);
        await temp.rename(state.path);
      }
    });
    _queue = job;
    return job;
  }

  Future<void> save(Entry e) async {
    _entries[e.id] = e;
    if (cloud) dirty.add(e.id);
    await persist();
    notifyListeners();
  }

  Future<void> remove(Entry e) async {
    final targets = [e, ...entries.where((x) => x.page == e.id)];
    for (final x in targets) {
      _entries[x.id] = Entry(
          id: x.id,
          kind: x.kind,
          created: x.created,
          updated: DateTime.now().millisecondsSinceEpoch,
          deleted: true,
          file: x.file);
      if (cloud) {
        dirty.add(x.id);
      } else if (x.file.isNotEmpty && await encryptedFile(x.file).exists()) {
        await encryptedFile(x.file).delete();
      }
    }
    await persist();
    notifyListeners();
  }

  File encryptedFile(String id) => File(p.join(dir!.path, '$id.blob'));
  Future<String> attach(File source) async {
    if (await source.length() > 25 * 1024 * 1024) {
      throw StateError('Maximum attachment size is 25 MB.');
    }
    final id = uuid.v4();
    await encryptedFile(id)
        .writeAsBytes(await seal(await source.readAsBytes(), key), flush: true);
    return id;
  }

  Future<Uint8List> readFile(Entry e) async {
    if (e.file.isEmpty) throw StateError('No attachment');
    final f = encryptedFile(e.file);
    if (!await f.exists()) {
      if (!cloud) throw StateError('Attachment unavailable');
      final bytes = await blob(e.file).getData(26 * 1024 * 1024);
      if (bytes == null) throw StateError('Attachment unavailable');
      await f.writeAsBytes(bytes, flush: true);
    }
    return unseal(await f.readAsBytes(), key);
  }

  Future<void> sync() async {
    if (!cloud || syncing) return;
    syncing = true;
    status = 'Syncing…';
    notifyListeners();
    try {
      // Explicit sync: local dirty edits win over the version read at the beginning of this sync.
      final snapshot =
          await remote.get(const GetOptions(source: Source.server));
      for (final doc in snapshot.docs) {
        if (dirty.contains(doc.id)) continue;
        final data = doc.data();
        final e = Entry.fromJson(Map<String, dynamic>.from(jsonDecode(
            utf8.decode(
                await unseal(base64Decode(data['cipher'] as String), key)))));
        if (e.id != doc.id) throw StateError('Record ID mismatch');
        if (!dirty.contains(doc.id)) _entries[e.id] = e;
      }
      for (final id in dirty.toList()) {
        final e = _entries[id]!;
        if (!e.deleted &&
            e.file.isNotEmpty &&
            await encryptedFile(e.file).exists()) {
          await blob(e.file).putFile(encryptedFile(e.file),
              SettableMetadata(contentType: 'application/octet-stream'));
        }
        final encrypted =
            base64Encode(await seal(utf8.encode(jsonEncode(e.toJson())), key));
        if (encrypted.length > 850000) {
          throw StateError('Entry exceeds cloud size limit');
        }
        await remote.doc(id).set(
            {'cipher': encrypted, 'updatedAt': FieldValue.serverTimestamp()});
        if (e.deleted && e.file.isNotEmpty) {
          try {
            await blob(e.file).delete();
          } on FirebaseException catch (err) {
            if (err.code != 'object-not-found') rethrow;
          }
          final f = encryptedFile(e.file);
          if (await f.exists()) await f.delete();
        }
        // An edit made during upload remains queued.
        if (identical(_entries[id], e)) dirty.remove(id);
      }
      await persist();
      status = 'Synced • ${dirty.length} pending';
    } catch (e) {
      status = 'Sync failed: $e';
      await persist();
      rethrow;
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<File> exportEncrypted() async {
    final files = <String, String>{};
    for (final e in entries.where((e) => e.file.isNotEmpty)) {
      await readFile(e);
      files[e.file] = base64Encode(await encryptedFile(e.file).readAsBytes());
    }
    final data = jsonEncode({
      'format': 'lifevault-1',
      'scope': scope,
      'entries': entries.map((e) => e.toJson()).toList(),
      'files': files
    });
    final root = await getTemporaryDirectory();
    final f = File(p.join(root.path,
        'LifeVault-${DateTime.now().millisecondsSinceEpoch}.lvault'));
    await f.writeAsBytes(await seal(utf8.encode(data), key));
    return f;
  }

  Future<void> importEncrypted(File f) async {
    final j = jsonDecode(utf8.decode(await unseal(await f.readAsBytes(), key)))
        as Map<String, dynamic>;
    if (j['format'] != 'lifevault-1' || j['scope'] != scope) {
      throw StateError('Backup belongs to a different vault');
    }
    for (final e in (j['files'] as Map).entries) {
      if (!RegExp(r'^[0-9a-f-]{36}$').hasMatch(e.key as String)) {
        throw const FormatException('Invalid attachment ID');
      }
      await encryptedFile(e.key).writeAsBytes(base64Decode(e.value as String));
    }
    for (final item in j['entries'] as List) {
      final e = Entry.fromJson(Map<String, dynamic>.from(item));
      _entries[e.id] = e.copy({});
      if (cloud) dirty.add(e.id);
    }
    await persist();
    notifyListeners();
  }

  // Portable archives are encrypted with a separate user-chosen password.
  Future<File> exportPortable(String password) async {
    if (password.length < 12) throw ArgumentError('Use at least 12 characters');
    final snapshot = entries;
    final files = <String, String>{};
    for (final e in snapshot.where((e) => e.file.isNotEmpty)) {
      if (!files.containsKey(e.file)) {
        files[e.file] = base64Encode(await readFile(e));
      }
    }
    final salt = randomBytes(32);
    final backupKey = await derive(password, salt);
    final payload = utf8.encode(jsonEncode({
      'format': 'lifevault-portable-1',
      'entries': snapshot.map((e) => e.toJson()).toList(),
      'files': files
    }));
    final envelope = jsonEncode({
      'format': 'lifevault-portable-1',
      'salt': base64Encode(salt),
      'cipher': base64Encode(await seal(payload, backupKey))
    });
    if (utf8.encode(envelope).length > 200 * 1024 * 1024) {
      throw StateError('Archive exceeds the 200 MiB limit');
    }
    final root = await getTemporaryDirectory();
    final f = File(p.join(root.path,
        'LifeVault-${DateTime.now().millisecondsSinceEpoch}.lvportable'));
    await f.writeAsString(envelope, flush: true);
    return f;
  }

  Future<int> importPortable(File f, String password) async {
    if (syncing) throw StateError('Wait until sync finishes');
    if (await f.length() > 200 * 1024 * 1024) {
      throw StateError('Archive exceeds the 200 MiB import limit');
    }
    final env = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    if (env['format'] != 'lifevault-portable-1') {
      throw const FormatException('Unsupported backup');
    }
    final salt = base64Decode(env['salt'] as String);
    if (salt.length != 32) throw const FormatException('Invalid salt');
    final backupKey = await derive(password, salt);
    final j = jsonDecode(utf8.decode(
            await unseal(base64Decode(env['cipher'] as String), backupKey)))
        as Map<String, dynamic>;
    if (j['format'] != 'lifevault-portable-1') {
      throw const FormatException('Invalid backup');
    }
    final source = (j['entries'] as List)
        .map((x) => Entry.fromJson(Map<String, dynamic>.from(x)))
        .where((e) => !e.deleted)
        .toList();
    final ids = <String, String>{for (final e in source) e.id: uuid.v4()};
    if (ids.length != source.length) {
      throw const FormatException('Duplicate record IDs');
    }
    final files = Map<String, dynamic>.from(j['files'] as Map);
    final mapped = <String, String>{};
    final prepared = <Entry>[];
    try {
      for (final e in source) {
        if (e.file.isNotEmpty && !mapped.containsKey(e.file)) {
          final raw = base64Decode(files[e.file] as String);
          if (raw.length > 25 * 1024 * 1024) {
            throw const FormatException('Attachment exceeds limit');
          }
          final id = uuid.v4();
          mapped[e.file] = id;
          await encryptedFile(id)
              .writeAsBytes(await seal(raw, key), flush: true);
        }
        prepared.add(e.copy({
          'id': ids[e.id],
          'page': ids[e.page] ?? '',
          'linked': ids[e.linked] ?? '',
          'file': mapped[e.file] ?? ''
        }));
      }
      for (final e in prepared) {
        _entries[e.id] = e;
        if (cloud) dirty.add(e.id);
      }
      await persist();
    } catch (_) {
      for (final e in prepared) {
        _entries.remove(e.id);
        dirty.remove(e.id);
      }
      for (final id in mapped.values) {
        final file = encryptedFile(id);
        if (await file.exists()) await file.delete();
      }
      rethrow;
    }
    notifyListeners();
    return prepared.length;
  }

  Future<void> eraseAll() async {
    if (cloud) {
      if (syncing) throw StateError('Wait for sync to finish');
      final docs = await remote.get(const GetOptions(source: Source.server));
      for (final d in docs.docs) {
        await d.reference.delete();
      }
      final objects =
          await FirebaseStorage.instance.ref('users/$scope/files').listAll();
      for (final r in objects.items) {
        await r.delete();
      }
    }
    _entries.clear();
    dirty.clear();
    await _queue.catchError((Object _) {});
    if (kIsWeb) {
      await (await SharedPreferences.getInstance())
          .remove('vault_${scope}_state');
    } else {
      if (await dir!.exists()) await dir!.delete(recursive: true);
      await dir!.create(recursive: true);
    }
    notifyListeners();
  }
}
