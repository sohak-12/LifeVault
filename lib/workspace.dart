part of 'main.dart';

class CaptureSheet extends StatefulWidget {
  final bool inPage;
  const CaptureSheet({super.key, required this.inPage});
  @override
  State<CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends State<CaptureSheet> {
  bool showAll = false;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final primary = <String>[
      if (!widget.inPage) 'Page',
      'Note',
      'Task',
      'Photo',
      'Document',
      'Expense',
    ];
    final other = kinds.where((k) => !primary.contains(k)).toList();
    return SafeArea(
        child: FractionallySizedBox(
      heightFactor: .82,
      child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Text('Capture something',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text('Start now. Organize it later.',
                style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 22),
            GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 9,
                mainAxisSpacing: 9,
                childAspectRatio: 1.08,
                children: [for (final kind in primary) _choice(kind)]),
            const SizedBox(height: 15),
            TextButton.icon(
              onPressed: () => setState(() => showAll = !showAll),
              icon: Icon(showAll ? Icons.expand_less : Icons.expand_more),
              label: Text(showAll ? 'Show fewer types' : 'More capture types'),
            ),
            AnimatedSize(
                duration: MediaQuery.of(context).disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                child: showAll
                    ? Wrap(spacing: 7, runSpacing: 7, children: [
                        for (final kind in other)
                          ActionChip(
                            avatar:
                                Icon(glyph(kind), size: 17, color: cs.primary),
                            label: Text(kind),
                            onPressed: () => Navigator.pop(context, kind),
                          ),
                      ])
                    : const SizedBox.shrink()),
          ]),
    ));
  }

  Widget _choice(String kind) {
    final cs = Theme.of(context).colorScheme;
    return Material(
        color: cs.primaryContainer.withValues(alpha: .65),
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
            onTap: () => Navigator.pop(context, kind),
            borderRadius: BorderRadius.circular(19),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(glyph(kind), color: cs.primary, size: 26),
              const SizedBox(height: 10),
              Text(kind,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
            ])));
  }
}

class VaultInsights extends StatelessWidget {
  final Vault vault;
  const VaultInsights({super.key, required this.vault});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: vault,
      builder: (context, _) {
        final all = vault.entries.where((e) => !vault.isPrivate(e)).toList();
        final pages = all.where((e) => e.kind == 'Page').length;
        final tasks = all.where((e) => dueKinds.contains(e.kind)).toList();
        final completed = tasks.where((e) => e.done).length;
        final documents = all.where((e) => e.kind == 'Document').length;
        final memories =
            all.where((e) => e.kind == 'Memory' || e.kind == 'Photo').length;
        final progress = tasks.isEmpty ? 0.0 : completed / tasks.length;
        final cs = Theme.of(context).colorScheme;
        return Scaffold(
            appBar: AppBar(title: const Text('Insights')),
            body: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                children: [
                  Text('Your life, in view.', style: _headline(context)),
                  const SizedBox(height: 8),
                  Text('A snapshot of what you have saved.',
                      style: TextStyle(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 22),
                  _panel(context,
                      color: cs.primaryContainer,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('TOTAL SAVED ITEMS',
                                style: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 12),
                            Text('${all.length}',
                                style: TextStyle(
                                    fontSize: 48,
                                    height: 1,
                                    fontWeight: FontWeight.w800,
                                    color: cs.primary)),
                            const SizedBox(height: 7),
                            Text('$pages spaces keep them connected'),
                          ])),
                  const SizedBox(height: 11),
                  Row(children: [
                    Expanded(
                        child: _insightCard(context, Icons.description_outlined,
                            '$documents', 'Documents')),
                    const SizedBox(width: 9),
                    Expanded(
                        child: _insightCard(
                            context,
                            Icons.auto_stories_outlined,
                            '$memories',
                            'Memories')),
                  ]),
                  _label(context, 'Task progress'),
                  _panel(context,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$completed of ${tasks.length} completed',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 14),
                            LinearProgressIndicator(
                                value: progress,
                                minHeight: 9,
                                borderRadius: BorderRadius.circular(20)),
                            const SizedBox(height: 10),
                            Text(
                                tasks.isEmpty
                                    ? 'Add a task to start tracking progress.'
                                    : '${(progress * 100).round()}% complete',
                                style: TextStyle(color: cs.onSurfaceVariant)),
                          ])),
                ]));
      });

  Widget _insightCard(
          BuildContext c, IconData icon, String value, String label) =>
      _panel(c,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: Theme.of(c).colorScheme.primary),
            const SizedBox(height: 16),
            Text(value,
                style:
                    const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
            Text(label, style: Theme.of(c).textTheme.bodySmall),
          ]));
}

