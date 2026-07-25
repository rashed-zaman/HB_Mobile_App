class PosB2bPendingApprovalItem {
  const PosB2bPendingApprovalItem({
    required this.trackingId,
    this.referenceId,
    this.referenceCode = '',
    this.billNumber = '',
    this.customerName = '',
    this.phoneNo = '',
    this.divisionName = '',
    this.areaName = '',
    this.marketName = '',
    this.storeCode = '',
    this.storeName = '',
    this.saleDate,
    this.netPayable = 0,
    this.status = '',
    this.currentLevel,
    this.totalLevels,
    this.submittedByName = '',
    this.submittedAt,
    this.departmentName = '',
  });

  final int trackingId;
  final int? referenceId;
  final String referenceCode;
  final String billNumber;
  final String customerName;
  final String phoneNo;
  final String divisionName;
  final String areaName;
  final String marketName;
  final String storeCode;
  final String storeName;
  final DateTime? saleDate;
  final double netPayable;
  final String status;
  final int? currentLevel;
  final int? totalLevels;
  final String submittedByName;
  final DateTime? submittedAt;
  final String departmentName;

  String get storeLabel {
    final code = storeCode.trim();
    final name = storeName.trim();
    if (code.isNotEmpty && name.isNotEmpty) return '$code - $name';
    if (name.isNotEmpty) return name;
    return code;
  }

  String get displayBillNumber {
    final bill = billNumber.trim();
    if (bill.isNotEmpty) return bill;
    return referenceCode.trim();
  }

  String get levelLabel {
    if (currentLevel == null && totalLevels == null) return '—';
    return '${currentLevel ?? '—'} / ${totalLevels ?? '—'}';
  }

  /// Division · Area · Market (skips empty parts).
  String get locationLabel {
    return [
      divisionName.trim(),
      areaName.trim(),
      marketName.trim(),
    ].where((s) => s.isNotEmpty).join(' · ');
  }

  factory PosB2bPendingApprovalItem.fromJson(Map<String, dynamic> json) {
    return PosB2bPendingApprovalItem(
      trackingId: _toInt(json['trackingId']) ?? 0,
      referenceId: _toInt(json['referenceId']),
      referenceCode: json['referenceCode']?.toString() ?? '',
      billNumber: json['billNumber']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? '',
      phoneNo: json['phoneNo']?.toString() ?? '',
      divisionName: json['divisionName']?.toString() ?? '',
      areaName: json['areaName']?.toString() ?? '',
      marketName: json['marketName']?.toString() ?? '',
      storeCode: json['storeCode']?.toString() ?? '',
      storeName: json['storeName']?.toString() ?? '',
      saleDate: _parseDate(json['saleDate']),
      netPayable: _toDouble(json['netPayable']),
      status: json['status']?.toString() ?? '',
      currentLevel: _toInt(json['currentLevel']),
      totalLevels: _toInt(json['totalLevels']),
      submittedByName: json['submittedByName']?.toString() ?? '',
      submittedAt: _parseDate(json['submittedAt']),
      departmentName: json['departmentName']?.toString() ?? '',
    );
  }
}

int? _toInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

double _toDouble(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0;
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
