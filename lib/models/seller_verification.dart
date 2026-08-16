import 'package:equatable/equatable.dart';

/// Mirrors the `verification_status` DB enum.
enum VerificationStatus {
  pending,
  approved,
  rejected;

  static VerificationStatus fromApi(String value) =>
      switch (value.toUpperCase()) {
        'PENDING' => pending,
        'APPROVED' => approved,
        'REJECTED' => rejected,
        _ => pending,
      };

  String get apiValue => switch (this) {
        pending => 'PENDING',
        approved => 'APPROVED',
        rejected => 'REJECTED',
      };

  String get label => switch (this) {
        pending => 'Pending',
        approved => 'Approved',
        rejected => 'Rejected',
      };
}

/// Row from the `seller_verifications` table.
class SellerVerification extends Equatable {
  const SellerVerification({
    required this.id,
    required this.sellerId,
    required this.documentType,
    this.documentUrl,
    required this.status,
    this.adminNote,
    this.reviewedAt,
    required this.createdAt,
  });

  final String id;
  final String sellerId;
  final String documentType;
  final String? documentUrl;
  final VerificationStatus status;
  final String? adminNote;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  factory SellerVerification.fromMap(Map<String, dynamic> map) {
    return SellerVerification(
      id: map['id'] as String,
      sellerId: map['seller_id'] as String,
      documentType: map['document_type'] as String? ?? 'OTHER',
      documentUrl: map['document_url'] as String?,
      status: VerificationStatus.fromApi(map['status'] as String? ?? 'PENDING'),
      adminNote: map['admin_note'] as String?,
      reviewedAt: map['reviewed_at'] != null
          ? DateTime.tryParse(map['reviewed_at'] as String)
          : null,
      createdAt: DateTime.tryParse(map['created_at'] as String) ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        sellerId,
        documentType,
        documentUrl,
        status,
        adminNote,
        reviewedAt,
        createdAt,
      ];
}
