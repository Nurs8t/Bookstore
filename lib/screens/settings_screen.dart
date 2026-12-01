import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../blocs/auth/auth_cubit.dart';
import '../blocs/orders/orders_cubit.dart';
import '../models/delivery_info.dart';
import '../models/note_item.dart';
import '../providers/notes_provider.dart';
import '../providers/settings_provider.dart';
import '../services/biometric_service.dart';
import '../services/database_helper.dart';
import '../services/delivery_store.dart';
import '../services/session_store.dart';
import '../utils/app_theme.dart';

/// Баптаулар мен оқу жазбалары (Offline-First Settings & Notes Vault).
/// Барлығы shared_preferences-те сақталады және қолданбаны толық жауып
/// ашқанда (cold restart) бірден қалпына келеді.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _nameController;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final name = context.read<SettingsProvider>().displayName;
    _nameController = TextEditingController(
      text: name == SettingsProvider.defaultName ? '' : name,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    FocusScope.of(context).unfocus();
    await context.read<SettingsProvider>().setDisplayName(_nameController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(content: Text('Ат сақталды ✓')));
  }

  Future<void> _addNote() async {
    final text = _noteController.text;
    if (text.trim().isEmpty) return;
    await context.read<NotesProvider>().add(text);
    _noteController.clear();
  }

  Future<void> _deleteNote(NoteItem note) async {
    final notes = context.read<NotesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final removed = await notes.delete(note.id);
    if (removed == null) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text('«${note.title}» өшірілді'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () => notes.restore(removed.$1, removed.$2),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final notesProvider = context.watch<NotesProvider>();
    final notes = notesProvider.notes;

    return Scaffold(
      appBar: AppBar(title: const Text('Баптаулар мен жазбалар')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ---------- Тақырып (header): сақталған ат ----------
              _HeaderCard(
                name: settings.displayName,
                notesCount: notes.length,
                doneCount: notesProvider.doneCount,
              ),
              const SizedBox(height: 16),

              // ---------- 1. Қараңғы тақырып ----------
              _Section(
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      settings.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                      color: context.accent,
                    ),
                    title: const Text('Қараңғы тақырып'),
                    subtitle: const Text('Қолданбаны қайта ашқанда да сақталады'),
                    value: settings.isDarkMode,
                    onChanged: settings.setDarkMode,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ---------- Қаріп өлшемі ----------
              const _SectionTitle('Қаріп өлшемі'),
              _Section(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Row(
                      children: [
                        Icon(Icons.text_fields, color: context.accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            settings.textSize.label,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Slider(
                    value: settings.textSize.index.toDouble(),
                    min: 0,
                    max: (AppTextSize.values.length - 1).toDouble(),
                    divisions: AppTextSize.values.length - 1,
                    label: settings.textSize.label,
                    onChanged: (v) => settings.setTextSize(AppTextSize.values[v.round()]),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Text(
                      'Кітап — білім бұлағы. Мәтін осы өлшемде көрінеді.',
                      style: TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ---------- Secure Vault: шифрланған сессия токені ----------
              const _SectionTitle('Қауіпсіз қойма'),
              const _SecureVaultCard(),
              const SizedBox(height: 16),

              // ---------- 2. Көрсетілетін ат ----------
              const _SectionTitle('Көрсетілетін ат'),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameController,
                      textInputAction: TextInputAction.done,
                      textCapitalization: TextCapitalization.words,
                      onSubmitted: (_) => _saveName(),
                      decoration: const InputDecoration(
                        hintText: 'Атыңызды жазыңыз',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _saveName,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Сақтау'),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ---------- Деректер: кэш, тарих, сақталған мекенжай ----------
              const _SectionTitle('Деректер'),
              const _DataCard(),
              const SizedBox(height: 24),

              // ---------- 3. Оқу жазбалары ----------
              const _SectionTitle('Оқу жазбалары'),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _noteController,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addNote(),
                      decoration: const InputDecoration(
                        hintText: 'Мысалы: «Абай жолын» оқып шығу',
                        prefixIcon: Icon(Icons.edit_note),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    tooltip: 'Жазба қосу',
                    onPressed: _addNote,
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      fixedSize: const Size(56, 56),
                    ),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (notes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: [
                      Icon(Icons.sticky_note_2_outlined, size: 56, color: Colors.brown.shade300),
                      const SizedBox(height: 8),
                      Text(
                        'Жазба әлі жоқ. Оқығыңыз келетін кітапты жазып көріңіз.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                )
              else
                _Section(
                  children: [
                    for (final note in notes)
                      _NoteTile(
                        key: ValueKey(note.id),
                        note: note,
                        onToggle: () => notesProvider.toggle(note.id),
                        onDelete: () => _deleteNote(note),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Жергілікті деректерді басқару: офлайн кэш, тапсырыстар тарихы, сақталған мекенжай.
/// Өшіру алдында растау сұралады — бұл әрекеттерді қайтару мүмкін емес.
class _DataCard extends StatefulWidget {
  const _DataCard();

  @override
  State<_DataCard> createState() => _DataCardState();
}

class _DataCardState extends State<_DataCard> {
  final _db = DatabaseHelper.instance;
  final _deliveryStore = DeliveryStore();

  int? _cachedBooks; // null — әлі оқылмады немесе оқу мүмкін болмады
  DeliveryInfo? _savedDelivery;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    int? cached;
    DeliveryInfo? delivery;
    try {
      cached = (await _db.tableCounts())[DatabaseHelper.tableCache];
    } catch (e) {
      debugPrint('Кэш көлемін оқу мүмкін болмады: $e');
    }
    try {
      delivery = await _deliveryStore.read();
    } catch (e) {
      debugPrint('Сақталған мекенжайды оқу мүмкін болмады: $e');
    }
    if (!mounted) return;
    setState(() {
      _cachedBooks = cached;
      _savedDelivery = delivery;
    });
  }

  Future<bool> _confirm(String title, String message) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Жоқ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Иә, өшіру')),
        ],
      ),
    );
    return ok == true;
  }

  /// Ортақ үлгі: растау → әрекет → хабар → қайта оқу.
  Future<void> _run(String title, String message, Future<void> Function() action, String done) async {
    if (!await _confirm(title, message)) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: const Text('Өшіру мүмкін болмады. Қайталап көріңіз.'),
      ));
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersCubit>().state.count;
    final cached = _cachedBooks;
    final delivery = _savedDelivery;

    return _Section(
      children: [
        ListTile(
          leading: Icon(Icons.cloud_off_outlined, color: context.accent),
          title: const Text('Офлайн кэш'),
          subtitle: Text(cached == null ? '—' : (cached == 0 ? 'Бос' : '$cached кітап сақталған')),
          trailing: TextButton(
            onPressed: (cached ?? 0) == 0
                ? null
                : () => _run(
                      'Кэшті тазалау',
                      'Интернетсіз каталог ашылмайды, келесі жолы кітаптар серверден қайта жүктеледі.',
                      _db.clearBooksCache,
                      'Кэш тазаланды',
                    ),
            child: const Text('Тазалау'),
          ),
        ),
        const Divider(height: 1),
        ListTile(
          leading: Icon(Icons.receipt_long_outlined, color: context.accent),
          title: const Text('Тапсырыстар тарихы'),
          subtitle: Text(orders == 0 ? 'Бос' : '$orders тапсырыс'),
          trailing: TextButton(
            onPressed: orders == 0
                ? null
                : () => _run(
                      'Тарихты тазалау',
                      '$orders тапсырыс біржола өшіріледі. Бұл әрекетті қайтару мүмкін емес.',
                      context.read<OrdersCubit>().clearHistory,
                      'Тапсырыстар тарихы тазаланды',
                    ),
            child: const Text('Тазалау'),
          ),
        ),
        const Divider(height: 1),
        ListTile(
          leading: Icon(Icons.home_outlined, color: context.accent),
          title: const Text('Сақталған мекенжай'),
          subtitle: Text(
            delivery == null ? 'Жоқ' : '${delivery.formattedPhone}\n${delivery.destination}',
          ),
          isThreeLine: delivery != null,
          trailing: TextButton(
            onPressed: delivery == null
                ? null
                : () => _run(
                      'Мекенжайды ұмыту',
                      'Телефон мен мекенжай шифрланған қоймадан өшіріледі.',
                      _deliveryStore.clear,
                      'Мекенжай өшірілді',
                    ),
            child: const Text('Ұмыту'),
          ),
        ),
      ],
    );
  }
}

/// Secure Vault: Keychain (iOS) / KeyStore (Android) ішіндегі сессия токені.
/// Кіру/шығу кезінде (AuthCubit күйі өзгергенде) қайта оқылады.
class _SecureVaultCard extends StatefulWidget {
  const _SecureVaultCard();

  @override
  State<_SecureVaultCard> createState() => _SecureVaultCardState();
}

class _SecureVaultCardState extends State<_SecureVaultCard> {
  AuthState? _lastAuth;
  late Future<Session?> _session;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    // Тек кіру/шығу болғанда қоймадан қайта оқимыз (әр қайта сызуда емес).
    if (auth != _lastAuth) {
      _lastAuth = auth;
      _session = SessionStore().read().catchError((_) => null);
    }

    return _Section(
      children: [
        FutureBuilder<Session?>(
          future: _session,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const ListTile(
                leading: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                title: Text('Қойма оқылуда...'),
              );
            }
            final session = snapshot.data;
            if (session == null) {
              return const ListTile(
                leading: Icon(Icons.lock_open_outlined),
                title: Text('Сессия жоқ'),
                subtitle: Text('Қонақ режимі. Кірсеңіз, токен шифрланған қоймаға жазылады.'),
              );
            }
            return Column(
              children: [
                ListTile(
                  leading: Icon(Icons.lock, color: Colors.green.shade600),
                  title: Text(session.email),
                  subtitle: Text(
                    'Токен: ${session.maskedToken}\n'
                    'Keychain / KeyStore-да шифрланып сақталған',
                  ),
                  isThreeLine: true,
                ),
                const Divider(height: 1),
                const _BiometricLockTile(),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// «Face ID арқылы қорғау» қосқышы. Қосу да, өшіру де алдымен Face ID-мен
/// расталады — телефонды алған басқа адам қорғауды өшіре алмауы үшін.
class _BiometricLockTile extends StatefulWidget {
  const _BiometricLockTile();

  @override
  State<_BiometricLockTile> createState() => _BiometricLockTileState();
}

class _BiometricLockTileState extends State<_BiometricLockTile> {
  final BiometricService _biometrics = LocalAuthBiometricService();
  late final Future<BiometricKind> _kind = _biometrics.availableKind();
  bool _busy = false;

  Future<void> _toggle(bool value) async {
    final settings = context.read<SettingsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final result = await _biometrics.authenticate(
      value ? 'Face ID қорғауын қосу үшін растаңыз' : 'Face ID қорғауын өшіру үшін растаңыз',
    );
    if (!mounted) return;
    setState(() => _busy = false);

    final String text;
    switch (result) {
      case BiometricSuccess():
        await settings.setBiometricLock(value);
        text = value
            ? 'Қосылды: келесі жолы қолданба Face ID сұрайды'
            : 'Face ID қорғауы өшірілді';
      case BiometricFailed():
        text = 'Расталмады — баптау өзгерген жоқ';
      case BiometricLockedOut():
        text = 'Тым көп сәтсіз әрекет. Кейінірек қайталаңыз.';
      case BiometricUnavailable(:final message):
        text = message;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final enabled = context.select((SettingsProvider s) => s.biometricLock);
    return FutureBuilder<BiometricKind>(
      future: _kind,
      builder: (context, snapshot) {
        final kind = snapshot.data ?? BiometricKind.none;
        final available = kind != BiometricKind.none;
        return SwitchListTile(
          secondary: Icon(
            kind == BiometricKind.fingerprint ? Icons.fingerprint : Icons.face_retouching_natural,
            color: context.accent,
          ),
          title: Text('${kind == BiometricKind.none ? 'Face ID / Touch ID' : kind.label} арқылы қорғау'),
          subtitle: Text(
            available
                ? 'Қолданба ашылғанда тұлғаңыз расталады'
                : 'Құрылғыда биометрия бапталмаған',
          ),
          value: enabled,
          onChanged: _busy || (!available && !enabled) ? null : _toggle,
        );
      },
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final String name;
  final int notesCount;
  final int doneCount;

  const _HeaderCard({required this.name, required this.notesCount, required this.doneCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppTheme.gold,
            child: Text(
              name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Сәлем, $name!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  'Жазбалар: $notesCount · Орындалды: $doneCount',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  final NoteItem note;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _NoteTile({super.key, required this.note, required this.onToggle, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Checkbox(
        value: note.isCompleted,
        onChanged: (_) => onToggle(),
      ),
      title: Text(
        note.title,
        style: TextStyle(
          decoration: note.isCompleted ? TextDecoration.lineThrough : null,
          color: note.isCompleted ? Colors.grey : null,
        ),
      ),
      subtitle: Text(note.dateText, style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5)),
      trailing: IconButton(
        tooltip: 'Өшіру',
        icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
        onPressed: onDelete,
      ),
      onTap: onToggle,
    );
  }
}

class _Section extends StatelessWidget {
  final List<Widget> children;

  const _Section({required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: context.surfaceCard,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Column(children: children),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }
}
