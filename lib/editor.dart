import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';
import 'vault.dart';
import 'notifications.dart';
import 'main.dart' show glyph, date, message, accent;

class EntryEditor extends StatefulWidget {
  final Vault vault;
  final Entry entry;
  const EntryEditor({super.key, required this.vault, required this.entry});
  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<EntryEditor> {
  late final TextEditingController title, body, tags, amount, currency;
  late String page, linked, file, filename;
  late bool favorite, private, done;
  late int due;
  bool busy = false;
  Uint8List? preview;
  Entry get e => widget.entry;
  Vault get v => widget.vault;
  String get kind => e.kind;
  bool get isNew => v.get(e.id) == null;
  @override
  void initState() {
    super.initState();
    title = TextEditingController(text: e.title);
    body = TextEditingController(text: e.body);
    tags = TextEditingController(text: e.tags);
    amount =
        TextEditingController(text: e.amount == 0 ? '' : e.amount.toString());
    currency = TextEditingController(text: e.currency);
    page = e.page;
    linked = e.linked;
    file = e.file;
    filename = e.filename;
    favorite = e.favorite;
    private = e.private;
    done = e.done;
    due = e.due;
    if (kind == 'Photo' && file.isNotEmpty) loadPreview();
  }

  @override
  void dispose() {
    for (final c in [title, body, tags, amount, currency]) {
      c.dispose();
    }
    super.dispose();
  }

  Entry get draft => e.copy({
        'title': title.text.trim(),
        'body': body.text,
        'tags': tags.text.trim(),
        'amount': double.tryParse(amount.text) ?? 0,
        'currency': currency.text.trim().toUpperCase(),
        'page': page,
        'linked': linked,
        'file': file,
        'filename': filename,
        'favorite': favorite,
        'private': private,
        'done': done,
        'due': due
      });
  Future<void> work(Future<void> Function() f) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await f();
    } catch (err) {
      if (mounted) message(context, err);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> loadPreview() async {
    try {
      final bytes = await v.readFile(draft);
      if (mounted) setState(() => preview = bytes);
    } catch (_) {}
  }

  Future<void> select(File f, {String? name}) async {
    final id = await v.attach(f);
    if (!mounted) return;
    setState(() {
      file = id;
      filename = name ?? p.basename(f.path);
    });
    if (title.text.trim().isEmpty) {
      title.text = p.basenameWithoutExtension(filename);
    }
    if (kind == 'Photo') await loadPreview();
  }

  Future<void> pickFile() async {
    final result = await FilePicker.platform.pickFiles(
        type: kind == 'Audio'
            ? FileType.audio
            : kind == 'Video'
                ? FileType.video
                : kind == 'Photo'
                    ? FileType.image
                    : FileType.any);
    if (result?.files.single.path != null) {
      await select(File(result!.files.single.path!),
          name: result.files.single.name);
    }
  }

  Future<void> camera(ImageSource source) async {
    final image =
        await ImagePicker().pickImage(source: source, imageQuality: 90);
    if (image != null) await select(File(image.path), name: image.name);
  }

  Future<void> video() async {
    final x = await ImagePicker().pickVideo(
        source: ImageSource.camera, maxDuration: const Duration(minutes: 2));
    if (x != null) await select(File(x.path), name: x.name);
  }

  Future<void> record() async {
    final result = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const RecordDialog());
    if (result != null) {
      final f = File(result);
      try {
        await select(f,
            name: 'Voice-${DateTime.now().millisecondsSinceEpoch}.m4a');
      } finally {
        if (await f.exists()) await f.delete();
      }
    }
  }

