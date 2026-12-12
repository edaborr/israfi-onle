class WorkspaceModel {
  final String id;
  final String name;
  final String type;
  final String ownerId;

  WorkspaceModel({
    required this.id,
    required this.name,
    required this.type,
    required this.ownerId,
  });

  // Çalışma alanını Firestore'a kaydetmek için Map'e dönüştürür.
  Map<String, dynamic> toMap() {
    return {'name': name, 'type': type, 'ownerId': ownerId};
  }

  // Firestore verisini WorkspaceModel nesnesine dönüştürür.
  factory WorkspaceModel.fromMap(String id, Map<String, dynamic> map) {
    return WorkspaceModel(
      id: id,
      name: map['name'] as String,
      type: map['type'] as String,
      ownerId: map['ownerId'] as String,
    );
  }
}
