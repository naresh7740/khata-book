class BusinessProfile {
  final int? id;
  final String businessName;
  final String ownerName;
  final String phone;
  final String? gstin;
  final String? address;
  final DateTime updatedAt;

  const BusinessProfile({
    this.id,
    required this.businessName,
    required this.ownerName,
    required this.phone,
    this.gstin,
    this.address,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'business_name': businessName,
        'owner_name': ownerName,
        'phone': phone,
        'gstin': gstin,
        'address': address,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory BusinessProfile.fromMap(Map<String, dynamic> map) => BusinessProfile(
        id: map['id'] as int?,
        businessName: map['business_name'] as String,
        ownerName: map['owner_name'] as String,
        phone: map['phone'] as String,
        gstin: map['gstin'] as String?,
        address: map['address'] as String?,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      );
}