const _tones = [
  Color(0xffeee2ff),
  Color(0xffe1e5ff),
  Color(0xffffe7d8),
  Color(0xffe7f4ef),
  Color(0xffffe6f5)
];
Color _tone(String key) =>
    _tones[key.codeUnits.fold<int>(0, (a, b) => a + b) % _tones.length];
Color _surface(BuildContext c) => Theme.of(c).colorScheme.surfaceContainer;
TextStyle? _headline(BuildContext c) => Theme.of(c)
    .textTheme
    .headlineMedium
    ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1.7, height: 1.08);
Widget _label(BuildContext c, String s,
        {String? action, VoidCallback? onTap}) =>
    Padding(
        padding: const EdgeInsets.only(top: 27, bottom: 13),
        child: Row(children: [
          Expanded(
              child: Text(s,
                  style: Theme.of(c)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800))),
          if (action != null) TextButton(onPressed: onTap, child: Text(action))
        ]));
Widget _panel(BuildContext c,
        {required Widget child,
        VoidCallback? onTap,
        Color? color,
        EdgeInsets padding = const EdgeInsets.all(16)}) =>
    TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.maybeOf(c)?.disableAnimations == true
            ? Duration.zero
            : const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (context, value, content) => Opacity(
            opacity: value,
            child: Transform.translate(
                offset: Offset(0, 9 * (1 - value)), child: content)),
        child: Material(
            color: color ?? _surface(c),
            borderRadius: BorderRadius.circular(21),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: onTap, child: Padding(padding: padding, child: child))));
Widget _mini(BuildContext c, IconData icon, String title, String value,
        VoidCallback action) =>
    _panel(c,
        onTap: action,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 21, color: Theme.of(c).colorScheme.primary),
          const SizedBox(height: 13),
          Text(value,
              style: Theme.of(c)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          Text(title, style: Theme.of(c).textTheme.bodySmall)
        ]));
Widget _pageCard(BuildContext c, Entry e, int count, VoidCallback open) {
  final dark = Theme.of(c).brightness == Brightness.dark;
  final tone = _tone(e.id);
  final icon = e.title.toLowerCase().contains('travel')
      ? Icons.flight_outlined
      : e.title.toLowerCase().contains('study') ||
              e.title.toLowerCase().contains('university')
          ? Icons.school_outlined
          : e.title.toLowerCase().contains('device')
              ? Icons.laptop_mac_outlined
              : e.title.toLowerCase().contains('personal')
                  ? Icons.favorite_border
                  : Icons.folder_outlined;
  return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
          onTap: open,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: dark
                          ? [const Color(0xff242139), const Color(0xff363050)]
                          : [tone.withValues(alpha: .82), tone])),
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(icon,
                              size: 30,
                              color: dark
                                  ? const Color(0xffbd9aff)
                                  : const Color(0xff6042c2)),
                          const Spacer(),
                          Icon(Icons.more_horiz,
                              size: 18,
                              color: Theme.of(c).colorScheme.onSurfaceVariant)
                        ]),
                        const Spacer(),
                        Text(e.title.isEmpty ? 'Untitled' : e.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                letterSpacing: -.35)),
                        const SizedBox(height: 5),
                        Text('$count items${e.favorite ? ' · Favorite' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(c).textTheme.bodySmall),
                      ])))));
}

class WorkspaceHome extends StatelessWidget {
  final Vault vault;
  final ValueChanged<Entry> open;
  final VoidCallback capture,
      note,
      task,
      profile,
      search,
      pages,
      agenda,
      finance,
      timeline,
      inbox;
  final bool dark;
  final ValueChanged<bool> onTheme;
  const WorkspaceHome(
      {super.key,
      required this.vault,
      required this.open,
      required this.capture,
      required this.note,
      required this.task,
      required this.profile,
      required this.dark,
      required this.onTheme,
      required this.search,
      required this.pages,
      required this.agenda,
      required this.finance,
      required this.timeline,
      required this.inbox});

