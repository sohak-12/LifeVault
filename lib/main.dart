import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/cupertino.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'firebase_options.dart';
import 'models.dart';
import 'vault.dart';
import 'notifications.dart';
import 'editor.dart';
import 'brand.dart';
part 'workspace.dart';

const ink = Color(0xff202521),
    accent = Color(0xff555d46),
    canvas = Color(0xfffaf9f6);
const ownerName = 'Soha Muzammil';
final dateFormat = DateFormat('d MMM yyyy, h:mm a');
String date(int n) => dateFormat.format(DateTime.fromMillisecondsSinceEpoch(n));
IconData glyph(String k) => switch (k) {
      'Page' => Icons.folder_outlined,
      'Photo' || 'Memory' => Icons.image_outlined,
      'Document' => Icons.description_outlined,
      'Video' => Icons.movie_outlined,
      'Audio' => Icons.mic_none,
      'Link' => Icons.link,
      'Checklist' || 'Task' => Icons.checklist,
      'Table' => Icons.table_chart_outlined,
      'Card' => Icons.credit_card,
      'Reminder' || 'Expiration' || 'Subscription' => Icons.notifications_none,
      'Location' => Icons.place_outlined,
      'Date' => Icons.calendar_today_outlined,
      _ => financeKinds.contains(k)
          ? Icons.account_balance_wallet_outlined
          : Icons.notes
    };
void message(BuildContext c, Object e) {
  if (c.mounted) {
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text('$e')));
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final tmp = Directory(
        p.join((await getTemporaryDirectory()).path, 'lifevault_preview'));
    if (await tmp.exists()) await tmp.delete(recursive: true);
  } catch (_) {}
  bool cloud = false;
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    cloud = true;
  } catch (e) {
    debugPrint('Firebase unavailable: $e');
  }
  try {
    await initNotifications();
  } catch (e) {
    debugPrint('Notifications unavailable: $e');
  }
  runApp(LifeVault(cloud: cloud));
}

class LifeVault extends StatefulWidget {
  final bool cloud;
  const LifeVault({super.key, required this.cloud});
  @override
  State<LifeVault> createState() => _LifeVaultState();
}

class _LifeVaultState extends State<LifeVault> {
  Vault? vault;
  bool dark = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LifeVault',
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: const Duration(milliseconds: 320),
      themeAnimationCurve: Curves.easeInOutCubic,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      builder: (context, child) {
        if (!kIsWeb || child == null) return child ?? const SizedBox.shrink();
        return LayoutBuilder(builder: (context, bounds) {
          final framed = bounds.maxWidth > 520;
          final width = framed ? 430.0 : bounds.maxWidth;
          final height = framed
              ? (bounds.maxHeight - 44).clamp(480.0, 900.0)
              : bounds.maxHeight;
          final page = MediaQuery(
              data: MediaQuery.of(context).copyWith(size: Size(width, height)),
              child: child);
          return DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: dark
                          ? [const Color(0xff151027), const Color(0xff30204d)]
                          : [
                              const Color(0xfff1ecff),
                              const Color(0xffe6e2ff)
                            ])),
              child: Center(
                  child: Container(
                      width: width,
                      height: height,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(framed ? 36 : 0),
                          border: framed
                              ? Border.all(
                                  color: dark
                                      ? const Color(0xff6e5b9b)
                                      : Colors.white,
                                  width: 7)
                              : null,
                          boxShadow: framed
                              ? [
                                  BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: .22),
                                      blurRadius: 65,
                                      offset: const Offset(0, 24))
                                ]
                              : null),
                      child: page)));
        });
      },
      home: vault == null
          ? Welcome(
              cloud: widget.cloud,
              dark: dark,
              onTheme: (value) => setState(() => dark = value),
              onOpen: (v) => setState(() => vault = v))
          : VaultShell(
              key: ValueKey(vault!.scope),
              vault: vault!,
              dark: dark,
              onTheme: (b) => setState(() => dark = b),
              onExit: () async {
                if (vault!.syncing) return;
                await notifications.cancelAll();
                if (widget.cloud) await FirebaseAuth.instance.signOut();
                vault!.dispose();
                setState(() => vault = null);
              }));
}

