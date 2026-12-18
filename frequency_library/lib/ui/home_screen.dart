import 'package:flutter/material.dart';

import '../data/frequencies.dart';
import 'app_theme.dart';
import 'disclaimer.dart';
import 'player_scope.dart';
import 'player_screen.dart';
import 'session_screen.dart';
import 'widgets/frequency_tile.dart';
import 'widgets/headphones_prompt.dart';
import 'widgets/mini_player.dart';

/// Filtro de la biblioteca: todas, favoritas o una categoría.
sealed class LibraryFilter {
  const LibraryFilter();
}

class AllFilter extends LibraryFilter {
  const AllFilter();
}

class FavoritesFilter extends LibraryFilter {
  const FavoritesFilter();
}

class CategoryFilter extends LibraryFilter {
  const CategoryFilter(this.category);
  final FrequencyCategory category;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  LibraryFilter _filter = const AllFilter();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PlayerScope.read(context).addListener(_showMessage);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) PlayerScope.read(context).refreshHeadphones();
  }

  void _showMessage() {
    if (!mounted) return;
    final message = PlayerScope.read(context).takeMessage();
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _open(FrequencyItem item) {
    // Durante una sesión guiada, la barra inferior lleva a la sesión.
    if (PlayerScope.read(context).session != null) {
      _openSession();
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlayerScreen(item: item)));
  }

  void _openSession() {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SessionScreen()));
  }

  List<FrequencyItem> _visible(Set<String> favorites) {
    final q = _query.trim().toLowerCase();
    return frequencyLibrary.where((f) {
      final matchesFilter = switch (_filter) {
        AllFilter() => true,
        FavoritesFilter() => favorites.contains(f.id),
        CategoryFilter(:final category) => f.category == category,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return f.name.toLowerCase().contains(q) ||
          f.hzLabel.toLowerCase().contains(q) ||
          f.attributed.toLowerCase().contains(q) ||
          f.category.label.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final items = _visible(player.favorites);
    final current = player.current;

    final children = <Widget>[];
    FrequencyCategory? lastCategory;
    for (final item in items) {
      if (item.category != lastCategory) {
        lastCategory = item.category;
        children.add(_CategoryHeader(category: item.category));
      }
      children.add(FrequencyTile(item: item, onOpen: () => _open(item)));
    }

    return Scaffold(
      bottomNavigationBar: current == null ? null : MiniPlayer(onOpen: () => _open(current)),
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('Frequency Library', style: TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                tooltip: 'Aviso importante',
                onPressed: () => showDisclaimerSheet(context),
                icon: const Icon(Icons.info_outline_rounded),
              ),
              const SizedBox(width: 6),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.list(
              children: [
                Text(
                  '${frequencyLibrary.length} frecuencias de los videos más vistos de YouTube',
                  style: const TextStyle(color: AppColors.muted, fontSize: 14),
                ),
                const SizedBox(height: 14),
                const HeadphonesStatus(),
                const SizedBox(height: 14),
                _SessionCard(onOpen: _openSession),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Buscar por Hz, nombre o uso…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: AppColors.greenTint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _chip(
                    'Todas',
                    Icons.apps_rounded,
                    AppColors.green,
                    _filter is AllFilter,
                    () => setState(() => _filter = const AllFilter()),
                  ),
                  _chip(
                    'Favoritas',
                    Icons.star_rounded,
                    const Color(0xFFF59E0B),
                    _filter is FavoritesFilter,
                    () => setState(() => _filter = const FavoritesFilter()),
                  ),
                  for (final c in FrequencyCategory.values)
                    _chip(
                      c.label,
                      c.icon,
                      c.color,
                      _filter is CategoryFilter && (_filter as CategoryFilter).category == c,
                      () => setState(() => _filter = CategoryFilter(c)),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            sliver: items.isEmpty
                ? SliverToBoxAdapter(child: _EmptyState(favorites: _filter is FavoritesFilter))
                : SliverList.list(children: children),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, IconData icon, Color color, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        avatar: Icon(icon, size: 18, color: selected ? Colors.white : color),
        label: Text(label),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.text,
          fontWeight: FontWeight.w600,
        ),
        selectedColor: color,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? color : AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.category});

  final FrequencyCategory category;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
      child: Row(
        children: [
          Icon(category.icon, color: category.color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  category.description,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.favorites});

  final bool favorites;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(
            favorites ? Icons.star_outline_rounded : Icons.search_off_rounded,
            size: 56,
            color: AppColors.muted,
          ),
          const SizedBox(height: 12),
          Text(
            favorites
                ? 'Aún no tienes favoritas.\nToca la estrella de una frecuencia para guardarla.'
                : 'No se encontraron frecuencias.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

/// Acceso destacado a la sesión guiada.
class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final active = PlayerScope.of(context).session != null;
    return Material(
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.green, AppColors.greenDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 38),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        active ? 'Sesión guiada en curso' : 'Sesión guiada',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        active
                            ? 'Toca para ver el progreso.'
                            : 'Escanea tu ambiente y escucha las 41 frecuencias, '
                                  'con más tiempo para las que faltan.',
                        style: const TextStyle(color: Colors.white, height: 1.35),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