  @override
  Widget build(BuildContext c) {
    final all = vault.entries.where((e) => !vault.isPrivate(e)).toList();
    final spaces = all.where((e) => e.kind == 'Page').toList();
    final upcoming = all
        .where((e) => dueKinds.contains(e.kind) && e.due > 0 && !e.done)
        .toList()
      ..sort((a, b) => a.due.compareTo(b.due));
    final inboxCount =
        all.where((e) => e.kind != 'Page' && e.page.isEmpty).length;
    final favorites = all.where((e) => e.favorite).take(3).toList();
    final recent = all.where((e) => e.kind != 'Page').take(3).toList();
    final cs = Theme.of(c).colorScheme;
    final dark = Theme.of(c).brightness == Brightness.dark;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : (hour < 17 ? 'Good Afternoon' : 'Good Evening');
    const name = ownerName;
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 100),
        children: [
          Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('$greeting,',
                      style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(c)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontSize: 27, height: 1.05)),
                ])),
            IconButton.filledTonal(
                tooltip: dark ? 'Light mode' : 'Dark mode',
                onPressed: () => onTheme(!dark),
                icon: Icon(
                    dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                    size: 20)),
            const SizedBox(width: 7),
            Material(
                color: cs.primaryContainer,
                shape: const CircleBorder(),
                child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: profile,
                    child: SizedBox(
                        width: 46,
                        height: 46,
                        child: Center(
                            child: Text(name.substring(0, 1).toUpperCase(),
                                style: TextStyle(
                                    color: cs.primary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800)))))),
          ]),
          const SizedBox(height: 24),
          Material(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(17),
              child: InkWell(
                  onTap: search,
                  borderRadius: BorderRadius.circular(17),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 15, vertical: 14),
                      child: Row(children: [
                        Icon(Icons.search_rounded, size: 20, color: cs.primary),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text('Search everything...',
                                style: TextStyle(
                                    color: cs.onSurfaceVariant, fontSize: 13))),
                        Icon(Icons.tune_rounded,
                            size: 18, color: cs.onSurfaceVariant),
                      ])))),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
                child: _shortcut(c, Icons.folder_rounded, 'Spaces',
                    const Color(0xff7958ee), pages)),
            const SizedBox(width: 8),
            Expanded(
                child: _shortcut(c, Icons.bar_chart_rounded, 'Finance',
                    const Color(0xff29bf99), finance)),
            const SizedBox(width: 8),
            Expanded(
                child: _shortcut(c, Icons.check_box_outlined, 'Tasks',
                    const Color(0xff9b68ed), agenda)),
            const SizedBox(width: 8),
            Expanded(
                child: _shortcut(c, Icons.edit_note_rounded, 'Notes',
                    const Color(0xffffad44), note)),
          ]),
          const SizedBox(height: 22),
          Semantics(
              button: true,
              label: 'Explore your spaces',
              child: GestureDetector(
                  onTap: pages,
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: SizedBox(
                          height: 158,
                          child: Stack(children: [
                            const Positioned.fill(child: MountainArt()),
                            Positioned.fill(
                                child: DecoratedBox(
                                    decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                  Colors.transparent,
                                  const Color(0xff14154d).withValues(alpha: .86)
                                ])))),
                            Positioned(
                                left: 18,
                                right: 18,
                                bottom: 17,
                                child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                            const Text('Stay organized',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 17,
                                                    fontWeight:
                                                        FontWeight.w800)),
                                            const SizedBox(height: 3),
                                            Text(
                                                spaces.isEmpty
                                                    ? 'Create a space for what matters.'
                                                    : '${spaces.length} spaces keep your life in view.',
                                                style: const TextStyle(
                                                    color: Color(0xffe8dcff),
                                                    fontSize: 11)),
                                          ])),
                                      Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: .2),
                                              shape: BoxShape.circle),
                                          child: const Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 19,
                                              color: Colors.white)),
                                    ])),
                          ]))))),
          _label(c, 'Today', action: 'View all', onTap: agenda),
          if (upcoming.isEmpty)
            _panel(c,
                onTap: task,
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                          color: cs.primaryContainer,
                          borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.checklist_rounded, color: cs.primary)),
                  const SizedBox(width: 11),
                  const Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('A clear day ahead',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 13)),
                        Text('Add a task to start your plan.',
                            style: TextStyle(fontSize: 11)),
                      ])),
                  Icon(Icons.add_rounded, color: cs.primary),
                ]))
          else
            for (final e in upcoming.take(2))
              EntryTile(entry: e, onTap: () => open(e)),
          _label(c, 'Quick access', action: 'See all', onTap: pages),
          Row(children: [
            Expanded(
                child: _quickCard(c, Icons.inbox_outlined, 'Inbox',
                    '$inboxCount items', inbox)),
            const SizedBox(width: 9),
            Expanded(
                child: _quickCard(c, Icons.auto_stories_outlined, 'Memories',
                    'View timeline', timeline)),
          ]),
          _label(c, 'Your spaces', action: 'View all', onTap: pages),
          if (spaces.isEmpty)
            _panel(c,
                onTap: capture,
                child: const Row(children: [
                  Icon(Icons.add_circle_outline),
                  SizedBox(width: 10),
                  Expanded(child: Text('Create your first space'))
                ])),
          if (spaces.isNotEmpty)
            GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 9,
                mainAxisSpacing: 9,
                childAspectRatio: 1.13,
                children: [
                  for (final e in spaces.take(4))
                    _pageCard(c, e, all.where((x) => x.page == e.id).length,
                        () => open(e)),
                ]),
          if (favorites.isNotEmpty) ...[
            _label(c, 'Pinned for you'),
            for (final e in favorites)
              EntryTile(entry: e, onTap: () => open(e)),
          ],
          if (recent.isNotEmpty) ...[
            _label(c, 'Recently saved'),
            for (final e in recent) EntryTile(entry: e, onTap: () => open(e)),
          ],
          _label(c, 'On your radar', action: 'Calendar', onTap: agenda),
          if (upcoming.isEmpty)
            _panel(c,
                onTap: agenda,
                child: Row(children: [
                  Icon(Icons.check_circle_outline, color: cs.primary),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('All clear. Nothing due yet.'))
                ])),
          for (final e in upcoming.take(3))
            EntryTile(entry: e, onTap: () => open(e)),
        ]);
  }

  Widget _shortcut(BuildContext c, IconData icon, String label, Color tone,
      VoidCallback action) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    return Material(
        color: dark ? const Color(0xff19172b) : const Color(0xfff1efff),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
            onTap: action,
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
                height: 82,
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: tone, size: 25),
                      const SizedBox(height: 9),
                      Text(label,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w800))
                    ]))));
  }

  Widget _quickCard(BuildContext c, IconData icon, String label, String detail,
      VoidCallback action) {
    final cs = Theme.of(c).colorScheme;
    return _panel(c,
        onTap: action,
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: cs.primary, size: 20)),
          const SizedBox(height: 17),
          Text(label,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 3),
          Text(detail,
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
        ]));
  }
}

