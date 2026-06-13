import 'package:flunexia_app/data/models/base_model.dart';

class UserModel implements BaseModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.organizationType,
    this.providerType,
    this.companyDescription,
    this.contactPerson,
    this.status,
    this.avatar,
    this.reviewCount = 0,
    this.companyName,
    this.siret,
    this.iban,
    this.bic,
    this.chorusProReady,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String? organizationType;
  final String? providerType;
  final String? companyDescription;
  final String? contactPerson;
  final String? status;
  final String? avatar;
  final int reviewCount;
  final String? companyName;
  final String? siret;
  final String? iban;
  final String? bic;
  final bool? chorusProReady;
  final String? createdAt;
  final String? updatedAt;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final billing = json['billing'];
    bool? chorusProReady;
    if (billing is Map<String, dynamic>) {
      chorusProReady = billing['chorusProReady'] as bool?;
    }

    return UserModel(
      id: json['_id'] as String? ?? json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? '',
      organizationType: json['organizationType'] as String?,
      providerType: json['providerType'] as String?,
      companyDescription: json['companyDescription'] as String?,
      contactPerson: json['contactPerson'] as String?,
      status: json['status'] as String?,
      avatar: json['avatar'] as String?,
      reviewCount: json['reviewCount'] as int? ?? 0,
      companyName: json['companyName'] as String?,
      siret: json['siret'] as String?,
      iban: json['iban'] as String?,
      bic: json['bic'] as String?,
      chorusProReady: chorusProReady,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        if (organizationType != null) 'organizationType': organizationType,
        if (providerType != null) 'providerType': providerType,
        if (companyDescription != null) 'companyDescription': companyDescription,
        if (contactPerson != null) 'contactPerson': contactPerson,
        if (status != null) 'status': status,
        if (avatar != null) 'avatar': avatar,
        'reviewCount': reviewCount,
        if (companyName != null) 'companyName': companyName,
        if (siret != null) 'siret': siret,
        if (iban != null) 'iban': iban,
        if (bic != null) 'bic': bic,
        if (chorusProReady != null)
          'billing': {'chorusProReady': chorusProReady},
        if (createdAt != null) 'createdAt': createdAt,
        if (updatedAt != null) 'updatedAt': updatedAt,
      };
}
