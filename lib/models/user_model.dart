class UserModel {
  final String uid;
  final String name;
  final String email;

  UserModel({required this.uid, required this.name, required this.email});

  // Modeli Firestore'a kaydedilebilir Map yapısına dönüştürür.
  Map<String, dynamic> toMap() {
    return {'name': name, 'email': email};
  }

  // Firestore'dan gelen veriyi UserModel nesnesine dönüştürür.
  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      name: map['name'] as String,
      email: map['email'] as String,
    );
  }
}
