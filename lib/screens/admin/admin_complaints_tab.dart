import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/complaint.dart';
import '../../state/admin/admin_controller.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';

/// Complaints tab: triage and resolve user complaints.
class AdminComplaintsTab extends ConsumerWidget {
  const AdminComplaintsTab({super.key});

  Future<void> _setStatus(
    BuildContext context,
    WidgetRef ref,
    Complaint complaint,
    ComplaintStatus status,
  ) async {
    final note = await _askNote(context, complaint, status);
    if (note == null) return;
    await ref
        .read(adminComplaintsProvider.notifier)
        .updateStatus(complaint.id, status, note: note);
  }

  Future<String?> _askNote(
    BuildContext context,
    Complaint complaint,
    ComplaintStatus status,
  ) async {
    final controller =
        TextEditingController(text: complaint.resolutionNote ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Mark ${status.label.toLowerCase()}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              complaint.subject,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Resolution note',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    return result;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final complaintsAsync = ref.watch(adminComplaintsProvider);

    return Scaffold(
      body: AsyncView(
        value: complaintsAsync,
        onRetry: () => ref.invalidate(adminComplaintsProvider),
        builder: (complaints) {
          if (complaints.isEmpty) {
            return const Center(
              child: Text('No complaints yet.',
                  style: TextStyle(color: Colors.grey)),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(adminComplaintsProvider),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: complaints.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final complaint = complaints[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    complaint.status == ComplaintStatus.resolved
                        ? Icons.verified_outlined
                        : Icons.report_problem_outlined,
                    color: _statusColor(complaint.status),
                  ),
                  title: Text(
                    complaint.subject,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${complaint.type} • ${Formatters.dateTime(complaint.createdAt)}',
                    style: const TextStyle(fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<ComplaintStatus>(
                    tooltip: 'Update status',
                    initialValue: complaint.status,
                    onSelected: (status) {
                      if (status != complaint.status) {
                        _setStatus(context, ref, complaint, status);
                      }
                    },
                    itemBuilder: (context) => [
                      for (final status in ComplaintStatus.values)
                        PopupMenuItem(
                          value: status,
                          child: Text(status.label),
                        ),
                    ],
                    child: _StatusBadge(status: complaint.status),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Color _statusColor(ComplaintStatus status) => switch (status) {
        ComplaintStatus.open => const Color(0xFFE53935),
        ComplaintStatus.inProgress => const Color(0xFFF59E0B),
        ComplaintStatus.resolved => const Color(0xFF22A45D),
        ComplaintStatus.rejected => Colors.grey,
      };
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final ComplaintStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      ComplaintStatus.open => const Color(0xFFE53935),
      ComplaintStatus.inProgress => const Color(0xFFF59E0B),
      ComplaintStatus.resolved => const Color(0xFF22A45D),
      ComplaintStatus.rejected => Colors.grey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.label,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
