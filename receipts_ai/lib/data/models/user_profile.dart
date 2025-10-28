import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.email,
    required this.createdAt,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map, {required String id}) {
    return UserProfile(
      id: id,
      email: map['email'] as String? ?? '',
      createdAt: _parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'email': email,
        'createdAt': createdAt?.toIso8601String(),
      };

  final String id;
  final String email;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [id, email, createdAt];
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}
