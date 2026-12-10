class ApiConfig {
  ApiConfig._();

  static const String lanBaseUrl = 'http://152.42.172.45';
  //static const String lanBaseUrl = 'http://192.168.7.76:8081';

  /// Only when API runs on the **same PC** as the Android emulator (not a remote server).
  static const String androidEmulatorBaseUrl = 'http://10.0.2.2:8081';

  /// API is on another machine (192.168.7.72); app runs from 192.168.7.76 — use LAN IP.
  static const String baseUrl = lanBaseUrl;

  static Uri endpoint(String path) {
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$normalized');
  }

  /// Login `paymentMethods.providers[].imageUrl` → full URL for [Image.network].
  ///
  /// Example: `/uploads/payment-method-images/abc.jpg`
  /// → `http://192.168.7.72:8081/uploads/payment-method-images/abc.jpg`
  static String? resolveImageUrl(String? imageUrl) {
    final raw = imageUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    return endpoint(raw).toString();
  }

  static final Uri login = endpoint('/api/mobile/auth/login');
  static final Uri posSignIn = endpoint('/api/mobile/pos/signin');
  static final Uri posSignOut = endpoint('/api/mobile/pos/signin/signout');

  static Uri posSignInStatus({String? terminalCode}) =>
      endpoint('/api/mobile/pos/signin/status').replace(
        queryParameters: terminalCode != null && terminalCode.isNotEmpty
            ? {'terminalCode': terminalCode}
            : null,
      );
  static final Uri deviceBind = endpoint('/api/mobile/pos/devices/bind');
  static final Uri deviceUnbind = endpoint('/api/mobile/pos/devices/unbind');

  static final Uri expressSavePrint = endpoint(
    '/api/mobile/sales/pos/express/bills/save-print',
  );

  static final Uri expressBillSearch = endpoint(
    '/api/mobile/sales/pos/express/bills/search',
  );

  static final Uri getPassLookup = endpoint(
    '/api/mobile/sales/pos/get-pass/lookup',
  );

  /// GET `/api/mobile/sales/pos/sales-return/slips/by-number`
  static Uri salesReturnSlipByNumber({
    required String returnNumber,
    String? paymentMethod,
  }) {
    final params = <String, String>{
      'returnNumber': returnNumber.trim(),
      if (paymentMethod != null && paymentMethod.trim().isNotEmpty)
        'paymentMethod': paymentMethod.trim(),
    };
    return endpoint('/api/mobile/sales/pos/sales-return/slips/by-number')
        .replace(queryParameters: params);
  }

  static final Uri getPassConfirm = endpoint(
    '/api/mobile/sales/pos/get-pass/confirm',
  );

  /// GET `/api/mobile/sales/pos/b2b/billing/pending-approval`
  static final Uri b2bPendingApprovalList = endpoint(
    '/api/mobile/sales/pos/b2b/billing/pending-approval',
  );

  /// GET `/api/mobile/sales/pos/b2b/billing/pending-approval/bills/{billId}`
  static Uri b2bPendingApprovalBill(int billId) =>
      endpoint('/api/mobile/sales/pos/b2b/billing/pending-approval/bills/$billId');

  /// POST `/api/mobile/sales/pos/b2b/billing/pending-approval/approve/{trackingId}`
  static Uri b2bPendingApprovalApprove(int trackingId) => endpoint(
    '/api/mobile/sales/pos/b2b/billing/pending-approval/approve/$trackingId',
  );

  /// POST `/api/mobile/sales/pos/b2b/billing/pending-approval/reject/{trackingId}`
  static Uri b2bPendingApprovalReject(int trackingId) => endpoint(
    '/api/mobile/sales/pos/b2b/billing/pending-approval/reject/$trackingId',
  );

  /// GET `/api/mobile/sales/pos/express/document-numbers/next`
  static Uri expressNextDocumentNumbers({
    String? saleDate,
    String? terminalCode,
    int? storeId,
  }) {
    return endpoint(
      '/api/mobile/sales/pos/express/document-numbers/next',
    ).replace(
      queryParameters: <String, String>{
        if (saleDate != null && saleDate.isNotEmpty) 'saleDate': saleDate,
        if (terminalCode != null && terminalCode.isNotEmpty)
          'terminalCode': terminalCode,
        if (storeId != null && storeId > 0) 'storeId': '$storeId',
      },
    );
  }

  static final Uri posSettlementSubmit = endpoint(
    '/api/mobile/pos/settlement/submit',
  );

  static Uri posSettlementCurrent({required String terminalCode}) => endpoint(
    '/api/mobile/pos/settlement/current',
  ).replace(queryParameters: {'terminalCode': terminalCode});

  static Uri posSettlementById(int id) =>
      endpoint('/api/mobile/pos/settlement/$id');

  /// GET `/api/mobile/accounts/stakeholders-customer?page=&size=&search=&customerType=&businessUnitId=`
  static Uri stakeholdersCustomer({
    required int page,
    required int size,
    String search = '',
    String? customerType,
    int? businessUnitId,
  }) {
    final params = <String, String>{
      'page': '$page',
      'size': '$size',
      if (search.isNotEmpty) 'search': search,
      if (customerType != null && customerType.isNotEmpty)
        'customerType': customerType,
      if (businessUnitId != null && businessUnitId > 0)
        'businessUnitId': '$businessUnitId',
    };
    return endpoint(
      '/api/mobile/accounts/stakeholders-customer',
    ).replace(queryParameters: params);
  }

  /// GET `/api/mobile/sales/pos/express/customers/search?query=&businessUnitId=`
  ///
  /// Returns active CASH customers scoped to the logged-in business unit
  /// (`is_master = false`, `business_unit_id = businessUnitId`, `customer_type = 'CASH'`).
  static Uri expressCustomersSearch({
    String query = '',
    int? businessUnitId,
  }) {
    final params = <String, String>{
      if (query.isNotEmpty) 'query': query,
      if (businessUnitId != null && businessUnitId > 0)
        'businessUnitId': '$businessUnitId',
    };
    return endpoint(
      '/api/mobile/sales/pos/express/customers/search',
    ).replace(queryParameters: params.isEmpty ? null : params);
  }

  /// GET `/api/mobile/inventory/items?page=&size=&search=`
  static Uri inventoryItems({
    required int page,
    required int size,
    String search = '',
  }) {
    return endpoint('/api/mobile/inventory/items').replace(
      queryParameters: <String, String>{
        'page': '$page',
        'size': '$size',
        'search': search,
      },
    );
  }

  /// GET `/api/mobile/sales/pos/express/category-sub-groups?organizationId=`
  static Uri expressCategorySubGroups({required int organizationId}) {
    return endpoint('/api/mobile/sales/pos/express/category-sub-groups').replace(
      queryParameters: <String, String>{
        'organizationId': '$organizationId',
      },
    );
  }

  /// GET `/api/mobile/sales/pos/express/items/search?query=&page=&size=&storeId=`
  ///
  /// Returns saleable POS items with store-scoped [availableQty].
  static Uri expressItemsSearch({
    required int page,
    required int size,
    String query = '',
    int? storeId,
    int? subGroupId,
    int? organizationId,
  }) {
    return endpoint('/api/mobile/sales/pos/express/items/search').replace(
      queryParameters: <String, String>{
        'page': '$page',
        'size': '$size',
        if (query.isNotEmpty) 'query': query,
        if (storeId != null) 'storeId': '$storeId',
        if (subGroupId != null) 'subGroupId': '$subGroupId',
        if (organizationId != null) 'organizationId': '$organizationId',
      },
    );
  }
}
