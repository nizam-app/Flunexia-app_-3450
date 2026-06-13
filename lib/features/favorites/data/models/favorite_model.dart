class FavoriteProviderModel {
  const FavoriteProviderModel({
    required this.id,
    required this.name,
    this.email,
    this.providerType,
    this.avatar,
  });

  final String id;
  final String name;
  final String? email;
  final String? providerType;
  final String? avatar;

  factory FavoriteProviderModel.fromJson(Map<String, dynamic> json) {
    return FavoriteProviderModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString(),
      providerType: json['providerType']?.toString(),
      avatar: json['avatar']?.toString(),
    );
  }
}
