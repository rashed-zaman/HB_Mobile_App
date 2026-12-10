import '../config/api_config.dart';

/// Parsed login / POS context from mobile auth APIs.
class EmployeeOrgMapping {
  const EmployeeOrgMapping({
    required this.organizationId,
    required this.organizationName,
    this.organizationEmail = '',
    this.organizationPhone = '',
    required this.businessUnitId,
    required this.businessUnitName,
    this.businessUnitEmail = '',
    this.businessUnitPhone = '',
    required this.locationId,
    required this.locationCode,
    required this.locationName,
    required this.storeId,
    required this.storeCode,
    required this.storeName,
    this.isActive = true,
    this.isDefault = false,
  });

  final int organizationId;
  final String organizationName;
  final String organizationEmail;
  final String organizationPhone;
  final int businessUnitId;
  final String businessUnitName;
  final String businessUnitEmail;
  final String businessUnitPhone;
  final int locationId;
  final String locationCode;
  final String locationName;
  final int storeId;
  final String storeCode;
  final String storeName;
  final bool isActive;
  final bool isDefault;

  factory EmployeeOrgMapping.fromJson(Map<String, dynamic> json) {
    return EmployeeOrgMapping(
      organizationId: json['organizationId'] as int? ?? 0,
      organizationName: json['organizationName'] as String? ?? '',
      organizationEmail: (json['organizationEmail'] as String? ?? '').trim(),
      organizationPhone: (json['organizationPhone'] as String? ?? '').trim(),
      businessUnitId: json['businessUnitId'] as int? ?? 0,
      businessUnitName: json['businessUnitName'] as String? ?? '',
      businessUnitEmail: (json['businessUnitEmail'] as String? ?? '').trim(),
      businessUnitPhone: (json['businessUnitPhone'] as String? ?? '').trim(),
      locationId: json['locationId'] as int? ?? 0,
      locationCode: json['locationCode'] as String? ?? '',
      locationName: json['locationName'] as String? ?? '',
      storeId: json['storeId'] as int? ?? 0,
      storeCode: json['storeCode'] as String? ?? '',
      storeName: json['storeName'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? true,
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }
}

class PosTerminalInfo {
  const PosTerminalInfo({
    required this.terminalId,
    required this.terminalCode,
    required this.name,
    required this.locationId,
    required this.locationCode,
    required this.locationName,
    required this.channel,
    required this.billType,
  });

  final int terminalId;
  final String terminalCode;
  final String name;
  final int locationId;
  final String locationCode;
  final String locationName;
  final String channel;
  final String billType;

  factory PosTerminalInfo.fromJson(Map<String, dynamic> json) {
    return PosTerminalInfo(
      terminalId: json['terminalId'] as int? ?? 0,
      terminalCode: json['terminalCode'] as String? ?? '',
      name: json['name'] as String? ?? '',
      locationId: json['locationId'] as int? ?? 0,
      locationCode: json['locationCode'] as String? ?? '',
      locationName: json['locationName'] as String? ?? '',
      channel: json['channel'] as String? ?? '',
      billType: json['billType'] as String? ?? '',
    );
  }
}

class DeviceShiftInfo {
  const DeviceShiftInfo({
    required this.active,
    this.occupiedByAnotherUser = false,
    this.employeeId,
    this.employeeName,
    this.username,
    this.signinId,
    this.terminalCode,
    this.terminalName,
    this.signinDatetime,
    this.shiftOpen = false,
    this.pendingSettlement = false,
    this.settlementAccepted = false,
  });

  final bool active;
  final bool occupiedByAnotherUser;
  final int? employeeId;
  final String? employeeName;
  final String? username;
  final int? signinId;
  final String? terminalCode;
  final String? terminalName;
  final String? signinDatetime;
  final bool shiftOpen;
  final bool pendingSettlement;
  final bool settlementAccepted;

  factory DeviceShiftInfo.fromJson(Map<String, dynamic> json) {
    return DeviceShiftInfo(
      active: json['active'] as bool? ?? false,
      occupiedByAnotherUser: json['occupiedByAnotherUser'] as bool? ?? false,
      employeeId: json['employeeId'] as int?,
      employeeName: json['employeeName'] as String?,
      username: json['username'] as String?,
      signinId: json['signinId'] as int?,
      terminalCode: json['terminalCode'] as String?,
      terminalName: json['terminalName'] as String?,
      signinDatetime: json['signinDatetime'] as String?,
      shiftOpen: json['shiftOpen'] as bool? ?? false,
      pendingSettlement: json['pendingSettlement'] as bool? ?? false,
      settlementAccepted: json['settlementAccepted'] as bool? ?? false,
    );
  }

  DeviceShiftInfo copyWith({
    bool? active,
    bool? occupiedByAnotherUser,
    int? employeeId,
    String? employeeName,
    String? username,
    int? signinId,
    String? terminalCode,
    String? terminalName,
    String? signinDatetime,
    bool? shiftOpen,
    bool? pendingSettlement,
    bool? settlementAccepted,
  }) {
    return DeviceShiftInfo(
      active: active ?? this.active,
      occupiedByAnotherUser: occupiedByAnotherUser ?? this.occupiedByAnotherUser,
      employeeId: employeeId ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      username: username ?? this.username,
      signinId: signinId ?? this.signinId,
      terminalCode: terminalCode ?? this.terminalCode,
      terminalName: terminalName ?? this.terminalName,
      signinDatetime: signinDatetime ?? this.signinDatetime,
      shiftOpen: shiftOpen ?? this.shiftOpen,
      pendingSettlement: pendingSettlement ?? this.pendingSettlement,
      settlementAccepted: settlementAccepted ?? this.settlementAccepted,
    );
  }
}

class PosAccessInfo {
  const PosAccessInfo({
    required this.locationId,
    required this.locationCode,
    required this.locationName,
    required this.terminals,
    this.enforcement = '',
  });

  final int locationId;
  final String locationCode;
  final String locationName;
  final List<PosTerminalInfo> terminals;
  final String enforcement;

  PosTerminalInfo? get defaultTerminal =>
      terminals.isNotEmpty ? terminals.first : null;

  factory PosAccessInfo.fromJson(Map<String, dynamic> json) {
    final rawTerminals = json['terminals'];
    final terminals = rawTerminals is List
        ? rawTerminals
            .whereType<Map<String, dynamic>>()
            .map(PosTerminalInfo.fromJson)
            .toList()
        : <PosTerminalInfo>[];

    return PosAccessInfo(
      locationId: json['locationId'] as int? ?? 0,
      locationCode: json['locationCode'] as String? ?? '',
      locationName: json['locationName'] as String? ?? '',
      terminals: terminals,
      enforcement: json['enforcement'] as String? ?? '',
    );
  }
}

/// One payment option from login `paymentMethods[].providers[]`.
class PaymentMethodProvider {
  const PaymentMethodProvider({
    required this.id,
    required this.orgId,
    required this.methodType,
    this.providerName,
    this.isDefault = false,
    this.isActive = true,
    this.iconImage,
    this.imageUrl,
  });

  final int id;
  final int orgId;
  final String methodType;
  final String? providerName;
  final bool isDefault;
  final bool isActive;
  final String? iconImage;
  final String? imageUrl;

  factory PaymentMethodProvider.fromJson(Map<String, dynamic> json) {
    return PaymentMethodProvider(
      id: json['id'] as int? ?? 0,
      orgId: json['orgId'] as int? ?? 0,
      methodType: (json['methodType'] as String? ?? '').toUpperCase(),
      providerName: json['providerName'] as String?,
      isDefault: json['isDefault'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      iconImage: json['iconImage'] as String?,
      imageUrl: json['imageUrl'] as String?,
    );
  }

  /// Full image URL from login `imageUrl` (not `iconImage`).
  String? get fullImageUrl => ApiConfig.resolveImageUrl(imageUrl);
}

/// Login `paymentMethods[]` group (CASH, MFS, CARD, BANK).
class PaymentMethodGroup {
  const PaymentMethodGroup({
    required this.methodType,
    required this.providers,
  });

  final String methodType;
  final List<PaymentMethodProvider> providers;

  List<PaymentMethodProvider> get activeProviders =>
      providers.where((p) => p.isActive).toList();

  PaymentMethodProvider? get defaultProvider {
    final active = activeProviders;
    if (active.isEmpty) return null;
    return active.firstWhere(
      (p) => p.isDefault,
      orElse: () => active.first,
    );
  }

  factory PaymentMethodGroup.fromJson(Map<String, dynamic> json) {
    final rawProviders = json['providers'];
    final providers = rawProviders is List
        ? rawProviders
            .whereType<Map<String, dynamic>>()
            .map(PaymentMethodProvider.fromJson)
            .toList()
        : <PaymentMethodProvider>[];

    return PaymentMethodGroup(
      methodType: (json['methodType'] as String? ?? '').toUpperCase(),
      providers: providers,
    );
  }
}