ThemeData theme(Brightness b) {
  final dark = b == Brightness.dark;
  final bg = dark ? const Color(0xff090914) : const Color(0xfffaf9ff);
  final fg = dark ? const Color(0xfff6f2ff) : const Color(0xff17122b);
  final panel = dark ? const Color(0xff19172b) : Colors.white;
  final primary = dark ? const Color(0xffb394ff) : const Color(0xff7047ea);
  final cs = ColorScheme.fromSeed(seedColor: primary, brightness: b).copyWith(
      primary: primary,
      onPrimary: dark ? const Color(0xff170d30) : Colors.white,
      surface: bg,
      onSurface: fg,
      primaryContainer:
          dark ? const Color(0xff30224d) : const Color(0xffeee8ff),
      onPrimaryContainer:
          dark ? const Color(0xffd8c5ff) : const Color(0xff5830c6),
      surfaceContainer: panel,
      surfaceContainerLow: panel,
      surfaceContainerHigh: panel,
      onSurfaceVariant:
          dark ? const Color(0xffada4bd) : const Color(0xff6d667b));
  final base = ThemeData(
      useMaterial3: true, colorScheme: cs, brightness: b, fontFamily: 'Inter');
  return base.copyWith(
      scaffoldBackgroundColor: bg,
      textTheme: base.textTheme.apply(bodyColor: fg, displayColor: fg).copyWith(
          headlineLarge: TextStyle(
              fontSize: 39,
              fontFamily: 'SpaceGrotesk',
              height: 1.06,
              letterSpacing: -2.1,
              fontWeight: FontWeight.w800,
              color: fg),
          headlineMedium: TextStyle(
              fontSize: 32,
              fontFamily: 'SpaceGrotesk',
              height: 1.12,
              letterSpacing: -1.6,
              fontWeight: FontWeight.w800,
              color: fg),
          titleLarge: TextStyle(
              fontSize: 21,
              fontFamily: 'SpaceGrotesk',
              letterSpacing: -.6,
              fontWeight: FontWeight.w600,
              color: fg)),
      appBarTheme: AppBarTheme(
          backgroundColor: bg,
          foregroundColor: fg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 64),
      inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
      chipTheme: ChipThemeData(
          backgroundColor: panel,
          selectedColor: cs.primaryContainer,
          side: BorderSide.none,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          labelStyle: TextStyle(color: fg, fontWeight: FontWeight.w600)),
      cardTheme: CardThemeData(
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          color: panel,
          margin: EdgeInsets.zero,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
      listTileTheme: ListTileThemeData(
          tileColor: panel,
          iconColor: primary,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      navigationBarTheme: NavigationBarThemeData(
          backgroundColor: bg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          height: 68,
          indicatorColor: cs.primaryContainer,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow),
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: panel,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: primary,
          foregroundColor: cs.onPrimary,
          elevation: 0,
          highlightElevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)))),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder()
      }));
}

