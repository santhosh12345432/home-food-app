import 'package:equatable/equatable.dart';

/// Mirrors the `complaint_status` DB enum.
enum ComplaintStatus {
  open,
  inProgress,
  resolved,
  rejected;

  static ComplaintStatus fromApi(String value) =>
      switch (value.toUpperCase()) {
        'OPEN' => open,
        'IN_PROGRESS' => inProgress,
        'RESOLVED' => resolved,
        'REJECTED' => rejected,
        _ => open,
      };

  String get apiValue => switch (this) {
        open => 'OPEN',
        inProgress => 'IN_PROGRESS',
        resolved => 'RESOLVED',
        rejected => 'REJECTED',
      };

  String get label => switch (this) {
        open => 'Open',
        inProgress => 'In progress',
        resolved => 'Resolved',
        rejected => 'Rejected',
      };
}

/// Row from the `complaints` table.
class Complaint extends Equatable {
  const Complaint({
    required this.id,
    required this.reporterId,
    this.orderId,
    required this.type,
    required this.subject,
    this.description,
    required this.status,
    this.resolutionNote,
    required this.createdAt,
  });

  final String id;
  final String reporterId;
  final String? orderId;
  final String type;
  final String subject;
  final String? description;
  final ComplaintStatus status;
  final String? resolutionNote;
  final DateTime createdAt;

  factory Complaint.fromMap(Map<String, dynamic> map) {
    return Complaint(
      id: map['id'] as String,
      reporterId: map['reporter_id'] as String,
      orderId: map['order_id'] as String?,
      type: map['type'] as String? ?? 'OTHER',
      subject: map['subject'] as String? ?? '',
      description: map['description'] as String?,
      status: ComplaintStatus.fromApi(map['status'] as String? ?? 'OPEN'),
      resolutionNote: map['resolution_note'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String) ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        reporterId,
        orderId,
        type,
        subject,
        description,
        status,
        resolutionNote,
        createdAt,
      ];
}
