import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/document_provider.dart';
import '../theme.dart';
import '../widgets/document_card.dart';
import 'add_edit_screen.dart';
import 'document_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Consumer<DocumentProvider>(
        builder: (_, prov, __) {
          if (prov.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: prov.refresh,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _HeroHeader(prov: prov)),
                SliverToBoxAdapter(child: _SearchBar(prov: prov)),
                SliverToBoxAdapter(child: _FilterChips(prov: prov)),
                if (prov.items.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyState(),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.only(top: 4, bottom: 90),
                    sliver: SliverList.builder(
                      itemCount: prov.items.length,
                      itemBuilder: (_, i) {
                        final d = prov.items[i];
                        return DocumentCard(
                          doc: d,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DocumentDetailScreen(id: d.id),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddEditScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Document'),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.prov});
  final DocumentProvider prov;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, scheme.tertiary, 0.6) ?? scheme.primary,
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hello 👋',
                            style: TextStyle(
                                color: scheme.onPrimary.withValues(alpha: 0.85),
                                fontSize: 14)),
                        const SizedBox(height: 2),
                        Text('Your Documents',
                            style: TextStyle(
                                color: scheme.onPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SettingsScreen()),
                    ),
                    icon: Icon(Icons.settings_outlined,
                        color: scheme.onPrimary),
                    tooltip: 'Settings',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  _StatPill(
                    icon: Icons.folder_outlined,
                    label: 'Total',
                    value: prov.items.length,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 10),
                  _StatPill(
                    icon: Icons.schedule,
                    label: 'Soon',
                    value: prov.expiringSoonCount,
                    color: AppTheme.soonColor,
                  ),
                  const SizedBox(width: 10),
                  _StatPill(
                    icon: Icons.error_outline,
                    label: 'Expired',
                    value: prov.expiredCount,
                    color: AppTheme.expiredColor,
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

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: onPrimary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: onPrimary.withValues(alpha: 0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 8),
            Text('$value',
                style: TextStyle(
                    color: onPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.1)),
            Text(label,
                style: TextStyle(
                    color: onPrimary.withValues(alpha: 0.8),
                    fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.prov});
  final DocumentProvider prov;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        onChanged: prov.setQuery,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: 'Search documents',
          fillColor: Theme.of(context).colorScheme.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.prov});
  final DocumentProvider prov;

  Widget _chip(BuildContext ctx, DocFilter f, String label, IconData icon) {
    final selected = prov.filter == f;
    final scheme = Theme.of(ctx).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        avatar: Icon(icon,
            size: 16,
            color: selected ? scheme.onPrimary : scheme.onSurfaceVariant),
        selected: selected,
        onSelected: (_) => prov.setFilter(f),
        selectedColor: scheme.primary,
        labelStyle: TextStyle(
          color: selected ? scheme.onPrimary : scheme.onSurface,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        backgroundColor: scheme.surface,
        side: BorderSide(color: scheme.outlineVariant),
        showCheckmark: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          _chip(context, DocFilter.all, 'All', Icons.list_alt),
          _chip(context, DocFilter.expiringSoon, 'Expiring Soon',
              Icons.schedule),
          _chip(context, DocFilter.expired, 'Expired', Icons.error_outline),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.folder_open,
                size: 56, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: 24),
          Text(
            'No documents yet',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap "Add Document" to track your first one.\nYou can also scan to auto-fill.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