class Welcome extends StatefulWidget {
  final bool cloud;
  final bool dark;
  final ValueChanged<bool> onTheme;
  final ValueChanged<Vault> onOpen;
  const Welcome(
      {super.key,
      required this.cloud,
      required this.dark,
      required this.onTheme,
      required this.onOpen});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  final email = TextEditingController(),
      password = TextEditingController(),
      phrase = TextEditingController();
  bool busy = false, register = false;
  String error = '';
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    phrase.dispose();
    super.dispose();
  }

  Future<void> run(Future<Vault> Function() f) async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final v = await f();
      if (mounted) widget.onOpen(v);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final cs = Theme.of(c).colorScheme;
    final fg = cs.onSurface;
    Future<void> openLocal() => run(() async {
          if (widget.cloud) await FirebaseAuth.instance.signOut();
          return Vault.local();
        });
    return Scaffold(
        body: SafeArea(
            child: ListView(padding: EdgeInsets.zero, children: [
      SizedBox(
          height:
              (MediaQuery.sizeOf(c).height - MediaQuery.paddingOf(c).vertical)
                  .clamp(450.0, 620.0),
          child: Stack(children: [
            Positioned.fill(child: WelcomeWaves(dark: widget.dark)),
            Positioned(
                top: 15,
                right: 18,
                child: IconButton.filledTonal(
                    tooltip: widget.dark ? 'Light mode' : 'Dark mode',
                    onPressed: () => widget.onTheme(!widget.dark),
                    icon: Icon(widget.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined))),
            Align(
                alignment: const Alignment(0, -.16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const LifeVaultMark(size: 82),
                  const SizedBox(height: 22),
                  Text('LifeVault',
                      style: TextStyle(
                          color: fg,
                          fontFamily: 'SpaceGrotesk',
                          fontSize: 39,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -2)),
                  const SizedBox(height: 8),
                  Text('Your All-in-One\nLife Management App',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 14,
                          height: 1.55)),
                ])),
            Positioned(
                left: 25,
                right: 25,
                bottom: 24,
                child: Semantics(
                    button: true,
                    label: 'Get Started',
                    child: InkWell(
                        onTap: busy ? null : openLocal,
                        borderRadius: BorderRadius.circular(18),
                        child: Ink(
                            height: 55,
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                gradient: const LinearGradient(colors: [
                                  Color(0xff9a69f2),
                                  Color(0xff4e2bd6)
                                ])),
                            child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                      busy ? 'Opening vault...' : 'Get Started',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(width: 9),
                                  const Icon(Icons.arrow_forward_rounded,
                                      color: Colors.white, size: 18)
                                ]))))),
          ])),
      if (widget.cloud)
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Material(
                color: cs.surfaceContainer,
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [
                            Icon(Icons.cloud_outlined, color: cs.primary),
                            const SizedBox(width: 9),
                            const Text('Sync across devices',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 16))
                          ]),
                          const SizedBox(height: 7),
                          Text(
                              'Use your Firebase account to open your encrypted cloud vault.',
                              style: TextStyle(
                                  color: cs.onSurfaceVariant, fontSize: 12)),
                          const SizedBox(height: 17),
                          TextField(
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                  labelText: 'Email address')),
                          const SizedBox(height: 10),
                          TextField(
                              controller: password,
                              obscureText: true,
                              decoration: const InputDecoration(
                                  labelText: 'Account password')),
                          const SizedBox(height: 10),
                          TextField(
                              controller: phrase,
                              obscureText: true,
                              decoration: const InputDecoration(
                                  labelText: 'Vault passphrase')),
                          const SizedBox(height: 12),
                          FilledButton(
                              onPressed: busy
                                  ? null
                                  : () => run(() async {
                                        if (phrase.text.length < 12) {
                                          throw StateError(
                                              'Use at least 12 characters for the vault passphrase');
                                        }
                                        final auth = FirebaseAuth.instance;
                                        final result = register
                                            ? await auth
                                                .createUserWithEmailAndPassword(
                                                    email: email.text.trim(),
                                                    password: password.text)
                                            : await auth
                                                .signInWithEmailAndPassword(
                                                    email: email.text.trim(),
                                                    password: password.text);
                                        await result.user
                                            ?.updateDisplayName(ownerName);
                                        try {
                                          return await Vault.online(
                                              result.user!.uid, phrase.text);
                                        } catch (_) {
                                          await auth.signOut();
                                          rethrow;
                                        }
                                      }),
                              child: Text(register
                                  ? 'Create account'
                                  : 'Sign in & unlock')),
                          TextButton(
                              onPressed: busy
                                  ? null
                                  : () => setState(() => register = !register),
                              child: Text(register
                                  ? 'Already registered? Sign in'
                                  : 'Create an account')),
                        ])))),
      if (busy)
        const Padding(
            padding: EdgeInsets.symmetric(horizontal: 25),
            child: LinearProgressIndicator()),
      if (error.isNotEmpty)
        Padding(
            padding: const EdgeInsets.fromLTRB(25, 12, 25, 25),
            child: Text(error, style: TextStyle(color: cs.error))),
    ])));
  }
}

class VaultShell extends StatefulWidget {
  final Vault vault;
  final bool dark;
  final ValueChanged<bool> onTheme;
  final Future<void> Function() onExit;
  const VaultShell(
      {super.key,
      required this.vault,
      required this.dark,
      required this.onTheme,
      required this.onExit});
  @override
  State<VaultShell> createState() => _VaultShellState();
}