  Future<void> ocr() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.camera, imageQuality: 95);
    if (x == null) return;
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result =
          await recognizer.processImage(InputImage.fromFilePath(x.path));
      if (!mounted) return;
      body.text =
          [body.text, result.text].where((s) => s.isNotEmpty).join('\n');
      if (kind == 'Document' || kind == 'Photo') {
        await select(File(x.path), name: x.name);
      }
      if (!mounted) return;
      message(
          context,
          result.text.isEmpty
              ? 'No text found.'
              : 'Text extracted. Review it before saving.');
    } finally {
      await recognizer.close();
    }
  }

  Future<void> scan() async {
    final result = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const ScanScreen()));
    if (result != null && mounted) {
      body.text = result;
    }
  }

  Future<void> openAttachment() async {
    final bytes = await v.readFile(draft);
    final root = await getTemporaryDirectory();
    final temp = Directory(p.join(root.path, 'lifevault_preview'));
    await temp.create(recursive: true);
    final f = File(p.join(temp.path, '${uuid.v4()}_${p.basename(filename)}'));
    await f.writeAsBytes(bytes, flush: true);
    final result = await OpenFilex.open(f.path);
    if (mounted) message(context, result.message);
  }

  Future<void> pickDue() async {
    final now = DateTime.now();
    final start = due == 0 ? now : DateTime.fromMillisecondsSinceEpoch(due);
    final d = await showDatePicker(
        context: context,
        initialDate: start,
        firstDate: DateTime(1900),
        lastDate: DateTime(2100));
    if (d == null || !mounted) return;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(start));
    if (t != null && mounted) {
      setState(() => due = DateTime(d.year, d.month, d.day, t.hour, t.minute)
          .millisecondsSinceEpoch);
    }
  }

  Future<void> save() async {
    if (title.text.trim().isEmpty) {
      message(context, 'Enter a title.');
      return;
    }
    if (financeKinds.contains(kind) &&
        (double.tryParse(amount.text) == null ||
            !(double.tryParse(amount.text)!).isFinite ||
            double.parse(amount.text) < 0 ||
            currency.text.trim().isEmpty)) {
      message(context, 'Enter a nonnegative amount and currency.');
      return;
    }
    if (private && (await secure.read(key: 'pin_${v.scope}') ?? '').isEmpty) {
      if (mounted) {
        message(
            context, 'Set a PIN in Settings before creating private items.');
      }
      return;
    }
    if (kind == 'Card' &&
        RegExp(r'(?:\d[ -]?){12,}')
            .hasMatch('${title.text} ${body.text} ${tags.text}')) {
      if (mounted) {
        message(context,
            'Do not store full payment-card numbers. Use last four digits only.');
      }
      return;
    }
    final value = draft;
    await v.save(value);
    try {
      await schedule(value);
    } catch (err) {
      if (mounted) message(context, 'Saved, but notification failed: $err');
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> delete() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Delete this item?'),
                content: Text(kind == 'Page'
                    ? 'This also removes the content blocks in this page.'
                    : 'This item will be removed from your vault.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Delete'))
                ]));
    if (yes == true) {
      final children = v.entries.where((x) => x.page == e.id).toList();
      await v.remove(e);
      for (final x in [e, ...children]) {
        try {
          await schedule(x.copy({'deleted': true}));
        } catch (_) {}
      }
      if (mounted) Navigator.pop(context);
    }
  }

  String get hint => switch (kind) {
        'Link' => 'https://example.com',
        'Checklist' => 'One task per line. Use [x] for completed items.',
        'Table' => 'Comma-separated columns, one row per line.',
        'Card' =>
          'Membership / loyalty barcode value, or payment card last four digits only. Never save PIN or CVV.',
        'Location' => 'Address or coordinates',
        'Memory' => 'What happened? Who was there?',
        'Date' => 'What is this date for?',
        _ => 'Write something here…'
      };
  Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 8),
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700)));
  @override
  Widget build(BuildContext c) {
    final pages = v.entries
        .where((x) =>
            x.kind == 'Page' &&
            x.id != e.id &&
            (!x.private || x.id == page || x.id == linked))
        .toList();
    final lines =
        body.text.split('\n').where((x) => x.trim().isNotEmpty).toList();
    return Scaffold(
        appBar:
            AppBar(title: Text(isNew ? 'New $kind' : 'Edit $kind'), actions: [
          if (!isNew)
            IconButton(
                tooltip: 'Delete',
                onPressed: busy ? null : () => work(delete),
                icon: const Icon(Icons.delete_outline)),
          TextButton(
              onPressed: busy ? null : () => work(save),
              child: const Text('Save',
                  style: TextStyle(fontWeight: FontWeight.bold)))
        ]),
        body: SafeArea(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                children: [
              if (busy) const LinearProgressIndicator(),
              Row(children: [
                CircleAvatar(
                    radius: 24,
                    backgroundColor: Theme.of(c).colorScheme.primaryContainer,
                    child: Icon(glyph(kind), size: 26)),
                const SizedBox(width: 12),
                Text(kind, style: Theme.of(c).textTheme.titleLarge)
              ]),
              const SizedBox(height: 20),
              TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Title'),
                  maxLength: 140),
              label(kind == 'Card' ? 'Card details' : 'Details'),
              if (kind == 'Card')
                Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                        color: accent, borderRadius: BorderRadius.circular(20)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.credit_card, color: Colors.white),
                          const SizedBox(height: 20),
                          Text(title.text.isEmpty ? 'Your card' : title.text,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600)),
                          const Text('LIFEVAULT',
                              style: TextStyle(
                                  color: Colors.white70, letterSpacing: 2))
                        ])),
              const SizedBox(height: 8),
              TextField(
                  controller: body,
                  onChanged: (_) => setState(() {}),
                  minLines: kind == 'Link' ? 1 : 4,
                  maxLines: 12,
                  maxLength: 20000,
                  decoration: InputDecoration(hintText: hint)),
              if (kind == 'Checklist' && lines.isNotEmpty) ...[
                label('Checklist preview'),
                for (final line in lines)
                  CheckboxListTile(
                      value: line.startsWith('[x] '),
                      title: Text(line.replaceFirst(RegExp(r'^\[[ x]\] '), '')),
                      onChanged: (value) {
                        final i = body.text.split('\n').indexOf(line);
                        final all = body.text.split('\n');
                        all[i] =
                            '${value == true ? '[x]' : '[ ]'} ${line.replaceFirst(RegExp(r'^\[[ x]\] '), '')}';
                        setState(() => body.text = all.join('\n'));
                      })
              ],
              if (kind == 'Table' && lines.isNotEmpty) ...[
                label('Table preview'),
                SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                        columns: List.generate(
                            lines.first.split(',').length,
                            (i) => DataColumn(
                                label: Text(lines.first.split(',')[i]))),
                        rows: lines.skip(1).map((line) {
                          final cells = line.split(',');
                          return DataRow(
                              cells: List.generate(
                                  lines.first.split(',').length,
                                  (i) => DataCell(
                                      Text(i < cells.length ? cells[i] : ''))));
                        }).toList()))
              ],
              if (kind == 'Card') ...[
                Wrap(spacing: 8, children: [
                  OutlinedButton.icon(
                      onPressed: busy ? null : () => work(scan),
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan membership code')),
                  OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => showDialog<void>(
                              context: c,
                              builder: (_) => AlertDialog(
                                      title: const Text('Saved QR code'),
                                      content: SizedBox(
                                          width: 220,
                                          height: 220,
                                          child: QrImageView(
                                              data: body.text.isEmpty
                                                  ? 'LifeVault'
                                                  : body.text,
                                              backgroundColor: Colors.white)),
                                      actions: [
                                        TextButton(
                                            onPressed: () => Navigator.pop(c),
                                            child: const Text('Close'))
                                      ])),
                      icon: const Icon(Icons.qr_code),
                      label: const Text('Show QR'))
                ])
              ],
              if (kind == 'Link' || kind == 'Location')
                OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => work(() async {
                              final uri = kind == 'Location'
                                  ? Uri.https('www.google.com', '/maps/search/',
                                      {'api': '1', 'query': body.text})
                                  : Uri.tryParse(body.text.trim());
                              if (uri == null ||
                                  !['http', 'https'].contains(uri.scheme)) {
                                throw StateError(
                                    'Enter a valid URL or location');
                              }
                              if (!await launchUrl(uri,
                                  mode: LaunchMode.externalApplication)) {
                                throw StateError('Could not open link');
                              }
                            }),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(kind == 'Location' ? 'Open map' : 'Open link')),
              if (financeKinds.contains(kind)) ...[
                label('Amount'),
                Row(children: [
                  Expanded(
                      flex: 2,
                      child: TextField(
                          controller: amount,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration:
                              const InputDecoration(labelText: 'Amount'))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: TextField(
                          controller: currency,
                          maxLength: 5,
                          decoration: const InputDecoration(
                              labelText: 'Currency', counterText: '')))
                ])
              ],
              if (dueKinds.contains(kind) ||
                  kind == 'Date' ||
                  kind == 'Memory') ...[
                label(kind == 'Memory' ? 'Memory date' : 'Date & time'),
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today),
                    title: Text(due == 0 ? 'Choose date' : date(due)),
                    onTap: busy ? null : pickDue,
                    trailing: due == 0
                        ? null
                        : IconButton(
                            onPressed: () => setState(() => due = 0),
                            icon: const Icon(Icons.clear))),
                if (dueKinds.contains(kind))
                  CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Completed'),
                      value: done,
                      onChanged: (b) => setState(() => done = b ?? false))
              ],
              if (kind != 'Card') ...[
                label('Attachment'),
                if (preview != null)
                  ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(preview!,
                          height: 200, fit: BoxFit.cover)),
                if (file.isNotEmpty)
                  Card(
                      child: ListTile(
                          leading: const Icon(Icons.attach_file),
                          title: Text(filename,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: busy ? null : () => work(openAttachment),
                          trailing: IconButton(
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                        file = '';
                                        filename = '';
                                        preview = null;
                                      }),
                              icon: const Icon(Icons.close)))),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(
                      onPressed: busy ? null : () => work(pickFile),
                      icon: const Icon(Icons.attach_file),
                      label: const Text('Choose file')),
                  if (kind == 'Photo' ||
                      kind == 'Document' ||
                      kind == 'Memory') ...[
                    OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => work(() => camera(ImageSource.camera)),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Camera')),
                    OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => work(() => camera(ImageSource.gallery)),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'))
                  ],
                  if (kind == 'Video')
                    OutlinedButton.icon(
                        onPressed: busy ? null : () => work(video),
                        icon: const Icon(Icons.videocam_outlined),
                        label: const Text('Record video')),
                  if (kind == 'Audio')
                    OutlinedButton.icon(
                        onPressed: busy ? null : () => work(record),
                        icon: const Icon(Icons.mic_none),
                        label: const Text('Record voice')),
                  if (['Document', 'Photo', 'Note'].contains(kind))
                    OutlinedButton.icon(
                        onPressed: busy ? null : () => work(ocr),
                        icon: const Icon(Icons.document_scanner_outlined),
                        label: const Text('Scan text (OCR)'))
                ])
              ],
              label('Organize'),
              TextField(
                  controller: tags,
                  decoration: const InputDecoration(
                      labelText: 'Tags', hintText: 'study, travel, receipts')),
              const SizedBox(height: 12),
              if (kind != 'Page')
                DropdownButtonFormField<String>(
                    initialValue: pages.any((x) => x.id == page) ? page : '',
                    decoration:
                        const InputDecoration(labelText: 'Belongs to page'),
                    items: [
                      const DropdownMenuItem(
                          value: '', child: Text('Inbox / no page')),
                      for (final x in pages)
                        DropdownMenuItem(
                            value: x.id,
                            child: Text(x.title.isEmpty ? 'Untitled' : x.title,
                                overflow: TextOverflow.ellipsis))
                    ],
                    onChanged: (s) => setState(() => page = s ?? ''),
                    isExpanded: true),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                  initialValue: pages.any((x) => x.id == linked) ? linked : '',
                  decoration:
                      const InputDecoration(labelText: 'Connect another page'),
                  items: [
                    const DropdownMenuItem(
                        value: '', child: Text('No connection')),
                    for (final x in pages)
                      DropdownMenuItem(
                          value: x.id,
                          child: Text(x.title.isEmpty ? 'Untitled' : x.title,
                              overflow: TextOverflow.ellipsis))
                  ],
                  onChanged: (s) => setState(() => linked = s ?? ''),
                  isExpanded: true),
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Favorite'),
                  value: favorite,
                  onChanged: (b) => setState(() => favorite = b)),
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Private item'),
                  subtitle: const Text('Hidden from ordinary lists and search'),
                  value: private,
                  onChanged: (b) => setState(() => private = b)),
              const SizedBox(height: 16),
              FilledButton.icon(
                  onPressed: busy ? null : () => work(save),
                  icon: const Icon(Icons.check),
                  label: const Text('Save to LifeVault'))
            ])));
  }
}

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool done = false;
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: const Text('Scan a code')),
      body: MobileScanner(onDetect: (capture) {
        if (done) return;
        for (final b in capture.barcodes) {
          if (b.rawValue != null) {
            done = true;
            Navigator.pop(c, b.rawValue);
            break;
          }
        }
      }));
}

