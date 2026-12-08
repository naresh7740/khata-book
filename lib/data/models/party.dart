enum PartyType { customer, supplier }

class Party {
  final int? id;
  final PartyType type;
  final String name;
  final String phone;
  final String? address;
  final int openingBalancePaise; // Positive = Udhar (receivable), Negative = Jama (payable)
  final int currentBalancePaise; // Computed: openingBalancePaise + sum(udhar) - sum(jama)
  final DateTime createdAt;

  const Party({
    this.id,
    required this.type,
    required this.name,
    required this.phone,
    this.address,
    this.openingBalancePaise = 0,
    this.currentBalancePaise = 0,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'name': name,
        'phone': phone,
        'address': address,
        'opening_balance_paise': openingBalancePaise,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory Party.fromMap(Map<String, dynamic> map, {int? computedBalancePaise}) {
    return Party(
      id: map['id'] as int?,
      type: PartyType.values.firstWhere((e) => e.name == map['type']),
      name: map['name'] as String,
      phone: map['phone'] as String,
      address: map['address'] as String?,
      openingBalancePaise: (map['opening_balance_paise'] as int?) ?? 0,
      currentBalancePaise:
          computedBalancePaise ?? (map['opening_balance_paise'] as int?) ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}