class _VaultShellState extends State<VaultShell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController tabMotion;
  Timer? autoSyncTimer;
  bool foreground = true;
  bool autoSync = true;
  bool quietSyncRunning = false;
  int tab = 0;
  bool pinReady = false;
  bool locked = false;
  String pin = '';
  DateTime? paused;
  int attempts = 0;
  DateTime? blocked;
  final search = TextEditingController();
  Vault get v => widget.vault;
  String get pinKey => 'pin_${v.scope}';
  @override
  void initState() {
    super.initState();
    tabMotion = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 280), value: 1);
    WidgetsBinding.instance.addObserver(this);
    v.addListener(refresh);
    secure.read(key: pinKey).then((value) {
      if (mounted) {
        setState(() {
          pin = value ?? '';
          locked = (value ?? '').isNotEmpty;
          pinReady = true;
        });
      }
    });
    if (v.cloud) {
      unawaited(sync());
      autoSyncTimer = Timer.periodic(const Duration(seconds: 60), (_) {
        if (foreground && autoSync && !v.syncing && !quietSyncRunning) {
          unawaited(sync(quiet: true));
        }
      });
    }
  }

  @override
  void dispose() {
    tabMotion.dispose();
    autoSyncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    v.removeListener(refresh);
    search.dispose();
    super.dispose();
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  void selectTab(int i) {
    if (tab == i) return;
    setState(() => tab = i);
    if (MediaQuery.of(context).disableAnimations) {
      tabMotion.value = 1;
    } else {
      tabMotion.forward(from: 0);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.paused) paused = DateTime.now();
    if (state == AppLifecycleState.resumed &&
        pin.isNotEmpty &&
        paused != null &&
        DateTime.now().difference(paused!).inSeconds >= 30) {
      if (mounted) {
        Navigator.of(context).popUntil((r) => r.isFirst);
        setState(() => locked = true);
      }
    }
  }

  Future<void> sync({bool quiet = false}) async {
    if (quietSyncRunning || v.syncing) return;
    quietSyncRunning = true;
    try {
      final before = {
        for (final e in v.entries.where((e) => dueKinds.contains(e.kind)))
          e.id: e
      };
      await v.sync();
      final after = {
        for (final e in v.entries.where((e) => dueKinds.contains(e.kind)))
          e.id: e
      };
      for (final e in before.values) {
        if (!after.containsKey(e.id)) {
          try {
            await schedule(e.copy({'deleted': true}));
          } catch (_) {}
        }
      }
      for (final e in after.values) {
        final old = before[e.id];
        if (!quiet || old == null || old.due != e.due || old.done != e.done) {
          try {
            await schedule(e);
          } catch (_) {}
        }
      }
    } catch (e) {
      if (mounted && !quiet) message(context, e);
    } finally {
      quietSyncRunning = false;
    }
  }

  Future<String?> backupPassword({required bool exporting}) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(exporting
                    ? 'Protect portable backup'
                    : 'Unlock portable backup'),
                content: TextField(
                    controller: controller,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Backup password (12+ characters)')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, controller.text),
                      child: const Text('Continue'))
                ]));
    controller.dispose();
    if (result != null && result.length < 12) {
      if (mounted) message(context, 'Use at least 12 characters');
      return null;
    }
    return result;
  }

  Future<void> portableBackup() async {
    try {
      final password = await backupPassword(exporting: true);
      if (password == null) return;
      final file = await v.exportPortable(password);
      if (mounted) await Share.shareXFiles([XFile(file.path)]);
    } catch (e) {
      if (mounted) message(context, e);
    }
  }

  Future<void> portableRestore() async {
    try {
      final r = await FilePicker.platform
          .pickFiles(type: FileType.custom, allowedExtensions: ['lvportable']);
      final path = r?.files.single.path;
      if (path == null || !mounted) return;
      final password = await backupPassword(exporting: false);
      if (password == null) return;
      if (pin.isEmpty) {
        if (mounted) {
          message(context,
              'Set an app PIN before restoring a portable archive (it may contain private records).');
        }
        return;
      }
      final count = await v.importPortable(File(path), password);
      if (mounted) message(context, 'Imported $count records as new copies.');
    } catch (e) {
      if (mounted) message(context, e);
    }
  }

  Future<void> edit(String kind, {String page = '', Entry? entry}) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => EntryEditor(
                vault: v, entry: entry ?? Entry.create(kind, page: page))));
  }

  Future<void> add({String page = ''}) async {
    final k = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (c) => CaptureSheet(inPage: page.isNotEmpty));
    if (k != null && mounted) await edit(k, page: page);
  }

  Future<void> open(Entry e) async {
    if (e.kind == 'Page') {
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => PageDetail(
                  vault: v,
                  id: e.id,
                  edit: (x) => edit(x.kind, entry: x),
                  add: () => add(page: e.id),
                  open: open)));
    } else {
      await edit(e.kind, entry: e);
    }
  }

  Future<void> setPin() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Set app PIN'),
                content: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 8,
                    decoration: const InputDecoration(
                        hintText: '4–8 digits; blank disables')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, controller.text),
                      child: const Text('Save'))
                ]));
    controller.dispose();
    if (value == null) return;
    if (value.isNotEmpty && !RegExp(r'^\d{4,8}$').hasMatch(value)) {
      if (mounted) message(context, 'Use 4–8 digits');
      return;
    }
    if (value.isEmpty && v.entries.any(v.isPrivate)) {
      if (mounted) {
        message(
            context, 'Make private entries public before disabling the PIN.');
      }
      return;
    }
    await secure.write(key: pinKey, value: value);
    if (mounted) setState(() => pin = value);
  }

  Future<void> unlock(String value) async {
    if (blocked != null && DateTime.now().isBefore(blocked!)) {
      message(context, 'Too many attempts. Try again in 30 seconds.');
      return;
    }
    if (value == pin) {
      setState(() {
        locked = false;
        attempts = 0;
      });
    } else {
      attempts++;
      if (attempts >= 5) {
        blocked = DateTime.now().add(const Duration(seconds: 30));
        attempts = 0;
      }
      message(context, 'Incorrect PIN');
    }
  }

  Future<void> bio() async {
    try {
      if (await LocalAuthentication().authenticate(
              localizedReason: 'Unlock LifeVault',
              options: const AuthenticationOptions(
                  biometricOnly: true, stickyAuth: true)) &&
          mounted) {
        setState(() => locked = false);
      }
    } catch (e) {
      if (mounted) message(context, e);
    }
  }

  @override
  Widget build(BuildContext c) {
    if (!pinReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (locked) return LockScreen(onUnlock: unlock, onBiometric: bio);
    final all = v.entries;
    return Scaffold(
        appBar: tab == 0 || tab == 2 || tab == 3
            ? null
            : AppBar(
                title: Text(
                    [
                      'LifeVault',
                      'Spaces',
                      'Finance',
                      'Calendar',
                      'Profile'
                    ][tab],
                    style: const TextStyle(
                        fontFamily: 'SpaceGrotesk',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.7)),
                actions: [
                    IconButton(
                        tooltip: widget.dark ? 'Light mode' : 'Dark mode',
                        onPressed: () => widget.onTheme(!widget.dark),
                        icon: Icon(widget.dark
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined)),
                    if (v.cloud)
                      IconButton(
                          tooltip: v.status,
                          onPressed: v.syncing ? null : sync,
                          icon: v.syncing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.cloud_sync_outlined)),
                    IconButton(
                        tooltip: 'Search',
                        onPressed: () => Navigator.push(
                            c,
                            MaterialPageRoute(
                                builder: (_) =>
                                    SearchScreen(vault: v, open: open))),
                        icon: const Icon(Icons.search)),
                    if (pin.isNotEmpty)
                      IconButton(
                          onPressed: () => setState(() => locked = true),
                          icon: const Icon(Icons.lock_outline))
                  ]),
        body: SafeArea(
            child: FadeTransition(
                opacity: CurvedAnimation(
                    parent: tabMotion, curve: Curves.easeOutCubic),
                child: SlideTransition(
                    position: Tween<Offset>(
                            begin: const Offset(0, .025), end: Offset.zero)
                        .animate(CurvedAnimation(
                            parent: tabMotion, curve: Curves.easeOutCubic)),
                    child: IndexedStack(index: tab, children: [
                      home(all),
                      pages(all),
                      FinanceDashboard(
                          vault: v, open: open, add: (k) => edit(k)),
                      AgendaScreen(
                          vault: v, open: open, add: () => edit('Reminder')),
                      settings()
                    ])))),
        floatingActionButton: tab >= 2
            ? null
            : FloatingActionButton(
                tooltip: 'Capture',
                onPressed: () => add(),
                child: const Icon(Icons.add)),
        bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: selectTab,
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home'),
              NavigationDestination(
                  icon: Icon(Icons.folder_outlined), label: 'Pages'),
              NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined), label: 'Finance'),
              NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined), label: 'Calendar'),
              NavigationDestination(
                  icon: Icon(Icons.person_outline), label: 'Profile')
            ]));
  }

  void showSearch() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => SearchScreen(vault: v, open: open)));
  void showAgenda() => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) =>
              AgendaScreen(vault: v, open: open, add: () => edit('Reminder'))));
  void showFinance() => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) =>
              FinanceDashboard(vault: v, open: open, add: (k) => edit(k))));
  void showTimeline() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => TimelineScreen(vault: v, open: open)));
  void showInbox() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => InboxScreen(vault: v, open: open)));
  Widget home(List<Entry> all) => WorkspaceHome(
      vault: v,
      open: open,
      capture: () => add(),
      note: () => edit('Note'),
      task: () => edit('Task'),
      profile: () => selectTab(4),
      dark: widget.dark,
      onTheme: widget.onTheme,
      search: showSearch,
      pages: () => selectTab(1),
      agenda: showAgenda,
      finance: showFinance,
      timeline: showTimeline,
      inbox: showInbox);
  Widget pages(List<Entry> all) => WorkspacePages(
      vault: v,
      open: open,
      create: () => edit('Page'),
      createTemplate: (title) =>
          edit('Page', entry: Entry.create('Page').copy({'title': title})),
      inbox: showInbox);
  Widget library(List<Entry> all) {
    final groups = <String, List<String>>{
      'Documents': ['Document'],
      'Wallet': ['Card'],
      'Finance': financeKinds,
      'Tasks & reminders': dueKinds,
      'Media & memories': ['Photo', 'Video', 'Audio', 'Memory'],
      'Notes & links': [
        'Note',
        'Link',
        'Checklist',
        'Table',
        'Date',
        'Location'
      ],
      'Private items': []
    };
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        children: [
          Text('Browse by collection',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          for (final g in groups.entries)
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                    child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                            child: Icon(g.key == 'Private items'
                                ? Icons.lock_outline
                                : glyph(g.value.first))),
                        title: Text(g.key,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                            '${all.where((e) => g.key == 'Private items' ? v.isPrivate(e) : !v.isPrivate(e) && g.value.contains(e.kind)).length} items'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          if (g.key == 'Finance') {
                            showFinance();
                            return;
                          }
                          if (g.key == 'Tasks & reminders') {
                            showAgenda();
                            return;
                          }
                          if (g.key == 'Private items') {
                            if (pin.isEmpty) {
                              message(
                                  context, 'Set an app PIN in Settings first.');
                              return;
                            }
                            final ok = await showDialog<bool>(
                                context: context,
                                builder: (c) => _PinDialog(pin: pin));
                            if (ok != true) return;
                          }
                          if (!mounted) return;
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => CollectionScreen(
                                      vault: v,
                                      title: g.key,
                                      kinds: g.value,
                                      privateOnly: g.key == 'Private items',
                                      open: open,
                                      add: () => edit(g.value.isEmpty
                                          ? 'Note'
                                          : g.value.first))));
                        })))
        ]);
  }

  Widget settings() =>
      ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
        const SizedBox(height: 7),
        Center(
            child: Column(children: [
          Container(
              width: 82,
              height: 82,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: [Color(0xffb793ff), Color(0xff6343d9)])),
              child: const Icon(Icons.person_rounded,
                  color: Colors.white, size: 42)),
          const SizedBox(height: 13),
          Text(ownerName,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, fontSize: 21)),
          const SizedBox(height: 3),
          Text(
              v.cloud
                  ? FirebaseAuth.instance.currentUser?.email ?? v.scope
                  : 'Private and encrypted on this device',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12))
        ])),
        section('Your vault'),
        ListTile(
            leading: const Icon(Icons.grid_view_rounded),
            title: const Text('Browse all collections'),
            subtitle:
                const Text('Documents, wallet, memories and private items'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Collections')),
                        body: library(v.entries))))),
        ListTile(
            leading: const Icon(Icons.insights_outlined),
            title: const Text('Insights'),
            subtitle: const Text('Saved items and task progress'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => VaultInsights(vault: v)))),
        if (v.cloud)
          ListTile(
              leading: const Icon(Icons.cloud_sync_outlined),
              title: const Text('Sync with Firebase'),
              subtitle: Text('${v.dirty.length} local changes pending'),
              onTap: v.syncing ? null : sync),
        if (v.cloud)
          SwitchListTile(
              title: const Text('Automatic foreground sync'),
              subtitle: const Text('Checks every 60 seconds while open'),
              value: autoSync,
              onChanged: (b) => setState(() => autoSync = b)),
        section('Privacy'),
        SwitchListTile(
            title: const Text('Dark appearance'),
            value: widget.dark,
            onChanged: widget.onTheme),
        ListTile(
            leading: const Icon(Icons.password),
            title: Text(pin.isEmpty ? 'Set app PIN' : 'Change / disable PIN'),
            subtitle: const Text('Auto-lock after 30 seconds away'),
            onTap: setPin),
        if (pin.isNotEmpty)
          ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Lock now'),
              onTap: () => setState(() => locked = true)),
        section('Data & backup'),
        ListTile(
            leading: const Icon(Icons.archive_outlined),
            title: const Text('Create portable backup'),
            subtitle:
                const Text('Password-protected; can restore on another device'),
            onTap: portableBackup),
        ListTile(
            leading: const Icon(Icons.unarchive_outlined),
            title: const Text('Restore portable backup'),
            subtitle: const Text(
                'Imports new copies without overwriting existing items'),
            onTap: portableRestore),
        ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Export encrypted backup'),
            onTap: () async {
              try {
                final f = await v.exportEncrypted();
                await Share.shareXFiles([XFile(f.path)]);
              } catch (e) {
                if (mounted) message(context, e);
              }
            }),
        ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Import encrypted backup'),
            onTap: () async {
              try {
                final r = await FilePicker.platform.pickFiles(
                    type: FileType.custom, allowedExtensions: ['lvault']);
                if (r?.files.single.path != null) {
                  await v.importEncrypted(File(r!.files.single.path!));
                }
              } catch (e) {
                if (mounted) message(context, e);
              }
            }),
        ListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: const Text('Delete all vault data'),
            onTap: () async {
              final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                          title: const Text('Delete all data?'),
                          content: const Text(
                              'This removes this vault’s local data and cloud entries/files if connected. This cannot be undone.'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(c, false),
                                child: const Text('Cancel')),
                            FilledButton(
                                onPressed: () => Navigator.pop(c, true),
                                child: const Text('Delete'))
                          ]));
              if (ok == true) {
                try {
                  await v.eraseAll();
                  await notifications.cancelAll();
                } catch (e) {
                  if (mounted) message(context, e);
                }
              }
            }),
        ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Close vault / sign out'),
            onTap: v.syncing ? null : widget.onExit)
      ]);
  Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 12),
      child: Text(title,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -.4)));
  List<Widget> tiles(List<Entry> items, {required String empty}) => items
          .isEmpty
      ? [
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(empty,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)))
        ]
      : items.map((e) => EntryTile(entry: e, onTap: () => open(e))).toList();
}