class WorkspacePages extends StatefulWidget {
  final Vault vault;
  final ValueChanged<Entry> open;
  final VoidCallback create, inbox;
  final ValueChanged<String> createTemplate;
  const WorkspacePages(
      {super.key,
      required this.vault,
      required this.open,
      required this.create,
      required this.createTemplate,
      required this.inbox});
  @override
  State<WorkspacePages> createState() => _WorkspacePagesState();
}

class _WorkspacePagesState extends State<WorkspacePages> {
  String filter = 'All', sort = 'Recent', query = '';
  bool grid = true;
  @override
  Widget build(BuildContext c) {
    final all =
        widget.vault.entries.where((e) => !widget.vault.isPrivate(e)).toList();
    final pages = all
        .where((e) =>
            e.kind == 'Page' &&
            (filter != 'Favorites' || e.favorite) &&
            e.matches(query))
        .toList();
    if (sort == 'Name') {
      pages.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    }
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
        children: [
          Text('Your spaces', style: _headline(c)),
          const SizedBox(height: 8),
          Text(
              '${all.where((e) => e.kind == 'Page').length} pages to make your own.'),
          const SizedBox(height: 18),
          TextField(
              onChanged: (x) => setState(() => query = x),
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Find a page')),
          const SizedBox(height: 12),
          Row(children: [
            for (final f in ['All', 'Favorites'])
              Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                      label: Text(f),
                      selected: filter == f,
                      onSelected: (_) => setState(() => filter = f))),
            const Spacer(),
            PopupMenuButton<String>(
                tooltip: 'Sort pages',
                initialValue: sort,
                onSelected: (s) => setState(() => sort = s),
                itemBuilder: (_) => const [
                      PopupMenuItem(
                          value: 'Recent', child: Text('Recently updated')),
                      PopupMenuItem(value: 'Name', child: Text('Name A–Z'))
                    ],
                icon: const Icon(Icons.sort)),
            IconButton(
                tooltip: 'Change layout',
                onPressed: () => setState(() => grid = !grid),
                icon: Icon(
                    grid ? Icons.view_list_outlined : Icons.grid_view_outlined))
          ]),
          const SizedBox(height: 8),
          if (pages.isEmpty &&
              query.isEmpty &&
              all.every((e) => e.kind != 'Page')) ...[
            Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 12),
                child: Text('Start with a space',
                    style: Theme.of(c)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800))),
            GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.04,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  _starterCard(c, 'University', Icons.school_outlined,
                      const Color(0xff9a60eb)),
                  _starterCard(c, 'My Devices', Icons.laptop_mac_outlined,
                      const Color(0xff4a9ed6)),
                  _starterCard(c, 'Travel', Icons.flight_outlined,
                      const Color(0xff4d92ed)),
                  _starterCard(c, 'Personal Life', Icons.favorite_border,
                      const Color(0xffe572a9)),
                ]),
            const SizedBox(height: 12),
          ] else if (pages.isEmpty)
            const Padding(
                padding: EdgeInsets.all(12),
                child: Text('No matching spaces.')),
          if (grid)
            GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.13,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  for (final e in pages)
                    _pageCard(c, e, all.where((x) => x.page == e.id).length,
                        () => widget.open(e))
                ])
          else
            for (final e in pages)
              EntryTile(entry: e, onTap: () => widget.open(e)),
          const SizedBox(height: 12),
          FilledButton.icon(
              onPressed: widget.create,
              icon: const Icon(Icons.add),
              label: const Text('Create a space')),
          _label(c, 'Unorganized'),
          _panel(c,
              onTap: widget.inbox,
              child: Row(children: [
                const Icon(Icons.inbox_outlined),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                        'Inbox · ${all.where((e) => e.kind != 'Page' && e.page.isEmpty).length} items')),
                const Icon(Icons.chevron_right)
              ]))
        ]);
  }

  Widget _starterCard(BuildContext c, String title, IconData icon, Color tone) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    return Material(
        color: dark ? const Color(0xff201d34) : tone.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
            onTap: () => widget.createTemplate(title),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(icon, color: tone, size: 30),
                        const Spacer(),
                        Icon(Icons.add_rounded,
                            color: Theme.of(c).colorScheme.onSurfaceVariant,
                            size: 18)
                      ]),
                      const Spacer(),
                      Text(title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 3),
                      Text('Create space',
                          style: TextStyle(
                              color: Theme.of(c).colorScheme.onSurfaceVariant,
                              fontSize: 11))
                    ]))));
  }
}

