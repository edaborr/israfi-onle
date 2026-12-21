class MemberModel {
  final String userId;
  final String role;

  MemberModel({required this.userId, required this.role});

  Map<String, dynamic> toMap() {
    return {'userId': userId, 'role': role};
  }

  factory MemberModel.fromMap(Map<String, dynamic> map) {
    return MemberModel(
      userId: map['userId'] as String,
      role: map['role'] as String,
    );
  }

  bool get isOwner => role == 'owner';

  bool get isManager => role == 'manager';

  bool get isEmployee => role == 'employee';
}