class RecordDialog extends StatefulWidget {
  const RecordDialog({super.key});
  @override
  State<RecordDialog> createState() => _RecordDialogState();
}

class _RecordDialogState extends State<RecordDialog> {
  final recorder = AudioRecorder();
  bool running = false, busy = false;
  String? path;
  String status = 'Tap record to capture a thought.';
  @override
  void dispose() {
    recorder.dispose();
    super.dispose();
  }

  Future<void> start() async {
    setState(() => busy = true);
    try {
      if (!await recorder.hasPermission()) {
        throw StateError('Microphone permission denied');
      }
      final root = await getTemporaryDirectory();
      path = p.join(root.path, '${uuid.v4()}.m4a');
      await recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc),
          path: path!);
      if (mounted) {
        setState(() {
          running = true;
          status = 'Recording…';
        });
      }
    } catch (e) {
      if (mounted) setState(() => status = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> finish(bool keep) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = running ? await recorder.stop() : null;
      if (!keep && result != null && await File(result).exists()) {
        await File(result).delete();
      }
      if (mounted) Navigator.pop(context, keep ? result : null);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          status = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext c) => PopScope(
      canPop: !running && !busy,
      child: AlertDialog(
          title: const Text('Voice capture'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(running ? Icons.mic : Icons.mic_none,
                size: 50, color: running ? Colors.red : accent),
            const SizedBox(height: 12),
            Text(status)
          ]),
          actions: [
            TextButton(
                onPressed: busy ? null : () => finish(false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: busy
                    ? null
                    : running
                        ? () => finish(true)
                        : start,
                child: Text(running ? 'Stop & keep' : 'Record'))
          ]));
}
