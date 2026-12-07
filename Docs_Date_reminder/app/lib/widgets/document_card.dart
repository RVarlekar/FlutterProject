import 'package:flutter/material.dart';
import '../models/document.dart';
import '../theme.dart';
import '../utils/date_utils.dart';

class DocumentCard extends StatelessWidget {
  const DocumentCard({super.key, required this.doc, required this.onTap});
  final DocumentItem doc;
  final VoidCallback onTap;

  Color _statusColor() {
    switch (doc.status) {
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

  IconData _icon() {
    switch (doc.type) {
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

  @override
  Widget build(BuildContext context) {
    final color = _statusColor();
    final days = doc.daysUntilExpiry;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: Theme.of(context)
                      .colorScheme
                      .outlineVariant
                      .withValues(alpha: 0.4)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 6,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(_icon(), color: color, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doc.title,
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                doc.type.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(Icons.event,
                                      size: 14,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                                  const SizedBox(width: 4),
                                  Text(
                                    formatDate(doc.expiryDate),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _badgeText(days),
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _badgeText(int days) {
    if (days < 0) return 'EXPIRED';
    if (days == 0) return 'TODAY';
    if (days == 1) return '1 DAY';
    if (days < 30) return '$days DAYS';
    if (days < 365) return '${(days / 30).round()} MO';
    return '${(days / 365).toStringAsFixed(1)} YR';
  }
}
