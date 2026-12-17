enum DeliveryMethod {
  courier('Курьер'),
  pickup('Өзім алып кетемін');

  const DeliveryMethod(this.label);

  final String label;
}

enum PaymentMethod {
  cardOnDelivery('Картамен (алған кезде)'),
  cash('Қолма-қол');

  const PaymentMethod(this.label);

  final String label;
}

class DeliveryInfo {
  static const String pickupPoint = 'Алматы, Жандосов к-сі, 55 (Narxoz кітап дүкені)';

  static const int courierFee = 1000;
  static const int freeDeliveryFrom = 10000;

  final String fullName;

  final String phone;
  final DeliveryMethod method;
  final String city;
  final String address;
  final PaymentMethod payment;
  final String comment;

  const DeliveryInfo({
    required this.fullName,
    required this.phone,
    required this.method,
    this.city = '',
    this.address = '',
    required this.payment,
    this.comment = '',
  });

  static int feeFor(DeliveryMethod method, int itemsTotal) {
    if (method == DeliveryMethod.pickup) return 0;
    return itemsTotal >= freeDeliveryFrom ? 0 : courierFee;
  }

  String get destination =>
      method == DeliveryMethod.courier ? '$city, $address' : pickupPoint;

  String get formattedPhone {
    final d = phone.replaceAll(RegExp(r'\D'), '');
    if (d.length != 11) return phone;
    return '+7 (${d.substring(1, 4)}) ${d.substring(4, 7)}-${d.substring(7, 9)}-${d.substring(9)}';
  }

  Map<String, dynamic> toMap() => {
        'fullName': fullName,
        'phone': phone,
        'method': method.name,
        'city': city,
        'address': address,
        'payment': payment.name,
        'comment': comment,
      };

  factory DeliveryInfo.fromMap(Map<String, dynamic> map) => DeliveryInfo(
        fullName: map['fullName'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        method: DeliveryMethod.values.asNameMap()[map['method']] ?? DeliveryMethod.courier,
        city: map['city'] as String? ?? '',
        address: map['address'] as String? ?? '',
        payment: PaymentMethod.values.asNameMap()[map['payment']] ?? PaymentMethod.cash,
        comment: map['comment'] as String? ?? '',
      );
}