class _PinDialog extends StatefulWidget {
  final String pin;
  const _PinDialog({required this.pin});
  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final ctrl = TextEditingController();
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AlertDialog(
          title: const Text('Private collection'),
          content: TextField(
              controller: ctrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'PIN')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(c, ctrl.text == widget.pin),
                child: const Text('Unlock'))
          ]);
}

class LockScreen extends StatefulWidget {
  final ValueChanged<String> onUnlock;
  final VoidCallback onBiometric;
  const LockScreen(
      {super.key, required this.onUnlock, required this.onBiometric});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final ctrl = TextEditingController();
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
      body: SafeArea(
          child: Center(
              child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const LifeVaultMark(size: 72),
                    const SizedBox(height: 20),
                    Text('Your vault is locked',
                        style: Theme.of(c).textTheme.headlineSmall),
                    const SizedBox(height: 20),
                    TextField(
                        controller: ctrl,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'PIN'),
                        onSubmitted: widget.onUnlock),
                    const SizedBox(height: 12),
                    FilledButton(
                        onPressed: () => widget.onUnlock(ctrl.text),
                        child: const Text('Unlock')),
                    TextButton.icon(
                        onPressed: widget.onBiometric,
                        icon: const Icon(Icons.fingerprint),
                        label: const Text('Use biometrics'))
                  ])))));
}