class AgendaScreen extends StatefulWidget {
  final Vault vault;
  final ValueChanged<Entry> open;
  final VoidCallback add;
  const AgendaScreen(
      {super.key, required this.vault, required this.open, required this.add});
  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? selected;
  bool showDone = false;
  bool same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: widget.vault,
      builder: (c, _) {
        final items = widget.vault.entries
            .where((e) =>
                !widget.vault.isPrivate(e) &&
                dueKinds.contains(e.kind) &&
                e.due > 0)
            .toList()
          ..sort((a, b) => a.due.compareTo(b.due));
        final first = month.weekday - 1,
            last = DateTime(month.year, month.month + 1, 0).day;
        final visible = items
            .where((e) =>
                (showDone || !e.done) &&
                (selected == null ||
                    same(
                        DateTime.fromMillisecondsSinceEpoch(e.due), selected!)))
            .toList();
        return Scaffold(
            appBar: AppBar(title: const Text('Calendar')),
            floatingActionButton: FloatingActionButton(
                onPressed: widget.add, child: const Icon(Icons.add)),
            body: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                children: [
                  Text('Your schedule at a glance',
                      style: TextStyle(
                          color: Theme.of(c).colorScheme.onSurfaceVariant,
                          fontSize: 12)),
                  const SizedBox(height: 14),
                  _panel(c,
                      child: Column(children: [
                        Row(children: [
                          IconButton(
                              onPressed: () => setState(() {
                                    month =
                                        DateTime(month.year, month.month - 1);
                                    selected = null;
                                  }),
                              icon: const Icon(Icons.chevron_left)),
                          Expanded(
                              child: Text(DateFormat('MMMM yyyy').format(month),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700))),
                          IconButton(
                              onPressed: () => setState(() {
                                    month =
                                        DateTime(month.year, month.month + 1);
                                    selected = null;
                                  }),
                              icon: const Icon(Icons.chevron_right))
                        ]),
                        GridView.count(
                            crossAxisCount: 7,
                            childAspectRatio: 1.42,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              for (final d in [
                                'M',
                                'T',
                                'W',
                                'T',
                                'F',
                                'S',
                                'S'
                              ])
                                Center(
                                    child: Text(d,
                                        style:
                                            Theme.of(c).textTheme.bodySmall)),
                              for (var n = 0; n < first; n++) const SizedBox(),
                              for (var n = 1; n <= last; n++)
                                InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => setState(() => selected =
                                        DateTime(month.year, month.month, n)),
                                    child: Container(
                                        decoration: BoxDecoration(
                                            color: same(
                                                    selected ?? DateTime.now(),
                                                    DateTime(month.year,
                                                        month.month, n))
                                                ? Theme.of(c)
                                                    .colorScheme
                                                    .primary
                                                : null,
                                            borderRadius:
                                                BorderRadius.circular(14)),
                                        child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text('$n',
                                                  style: TextStyle(
                                                      color: same(
                                                              selected ??
                                                                  DateTime
                                                                      .now(),
                                                              DateTime(
                                                                  month.year,
                                                                  month.month,
                                                                  n))
                                                          ? Theme.of(c)
                                                              .colorScheme
                                                              .onPrimary
                                                          : null,
                                                      fontWeight:
                                                          FontWeight.w700)),
                                              if (items.any((e) =>
                                                  same(
                                                      DateTime
                                                          .fromMillisecondsSinceEpoch(
                                                              e.due),
                                                      DateTime(month.year,
                                                          month.month, n)) &&
                                                  !e.done))
                                                Icon(Icons.circle,
                                                    size: 5,
                                                    color: Theme.of(c)
                                                        .colorScheme
                                                        .primary)
                                            ])))
                            ])
                      ])),
                  _label(
                      c,
                      selected == null
                          ? 'All upcoming & overdue'
                          : DateFormat('d MMMM').format(selected!),
                      action: 'All dates',
                      onTap: () => setState(() => selected = null)),
                  SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Include completed'),
                      value: showDone,
                      onChanged: (x) => setState(() => showDone = x)),
                  if (visible.isEmpty)
                    const Text('No reminders for this selection.'),
                  for (final e in visible)
                    EntryTile(entry: e, onTap: () => widget.open(e))
                ]));
      });
}

