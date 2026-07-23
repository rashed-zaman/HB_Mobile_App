/// Bill + issue detail returned by Get Pass lookup/confirm APIs.
class GetPassDetail {
  const GetPassDetail({
    required this.billId,
    required this.billNumber,
    this.billType,
    this.saleDate,
    this.customerName,
    this.phoneNo,
    this.storeCode,
    this.storeName,
    this.issueStatus,
    this.isGatePass = false,
    this.canGetPass = false,
    this.items = const [],
    this.issues = const [],
  });

  final int billId;
  final String billNumber;
  final String? billType;
  final String? saleDate;
  final String? customerName;
  final String? phoneNo;
  final String? storeCode;
  final String? storeName;
  final String? issueStatus;
  final bool isGatePass;
  final bool canGetPass;
  final List<GetPassItemRow> items;
  final List<GetPassIssueRow> issues;

  factory GetPassDetail.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'];
    final issuesRaw = json['issues'];
    return GetPassDetail(
      billId: _asInt(json['billId']) ?? 0,
      billNumber: json['billNumber']?.toString() ?? '',
      billType: json['billType']?.toString(),
      saleDate: json['saleDate']?.toString(),
      customerName: json['customerName']?.toString(),
      phoneNo: json['phoneNo']?.toString(),
      storeCode: json['storeCode']?.toString(),
      storeName: json['storeName']?.toString(),
      issueStatus: json['issueStatus']?.toString(),
      isGatePass: json['isGatePass'] == true,
      canGetPass: json['canGetPass'] == true,
      items: itemsRaw is List
          ? itemsRaw
              .whereType<Map>()
              .map((e) => GetPassItemRow.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      issues: issuesRaw is List
          ? issuesRaw
              .whereType<Map>()
              .map((e) => GetPassIssueRow.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
    );
  }
}

class GetPassItemRow {
  const GetPassItemRow({
    this.billItemId,
    this.lineNumber,
    this.itemCode,
    this.itemName,
    this.orderedQty,
    this.issuedQty,
    this.remainingQty,
    this.lineStatus,
  });

  final int? billItemId;
  final int? lineNumber;
  final String? itemCode;
  final String? itemName;
  final double? orderedQty;
  final double? issuedQty;
  final double? remainingQty;
  final String? lineStatus;

  factory GetPassItemRow.fromJson(Map<String, dynamic> json) {
    return GetPassItemRow(
      billItemId: _asInt(json['billItemId']),
      lineNumber: _asInt(json['lineNumber']),
      itemCode: json['itemCode']?.toString(),
      itemName: json['itemName']?.toString(),
      orderedQty: _asDouble(json['orderedQty']),
      issuedQty: _asDouble(json['issuedQty']),
      remainingQty: _asDouble(json['remainingQty']),
      lineStatus: json['lineStatus']?.toString(),
    );
  }
}

class GetPassIssueRow {
  const GetPassIssueRow({
    this.issueId,
    this.issueNumber,
    this.issueDocNo,
    this.issueDate,
    this.issuedBy,
    this.isGetPass = false,
    this.getPassAt,
    this.getPassBy,
    this.lines = const [],
  });

  final int? issueId;
  final String? issueNumber;
  final String? issueDocNo;
  final String? issueDate;
  final String? issuedBy;
  final bool isGetPass;
  final String? getPassAt;
  final int? getPassBy;
  final List<GetPassIssueLineRow> lines;

  factory GetPassIssueRow.fromJson(Map<String, dynamic> json) {
    final linesRaw = json['lines'];
    return GetPassIssueRow(
      issueId: _asInt(json['issueId']),
      issueNumber: json['issueNumber']?.toString(),
      issueDocNo: json['issueDocNo']?.toString(),
      issueDate: json['issueDate']?.toString(),
      issuedBy: json['issuedBy']?.toString(),
      isGetPass: json['isGetPass'] == true,
      getPassAt: json['getPassAt']?.toString(),
      getPassBy: _asInt(json['getPassBy']),
      lines: linesRaw is List
          ? linesRaw
              .whereType<Map>()
              .map((e) =>
                  GetPassIssueLineRow.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
    );
  }
}

class GetPassIssueLineRow {
  const GetPassIssueLineRow({
    this.lineNumber,
    this.itemCode,
    this.itemName,
    this.issuedQty,
  });

  final int? lineNumber;
  final String? itemCode;
  final String? itemName;
  final double? issuedQty;

  factory GetPassIssueLineRow.fromJson(Map<String, dynamic> json) {
    return GetPassIssueLineRow(
      lineNumber: _asInt(json['lineNumber']),
      itemCode: json['itemCode']?.toString(),
      itemName: json['itemName']?.toString(),
      issuedQty: _asDouble(json['issuedQty']),
    );
  }
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

double? _asDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}
