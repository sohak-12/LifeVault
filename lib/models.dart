import 'package:uuid/uuid.dart';

const uuid = Uuid();
const kinds = [
  'Note',
  'Photo',
  'Document',
  'Video',
  'Audio',
  'Link',
  'Checklist',
  'Table',
  'Expense',
  'Income',
  'Payment',
  'Subscription',
  'Budget',
  'Money owed',
  'Money lent',
  'Task',
  'Reminder',
  'Expiration',
  'Date',
  'Location',
  'Card',
  'Memory'
];
const financeKinds = [
  'Expense',
  'Income',
  'Payment',
  'Subscription',
  'Budget',
  'Money owed',
  'Money lent'
];
const dueKinds = ['Task', 'Reminder', 'Expiration', 'Subscription'];
const mediaKinds = ['Photo', 'Document', 'Video', 'Audio'];

class Entry {
  final String id,
      kind,
      page,
      title,
      body,
      tags,
      file,
      filename,
      linked,
      currency;
  final double amount;
  final int created, updated, due;
  final bool favorite, private, done, deleted;
  const Entry(
      {required this.id,
      required this.kind,
      this.page = '',
      this.title = '',
      this.body = '',
      this.tags = '',
      this.file = '',
      this.filename = '',
      this.linked = '',
      this.currency = 'PKR',
      this.amount = 0,
      required this.created,
      required this.updated,
      this.due = 0,
      this.favorite = false,
      this.private = false,
      this.done = false,
      this.deleted = false});
  factory Entry.create(String kind, {String page = ''}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return Entry(
        id: uuid.v4(), kind: kind, page: page, created: now, updated: now);
  }
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
      id: j['id'] as String,
      kind: j['kind'] as String,
      page: j['page'] ?? '',
      title: j['title'] ?? '',
      body: j['body'] ?? '',
      tags: j['tags'] ?? '',
      file: j['file'] ?? '',
      filename: j['filename'] ?? '',
      linked: j['linked'] ?? '',
      currency: j['currency'] ?? 'PKR',
      amount: (j['amount'] as num? ?? 0).toDouble(),
      created: j['created'] as int,
      updated: j['updated'] as int,
      due: j['due'] ?? 0,
      favorite: j['favorite'] ?? false,
      private: j['private'] ?? false,
      done: j['done'] ?? false,
      deleted: j['deleted'] ?? false);
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'page': page,
        'title': title,
        'body': body,
        'tags': tags,
        'file': file,
        'filename': filename,
        'linked': linked,
        'currency': currency,
        'amount': amount,
        'created': created,
        'updated': updated,
        'due': due,
        'favorite': favorite,
        'private': private,
        'done': done,
        'deleted': deleted
      };
  Entry copy(Map<String, dynamic> changes) => Entry.fromJson({
        ...toJson(),
        ...changes,
        'updated': DateTime.now().millisecondsSinceEpoch
      });
  bool matches(String q) =>
      '$title $kind $body $tags $filename $amount $currency'
          .toLowerCase()
          .contains(q.toLowerCase());
}
