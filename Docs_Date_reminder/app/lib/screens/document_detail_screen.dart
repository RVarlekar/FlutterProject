import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/document.dart';
import '../state/document_provider.dart';
import '../theme.dart';
import '../utils/date_utils.dart';
import 'add_edit_screen.dart';

class DocumentDetailScreen extends StatelessWidget {
  const DocumentDetailScreen({super.key, required this.id});
  final String id;

  Color _statusColor(ExpiryStatus s) {
    switch (s) {
      case ExpiryStatus.expired:
        return AppTheme.expiredColor;
      case ExpiryStatus.critical:
        return AppTheme.criticalColor;
      case ExpiryStatus.soon:
        return AppTheme.soonColor;
      case ExpiryStatus.ok:
        return AppTheme.okColor;
    }
  }

  IconData _icon(DocumentType type) {
    switch (type) {
      case DocumentType.passport:
        return Icons.book_outlined;
      case DocumentType.drivingLicense:
        return Icons.directions_car_outlined;
      case DocumentType.insurance:
        return Icons.shield_outlined;
      case DocumentType.vehicleRc:
        return Icons.car_rental_outlined;
      case DocumentType.pollutionCert:
        return Icons.eco_outlined;
      case DocumentType.visa:
        return Icons.flight_outlined;
      case DocumentType.panCard:
      case DocumentType.aadhaar:
      case DocumentType.voterId:
        return Icons.badge_outlined;
      case DocumentType.custom:
        return Icons.description_outlined;
    }
  }

  Future<void> _renew(BuildContext context, DocumentItem doc) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
      helpText: 'New expiry date',
    );
    if (picked != null && context.mounted) {
      await context.read<DocumentProvider>().renew(doc, picked);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Renewed until ${formatDate(picked)}')),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, DocumentItem doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete document?'),
        content: Text('"${doc.title}" will be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style:
                  FilledButton.styleFrom(backgroundColor: AppTheme.expiredColor),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<DocumentProvider>().delete(doc.id);
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DocumentProvider>(
      builder: (_, prov, __) {
        DocumentItem? doc;
        try {
          doc = prov.items.firstWhere((d) => d.id == id);
        } catch (_) {
          doc = null;
        }
        if (doc == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Document not found')),
          );
        }
        final d = doc;
        final color = _statusColor(d.status);
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 240,
                pinned: true,
                stretch: true,
                backgroundColor: color,
                foregroundColor: Colors.white,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AddEditScreen(existing: d),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _confirmDelete(context, d),
                  ),
                  const SizedBox(width: 4),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [color, color.withValues(alpha: 0.7)],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(_icon(d.type),
                                color: Colors.white, size: 32),
                          ),
                          const SizedBox(height: 14),
                          Text(d.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                              )),
                          const SizedBox(height: 4),
                          Text(
                            '${d.type.label} • ${relativeExpiry(d.daysUntilExpiry)}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.95),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionCard(
                        title: 'Details',
                        children: [
                          _DetailRow(
                              icon: Icons.person_outline,
                              label: 'Holder',
                              value: d.holderName ?? '—'),
                          _DetailRow(
                              icon: Icons.tag,
                              label: 'Number',
                              value: d.documentNumber ?? '—'),
                          _DetailRow(
                              icon: Icons.event_available_outlined,
                              label: 'Issued',
                              value: formatDate(d.issueDate)),
                          _DetailRow(
                              icon: Icons.event_busy_outlined,
                              label: 'Expires',
                              value: formatDate(d.expiryDate),
                              valueColor: color),
                        ],
                      ),
                      if ((d.notes ?? '').isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _SectionCard(
                          title: 'Notes',
                          children: [
                            Text(d.notes!,
                                style: TextStyle(
                                    color: scheme.onSurface, height: 1.4)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      _SectionCard(
                        title: 'Reminders',
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: d.reminderDaysBefore
                                .map((days) => Chip(
                                      avatar: const Icon(
                                          Icons.notifications_active_outlined,
                                          size: 16),
                                      label: Text('$days days before'),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _renew(context, d),
                          icon: const Icon(Icons.autorenew),
                          label: const Text('Mark as Renewed'),
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: scheme.primary,
              )),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          SizedBox(
              width: 80,
              child: Text(label,
                  style: TextStyle(
                      color: scheme.onSurfaceVariant, fontSize: 13))),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: valueColor ?? scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