class TimelineScreen extends StatefulWidget {
  final Vault vault;
  final ValueChanged<Entry> open;
  const TimelineScreen({super.key, required this.vault, required this.open});
  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  bool memories = false;
  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: widget.vault,
      builder: (c, _) {
        final items = widget.vault.entries
            .where((e) =>
                !widget.vault.isPrivate(e) &&
                (!memories || ['Photo', 'Video', 'Memory'].contains(e.kind)))
            .toList()
          ..sort((a, b) => b.created.compareTo(a.created));
        final groups = <String, List<Entry>>{};
        for (final e in items) {
          groups
              .putIfAbsent(
                  DateFormat('MMMM yyyy')
                      .format(DateTime.fromMillisecondsSinceEpoch(e.created)),
                  () => [])
              .add(e);
        }
        return Scaffold(
            appBar: AppBar(title: const Text('Timeline')),
            body: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                children: [
                  Text('Life in moments.', style: _headline(c)),
                  const SizedBox(height: 16),
                  Row(children: [
                    ChoiceChip(
                        label: const Text('All activity'),
                        selected: !memories,
                        onSelected: (_) => setState(() => memories = false)),
                    const SizedBox(width: 8),
                    ChoiceChip(
                        label: const Text('Memories'),
                        selected: memories,
                        onSelected: (_) => setState(() => memories = true))
                  ]),
                  if (items.isEmpty)
                    const Text('Your timeline begins with your first capture.'),
                  for (final g in groups.entries) ...[
                    _label(c, g.key),
                    for (final e in g.value)
                      EntryTile(entry: e, onTap: () => widget.open(e))
                  ]
                ]));
      });
}

