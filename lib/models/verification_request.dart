import '../core/utils/firestore_value.dart';

class VerificationRequest {
  const VerificationRequest({
    required this.uid,
    required this.displayName,
    required this.recipientEmail,
    required this.subjects,
    required this.languages,
    required this.headline,
    required this.hourlyRate,
    required this.bio,
    required this.status,
    this.idDocumentUrl,
    this.idDocumentType,
    this.idDocumentPublicId,
    this.updatedAt,
    this.reviewedAt,
    this.reviewedBy,
  });

  factory VerificationRequest.fromMap(Map<String, dynamic> map) {
    return VerificationRequest(
      uid: stringFrom(map['uid']),
      displayName: stringFrom(map['displayName'], 'Tutor'),
      recipientEmail: stringFrom(map['recipientEmail']),
      subjects: stringListFrom(map['subjects']),
      languages: stringListFrom(map['languages']),
      headline: stringFrom(map['headline']),
      hourlyRate: doubleFrom(map['hourlyRate']),
      bio: stringFrom(map['bio']),
      status: stringFrom(map['status'], 'pending'),
      idDocumentUrl: _stringOrNull(map['idDocumentUrl']),
      idDocumentType: _stringOrNull(map['idDocumentType']),
      idDocumentPublicId: _stringOrNull(map['idDocumentPublicId']),
      updatedAt: dateTimeFromFirestore(map['updatedAt']),
      reviewedAt: dateTimeFromFirestore(map['reviewedAt']),
      reviewedBy: map['reviewedBy'] as String?,
    );
  }

  final String uid;
  final String displayName;
  final String recipientEmail;
  final List<String> subjects;
  final List<String> languages;
  final String headline;
  final double hourlyRate;
  final String bio;
  final String status;
  final String? idDocumentUrl;
  final String? idDocumentType;
  final String? idDocumentPublicId;
  final DateTime? updatedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;

  bool get hasIdDocument => idDocumentUrl != null && idDocumentUrl!.isNotEmpty;

  static String? _stringOrNull(Object? value) {
    if (value == null) return null;
    final String text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}
