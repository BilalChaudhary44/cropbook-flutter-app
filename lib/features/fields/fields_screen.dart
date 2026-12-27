import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/app_strings.dart';
import '../../core/services/cloud_image_store.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/field_store.dart';
import '../../core/widgets/app_bottom_nav.dart';

class FieldsScreen extends StatefulWidget {
  const FieldsScreen({super.key});

  @override
  State<FieldsScreen> createState() => _FieldsScreenState();
}

class _FieldsScreenState extends State<FieldsScreen> {
  static const _bg = Color(0xFFF5F7F2);
  static const _forest = Color(0xFF173F35);
  static const _primary = Color(0xFF286B50);
  static const _fresh = Color(0xFF76A878);
  static const _gold = Color(0xFFD5A447);
  static const _card = Colors.white;
  static const _text = Color(0xFF1D2924);
  static const _muted = Color(0xFF78847D);
  static const _border = Color(0xFFE3EAE1);

  List<Map<String, dynamic>> _fields = [];
  bool _loading = true;
  String _filter = 'All';
  bool _searching = false;
  String _query = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final fields = await FieldStore.loadFields();
    if (!mounted) return;
    setState(() {
      _fields = fields;
      _loading = false;
    });
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _query = '';
        _searchController.clear();
      }
    });
  }

  List<String> get _filters {
    final crops = <String>{};
    for (final f in _fields) {
      final c = (f['crop'] ?? '').toString().trim();
      if (c.isNotEmpty) crops.add(c);
    }
    final sorted = crops.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ['All', ...sorted];
  }

  List<Map<String, dynamic>> get _filtered {
    var list = _fields;
    if (_filter != 'All') {
      list = list
          .where((f) => (f['crop'] ?? '').toString().toLowerCase() == _filter.toLowerCase())
          .toList();
    }
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((f) {
        final name = (f['name'] ?? '').toString().toLowerCase();
        final crop = (f['crop'] ?? '').toString().toLowerCase();
        final variety = (f['variety'] ?? '').toString().toLowerCase();
        return name.contains(q) || crop.contains(q) || variety.contains(q);
      }).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(backgroundColor: _bg, body: Center(child: CircularProgressIndicator(color: _primary)));
    }
    final t = AppStrings.of(context);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: _text),
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: _text),
                cursorColor: _primary,
                decoration: InputDecoration(
                  hintText: t.t('search_crops'),
                  hintStyle: const TextStyle(color: _muted),
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _query = v),
              )
            : Text(t.t('my_fields'), style: const TextStyle(color: _text, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            onPressed: _toggleSearch,
            icon: Icon(_searching ? Icons.close : Icons.search, color: _text),
          ),
          IconButton(
            tooltip: t.t('crop_library'),
            onPressed: () => context.push('/crops'),
            icon: const Icon(Icons.local_florist_outlined, color: _primary),
          ),
        ],
      ),
      body: Column(
        children: [
          _summaryHeader(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((f) {
                  final selected = f == _filter;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: selected,
                      onSelected: (_) => setState(() => _filter = f),
                      selectedColor: _primary,
                      backgroundColor: _card,
                      side: BorderSide(color: selected ? _primary : _border),
                      labelStyle: TextStyle(color: selected ? Colors.white : _text, fontWeight: FontWeight.w600, fontSize: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: _filtered.isEmpty
                ? _emptyState()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) => _fieldCard(_filtered[i]),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/fields/add');
          _load();
        },
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
    );
  }

  Widget _summaryHeader() {
    final active = _fields.where((f) => (f['status'] ?? '') != 'Harvested').length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_forest, _primary], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: _forest.withValues(alpha: 0.16), blurRadius: 16, offset: const Offset(0, 8))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your Fields', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text('${_fields.length}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('$active active • ${_fields.length - active} completed', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(18)),
              child: const Icon(Icons.landscape_outlined, color: Colors.white, size: 28),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    final hasData = _fields.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(color: _primary.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(22)),
              child: const Icon(Icons.grass_outlined, size: 34, color: _primary),
            ),
            const SizedBox(height: 14),
            Text(
              hasData ? 'No fields match your search' : 'No fields yet',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _text),
            ),
            const SizedBox(height: 6),
            Text(
              hasData ? 'Try a different crop filter or search term.' : 'Tap + to add your first field and start tracking.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldCard(Map<String, dynamic> field) {
    final name = (field['name'] ?? 'Field').toString();
    final area = field['area'] ?? 0;
    final unit = (field['unit'] ?? 'Acres').toString();
    final crop = (field['crop'] ?? 'Empty').toString();
    final status = (field['status'] ?? 'Growing').toString();
    final daysTotal = ((field['daysTotal'] ?? 1) as num).toInt();
    final elapsed = DateHelpers.daysSince((field['sowingDate'] ?? '').toString());
    final storedGrown = ((field['daysGrown'] ?? 0) as num).toInt();
    final daysGrown = elapsed == null ? storedGrown : elapsed.clamp(0, daysTotal > 0 ? daysTotal : elapsed);
    final photoPath = (field['photoPath'] ?? '').toString();
    final hasPhoto = photoPath.isNotEmpty;
    final progress = daysTotal > 0 ? (daysGrown / daysTotal).clamp(0.0, 1.0) : 0.0;

    Color statusColor = _primary;
    if (status == 'Harvest soon') statusColor = _gold;
    if (status == 'Fallow') statusColor = _muted;
    if (status == 'Harvested') statusColor = _forest;

    return GestureDetector(
      onTap: () async {
        await context.push('/fields/${field['id'] ?? ''}');
        _load();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _border),
          boxShadow: [BoxShadow(color: _forest.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _fresh.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                    image: hasPhoto ? DecorationImage(image: CloudImageStore.provider(photoPath), fit: BoxFit.cover) : null,
                  ),
                  child: hasPhoto ? null : const Icon(Icons.grass_outlined, size: 24, color: _primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _text)),
                      const SizedBox(height: 3),
                      Text('$area $unit • $crop', style: const TextStyle(fontSize: 12, color: _muted)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                  child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text('Day $daysGrown of $daysTotal', style: const TextStyle(fontSize: 11, color: _muted, fontWeight: FontWeight.w500)),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: const Color(0xFFE8EEE5),
                      valueColor: AlwaysStoppedAnimation(statusColor),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text('${(progress * 100).round()}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