class InboxScreen extends StatelessWidget {
  final Vault vault;
  final ValueChanged<Entry> open;
  const InboxScreen({super.key, required this.vault, required this.open});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: vault,
      builder: (c, _) {
        final items = vault.entries
            .where((e) =>
                !vault.isPrivate(e) && e.kind != 'Page' && e.page.isEmpty)
            .toList();
        return Scaffold(
            appBar: AppBar(title: const Text('Inbox')),
            body: ListView(padding: const EdgeInsets.all(20), children: [
              Text('Organize later.', style: _headline(c)),
              const SizedBox(height: 8),
              const Text('Move quick captures to a related page.'),
              const SizedBox(height: 20),
              if (items.isEmpty) const Text('Your inbox is clear.'),
              for (final e in items)
                Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _panel(c,
                        child: Row(children: [
                          Expanded(
                              child: InkWell(
                                  onTap: () => open(e),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(e.title,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600)),
                                        Text(e.kind)
                                      ]))),
                          IconButton(
                              tooltip: 'Move to page',
                              icon: const Icon(Icons.drive_file_move_outlined),
                              onPressed: () async {
                                final pages = vault.entries
                                    .where((x) =>
                                        x.kind == 'Page' && !vault.isPrivate(x))
                                    .toList();
                                final target = await showModalBottomSheet<
                                        String>(
                                    context: c,
                                    showDragHandle: true,
                                    builder: (b) => SafeArea(
                                            child: ListView(
                                                shrinkWrap: true,
                                                children: [
                                              if (pages.isEmpty)
                                                const ListTile(
                                                    title: Text(
                                                        'Create a page first')),
                                              for (final x in pages)
                                                ListTile(
                                                    leading: const Icon(
                                                        Icons.folder_outlined),
                                                    title: Text(x.title),
                                                    onTap: () =>
                                                        Navigator.pop(b, x.id))
                                            ])));
                                if (target != null) {
                                  final current = vault.get(e.id),
                                      page = vault.get(target);
                                  if (current == null ||
                                      page == null ||
                                      vault.isPrivate(current) ||
                                      vault.isPrivate(page)) {
                                    return;
                                  }
                                  try {
                                    await vault
                                        .save(current.copy({'page': target}));
                                    if (c.mounted) {
                                      message(c, 'Moved to ${page.title}');
                                    }
                                  } catch (err) {
                                    if (c.mounted) message(c, err);
                                  }
                                }
                              })
                        ])))
            ]));
      });
}

class FinanceDashboard extends StatefulWidget {
  final Vault vault;
  final ValueChanged<Entry> open;
  final ValueChanged<String> add;
  const FinanceDashboard(
      {super.key, required this.vault, required this.open, required this.add});
  @override
  State<FinanceDashboard> createState() => _FinanceDashboardState();
}