class EntryTile extends StatelessWidget {
  final Entry entry;
  final VoidCallback onTap;
  const EntryTile({super.key, required this.entry, required this.onTap});
  @override
  Widget build(BuildContext c) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
          child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
              leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: Theme.of(c).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(13)),
                  child: Icon(glyph(entry.kind),
                      color: Theme.of(c).colorScheme.onPrimaryContainer)),
              title: Text(entry.title.isEmpty ? 'Untitled' : entry.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              subtitle: Text(
                  '${entry.kind}${entry.due > 0 ? ' · ${date(entry.due)}' : ''}${financeKinds.contains(entry.kind) ? ' · ${entry.currency} ${entry.amount.toStringAsFixed(2)}' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              trailing: Icon(entry.done
                  ? Icons.check_circle_outline
                  : entry.favorite
                      ? Icons.star_outline
                      : Icons.chevron_right),
              onTap: onTap)));
}

class PageDetail extends StatelessWidget {
  final Vault vault;
  final String id;
  final ValueChanged<Entry> edit, open;
  final VoidCallback add;
  const PageDetail(
      {super.key,
      required this.vault,
      required this.id,
      required this.edit,
      required this.add,
      required this.open});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: vault,
      builder: (c, _) {
        final page = vault.get(id);
        if (page == null) {
          return const Scaffold(body: Center(child: Text('Page removed')));
        }
        final children = vault.entries
            .where((e) => e.page == id && (!e.private || page.private))
            .toList();
        final connected = vault.entries
            .where((e) =>
                !vault.isPrivate(e) &&
                (e.id == page.linked || e.linked == id) &&
                e.id != id)
            .toList();
        return Scaffold(
            appBar: AppBar(title: const Text('Page'), actions: [
              IconButton(
                  onPressed: () => edit(page),
                  icon: const Icon(Icons.edit_outlined))
            ]),
            floatingActionButton: FloatingActionButton.extended(
                onPressed: add,
                icon: const Icon(Icons.add),
                label: const Text('Add block')),
            body: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                children: [
                  Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25),
                          gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xff8f64ed), Color(0xff4c2ea5)])),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.folder_copy_outlined,
                                  size: 35, color: Colors.white),
                              const Spacer(),
                              Text('${children.length} items',
                                  style: const TextStyle(
                                      color: Colors.white70,
                                      fontWeight: FontWeight.w700)),
                            ]),
                            const SizedBox(height: 24),
                            Text(page.title,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1)),
                            if (page.body.isNotEmpty)
                              Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(page.body,
                                      style: const TextStyle(
                                          color: Colors.white70))),
                            if (page.tags.isNotEmpty)
                              Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(page.tags,
                                      style: const TextStyle(
                                          color: Colors.white70)))
                          ])),
                  const SizedBox(height: 20),
                  Text('${children.length} content blocks',
                      style: Theme.of(c).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  if (children.isEmpty)
                    const Text(
                        'Add notes, files, expenses, memories and more.'),
                  for (final e in children)
                    EntryTile(entry: e, onTap: () => open(e)),
                  if (connected.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text('Connected information',
                        style: Theme.of(c).textTheme.titleLarge),
                    for (final e in connected)
                      EntryTile(entry: e, onTap: () => open(e))
                  ]
                ]));
      });
}

