// ── Memory Browser Page ──────────────────────────────────────────────────
// lib/features/memory/presentation/pages/memory_page.dart
import 'package:flutter/material.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/network/api_client.dart';

class MemoryPage extends StatefulWidget {
  const MemoryPage({super.key});
  @override State<MemoryPage> createState() => _MemoryPageState();
}

class _MemoryPageState extends State<MemoryPage> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _searching = false;

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _search(String q) async {
    if (q.isEmpty) { setState(() => _results = []); return; }
    setState(() => _searching = true);
    final resp = await sl<ApiClient>().get('/memory/search?q=${Uri.encodeComponent(q)}&limit=20');
    setState(() {
      _results = (resp['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0A0A0F),
    appBar: AppBar(
      backgroundColor: const Color(0xFF0A0A0F),
      title: const Text("Harry's Memory", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        TextField(
          controller: _searchCtrl,
          style: const TextStyle(color: Colors.white),
          onChanged: (v) { if (v.length > 2) _search(v); else setState(() => _results = []); },
          decoration: InputDecoration(
            hintText: 'Search memories...',
            prefixIcon: _searching ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF7C3AED)))) : const Icon(Icons.search, color: Color(0xFF444460)),
            suffixIcon: _searchCtrl.text.isNotEmpty ? IconButton(icon: const Icon(Icons.clear, color: Color(0xFF444460)), onPressed: () { _searchCtrl.clear(); setState(() => _results = []); }) : null,
          ),
        ),
        const SizedBox(height: 16),
        if (_results.isEmpty && _searchCtrl.text.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Column(children: [
              Icon(Icons.memory, color: Color(0xFF444460), size: 40),
              SizedBox(height: 10),
              Text('Search what Harry remembers about you', style: TextStyle(color: Color(0xFF666680), fontSize: 13)),
            ]),
          )
        else
          Expanded(child: ListView.separated(
            itemCount: _results.length,
            separatorBuilder: (_, __) => const Divider(color: Color(0xFF2A2A40), height: 1),
            itemBuilder: (_, i) {
              final m = _results[i];
              final importance = (m['metadata']?['importance_score'] as num?)?.toDouble() ?? 0.5;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: const Color(0xFF1A1A25), borderRadius: BorderRadius.circular(10)),
                  child: Center(child: Text(_typeIcon(m['metadata']?['memory_type'] as String? ?? 'fact'), style: const TextStyle(fontSize: 16))),
                ),
                title: Text(m['content'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4), maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: Text('${(importance * 100).round()}%', style: TextStyle(color: importance > 0.7 ? const Color(0xFF7C3AED) : const Color(0xFF444460), fontSize: 11)),
              );
            },
          )),
      ]),
    ),
  );

  String _typeIcon(String type) {
    const icons = {'fact': '📌', 'goal': '🎯', 'preference': '⭐', 'event': '📅', 'skill': '🛠️', 'habit': '🔄', 'emotion': '💭'};
    return icons[type] ?? '💾';
  }
}