class _FinanceDashboardState extends State<FinanceDashboard> {
  String? currency;
  bool monthly = true;
  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: widget.vault,
      builder: (c, _) {
        final all = widget.vault.entries
            .where((e) =>
                !widget.vault.isPrivate(e) && financeKinds.contains(e.kind))
            .toList();
        final currencies = all.map((e) => e.currency).toSet().toList()..sort();
        final cur = currencies.contains(currency)
            ? currency!
            : (currencies.isEmpty ? 'PKR' : currencies.first);
        final now = DateTime.now();
        final items = all.where((e) {
          final d = DateTime.fromMillisecondsSinceEpoch(e.created);
          return e.currency == cur &&
              (!monthly || (d.year == now.year && d.month == now.month));
        }).toList();
        double sum(List<String> ks) => items
            .where((e) => ks.contains(e.kind))
            .fold(0.0, (a, e) => a + e.amount);
        final income = sum(['Income']),
            spend = sum(['Expense', 'Payment']),
            budget = sum(['Budget']);
        final fmt = NumberFormat.decimalPattern();
        return Scaffold(
            appBar: AppBar(title: const Text('Finance')),
            body: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                children: [
                  const SizedBox(height: 2),
                  Row(children: [
                    ChoiceChip(
                        label: const Text('This month'),
                        selected: monthly,
                        onSelected: (_) => setState(() => monthly = true)),
                    const SizedBox(width: 7),
                    ChoiceChip(
                        label: const Text('All time'),
                        selected: !monthly,
                        onSelected: (_) => setState(() => monthly = false)),
                    const Spacer(),
                    DropdownButton<String>(
                        value: cur,
                        underline: const SizedBox.shrink(),
                        items: [
                          for (final x
                              in currencies.isEmpty ? ['PKR'] : currencies)
                            DropdownMenuItem(value: x, child: Text(x))
                        ],
                        onChanged: (x) => setState(() => currency = x))
                  ]),
                  const SizedBox(height: 17),
                  Container(
                      height: 164,
                      padding: const EdgeInsets.all(19),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xff26388e),
                                Color(0xff7847db),
                                Color(0xff4d27b4)
                              ])),
                      child: Stack(children: [
                        const Positioned(
                            right: 1,
                            top: 7,
                            child: Icon(Icons.account_balance_wallet_rounded,
                                size: 62, color: Color(0x66ffffff))),
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('TOTAL BALANCE',
                                  style: TextStyle(
                                      color: Color(0xffe4dcff),
                                      fontSize: 10,
                                      letterSpacing: 1.3,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 9),
                              Text('$cur ${fmt.format(income - spend)}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'SpaceGrotesk',
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1)),
                              const Spacer(),
                              Text(
                                  'Income ${fmt.format(income)}  ·  Outflow ${fmt.format(spend)}',
                                  style: const TextStyle(
                                      color: Color(0xffe9dcff), fontSize: 11)),
                            ])
                      ])),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: _mini(c, Icons.south_west, 'Record income', '+',
                            () => widget.add('Income'))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _mini(c, Icons.north_east, 'Record expense', '+',
                            () => widget.add('Expense')))
                  ]),
                  _label(c, 'Spending breakdown'),
                  _panel(c,
                      child: Row(children: [
                        SizedBox(
                            width: 108,
                            height: 108,
                            child:
                                Stack(alignment: Alignment.center, children: [
                              SizedBox.expand(
                                  child: CircularProgressIndicator(
                                      value: spend == 0
                                          ? 0
                                          : (sum(['Expense']) / spend)
                                              .clamp(0.0, 1.0),
                                      strokeWidth: 12,
                                      strokeCap: StrokeCap.round,
                                      backgroundColor: const Color(0xffd4c7f3),
                                      color: Theme.of(c).colorScheme.primary)),
                              Column(mainAxisSize: MainAxisSize.min, children: [
                                Text(cur,
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: Theme.of(c)
                                            .colorScheme
                                            .onSurfaceVariant)),
                                Text(fmt.format(spend),
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800))
                              ])
                            ])),
                        const SizedBox(width: 20),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              _breakdownLine(
                                  c,
                                  'Expenses',
                                  fmt.format(sum(['Expense'])),
                                  Theme.of(c).colorScheme.primary),
                              const SizedBox(height: 11),
                              _breakdownLine(
                                  c,
                                  'Payments',
                                  fmt.format(sum(['Payment'])),
                                  const Color(0xff8fbcff)),
                            ]))
                      ])),
                  _label(c, 'Budget overview',
                      action: 'Add budget', onTap: () => widget.add('Budget')),
                  _panel(c,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(budget > 0
                                ? '$cur ${fmt.format(spend)} of ${fmt.format(budget)}'
                                : 'No budget set'),
                            const SizedBox(height: 12),
                            LinearProgressIndicator(
                                value: budget > 0
                                    ? (spend / budget)
                                        .clamp(0.0, 1.0)
                                        .toDouble()
                                    : 0),
                            const SizedBox(height: 8),
                            Text(budget > 0
                                ? '${fmt.format(budget - spend)} remaining (recorded totals)'
                                : 'Create a budget to track spending.')
                          ])),
                  _label(c, 'Other records'),
                  for (final k in [
                    'Subscription',
                    'Money owed',
                    'Money lent',
                    'Payment'
                  ])
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(k),
                        subtitle: Text('$cur ${fmt.format(sum([k]))}'),
                        trailing: IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () => widget.add(k))),
                  _label(c, 'Transactions'),
                  if (items.isEmpty) const Text('No records in this period.'),
                  for (final e in items)
                    EntryTile(entry: e, onTap: () => widget.open(e))
                ]));
      });

  Widget _breakdownLine(
          BuildContext c, String label, String value, Color color) =>
      Row(children: [
        Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 11))),
        Text(value,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800))
      ]);
}
