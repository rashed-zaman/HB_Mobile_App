class SalesReturnSlip {
  const SalesReturnSlip({
    required this.returnNumber,
    required this.returnType,
    required this.status,
    required this.totalReturnAmount,
    required this.alreadyUsed,
    required this.usable,
    this.id,
    this.message,
  });

  final int? id;
  final String returnNumber;
  final String returnType;
  final String status;
  final double totalReturnAmount;
  final bool alreadyUsed;
  final bool usable;
  final String? message;

  factory SalesReturnSlip.fromJson(Map<String, dynamic> json) {
    return SalesReturnSlip(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse('${json['id'] ?? ''}'),
      returnNumber: '${json['returnNumber'] ?? ''}'.trim(),
      returnType: '${json['returnType'] ?? ''}'.trim(),
      status: '${json['status'] ?? ''}'.trim(),
      totalReturnAmount: _toDouble(json['totalReturnAmount']),
      alreadyUsed: json['alreadyUsed'] == true,
      usable: json['usable'] == true,
      message: json['message']?.toString(),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }
}