class SearchScreen extends StatefulWidget {
  final Vault vault;
  final ValueChanged<Entry> open;
  const SearchScreen({super.key, required this.vault, required this.open});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String q = '', filter = 'All';
  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: widget.vault,
      builder: (c, _) {
        final items = widget.vault.entries
            .where((e) =>
                !widget.vault.isPrivate(e) &&
                (filter == 'All' || e.kind == filter) &&
                (e.matches(q) ||
                    (widget.vault.get(e.page)?.matches(q) ?? false)))
            .toList();
        return Scaffold(
            appBar: AppBar(
                title: TextField(
                    autofocus: true,
                    onChanged: (s) => setState(() => q = s),
                    decoration: const InputDecoration(
                        hintText: 'Search everything…',
                        prefixIcon: Icon(Icons.search)))),
            body: ListView(padding: const EdgeInsets.all(16), children: [
              SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final k in ['All', 'Page', ...kinds])
                      Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                              label: Text(k),
                              selected: filter == k,
                              onSelected: (_) => setState(() => filter = k)))
                  ])),
              const SizedBox(height: 12),
              Text('${items.length} results'),
              const SizedBox(height: 10),
              for (final e in items)
                EntryTile(entry: e, onTap: () => widget.open(e))
            ]));
      });
}

class CollectionScreen extends StatelessWidget {
  final Vault vault;
  final String title;
  final List<String> kinds;
  final bool privateOnly;
  final ValueChanged<Entry> open;
  final VoidCallback add;
  const CollectionScreen(
      {super.key,
      required this.vault,
      required this.title,
      required this.kinds,
      required this.privateOnly,
      required this.open,
      required this.add});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: vault,
      builder: (c, _) {
        final items = vault.entries
            .where((e) => privateOnly
                ? vault.isPrivate(e)
                : !vault.isPrivate(e) && kinds.contains(e.kind))
            .toList();
        final totals = <String, Map<String, double>>{};
        if (title == 'Finance') {
          for (final e in items) {
            final t = totals.putIfAbsent(e.currency, () => {});
            t[e.kind] = (t[e.kind] ?? 0) + e.amount;
          }
        }
        return Scaffold(
            appBar: AppBar(title: Text(title)),
            floatingActionButton: privateOnly
                ? null
                : FloatingActionButton(
                    onPressed: add, child: const Icon(Icons.add)),
            body: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
                children: [
                  if (title == 'Finance')
                    for (final t in totals.entries)
                      Card(
                          child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(t.key,
                                        style:
                                            Theme.of(c).textTheme.titleMedium),
                                    Text('Income − recorded expenses',
                                        style: Theme.of(c).textTheme.bodySmall),
                                    Text(
                                        ((t.value['Income'] ?? 0) -
                                                (t.value['Expense'] ?? 0) -
                                                (t.value['Payment'] ?? 0))
                                            .toStringAsFixed(2),
                                        style: Theme.of(c)
                                            .textTheme
                                            .headlineMedium),
                                    for (final x in t.value.entries)
                                      Text(
                                          '${x.key}: ${x.value.toStringAsFixed(2)}')
                                  ]))),
                  if (items.isEmpty) const Text('Nothing saved here yet.'),
                  for (final e in items)
                    EntryTile(entry: e, onTap: () => open(e))
                ]));
      });
}
