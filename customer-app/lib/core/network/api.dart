import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import 'api_client.dart';

/// 1:1 port of the React Native `app/services/*.js` modules and `app/config/urls.js`.
/// Endpoint paths, parameter names and defaults are unchanged.
class FixpapaApi {
  FixpapaApi(this._c);
  final ApiClient _c;
  static const _page = AppConfig.pageSize;

  // ------------------------------------------------------------------ master
  Future<ApiResponse> getAllStates({Object countryID = '101'}) => _c.get('master', 'states', {'countryID': countryID});
  Future<ApiResponse> getAllCities({Object stateID = '', Object countryID = '101'}) =>
      _c.get('master', 'cities', {'stateID': stateID, 'countryID': countryID});
  Future<ApiResponse> getAllBrands({String searchFilter = '', Object highlighted = 1}) =>
      _c.get('master', 'brands', {'searchFilter': searchFilter, 'highlighted': highlighted});
  Future<ApiResponse> getAllProductCategories({required String categoryType, String searchFilter = '', Object highlighted = ''}) =>
      _c.get('master', 'product-categories', {'categoryType': categoryType, 'searchFilter': searchFilter, 'highlighted': highlighted});
  Future<ApiResponse> getAllServices({String searchFilter = '', Object productCategoryID = ''}) =>
      _c.get('master', 'services', {'searchFilter': searchFilter, 'productCategoryID': productCategoryID});
  Future<ApiResponse> getAllSubServices({Object serviceFilter = '', String searchFilter = ''}) =>
      _c.get('master', 'sub-services', {'serviceFilter': serviceFilter, 'searchFilter': searchFilter});
  Future<ApiResponse> getGeoLocation({required String address}) => _c.get('master', 'geo-location', {'address': address});
  Future<ApiResponse> getReverseGeoLocation({required Object lat, required Object long}) =>
      _c.get('master', 'reverse-geo-location', {'lat': lat, 'long': long});
  Future<ApiResponse> getSiteSetting() => _c.get('master', 'site-settings');
  Future<ApiResponse> getSiteBanners({String bannerType = 'banner'}) => _c.get('master', 'site-banners', {'bannerType': bannerType});
  Future<ApiResponse> getFAQs({String searchFilter = '', String faqType = 'common', String faqUserType = '', Object highlighted = ''}) =>
      _c.get('master', 'faqs', {'searchFilter': searchFilter, 'faqType': faqType, 'faqUserType': faqUserType, 'highlighted': highlighted});
  Future<ApiResponse> getTestimonials({String searchFilter = '', Object highlighted = '', String reviewType = 'video'}) =>
      _c.get('master', 'testimonials', {'searchFilter': searchFilter, 'highlighted': highlighted, 'reviewType': reviewType});
  Future<ApiResponse> getAllProductCategoryBrands({String searchFilter = '', Object productCategoryID = '', String categoryType = ''}) =>
      _c.get('master', 'product-category-brands', {'searchFilter': searchFilter, 'productCategoryID': productCategoryID, 'categoryType': categoryType});
  Future<ApiResponse> getServiceCenters({int page = 1, int limit = _page, String brand = '', String category = ''}) =>
      _c.get('master', 'service-centers', {'page': page, 'limit': limit, 'brand': brand, 'category': category});
  Future<ApiResponse> submitContactQuery({required String name, required String email, required String mobile, required String message}) =>
      _c.post('master', 'submit-contact-query', {'name': name, 'email': email, 'mobile': mobile, 'message': message});
  Future<ApiResponse> getEWasteItems() => _c.get('master', 'ewaste-items');
  Future<ApiResponse> submitEWasteQuery({
    String name = '',
    String email = '',
    String mobile = '',
    String firmName = '',
    String address = '',
    Object countryID = 101,
    Object stateID = 0,
    Object cityID = 0,
    String pincode = '',
    List<Map<String, dynamic>> items = const [],
    num estimatedCost = 0,
  }) =>
      _c.post('master', 'submit-ewaste-query', {
        'name': name, 'email': email, 'mobile': mobile, 'firmName': firmName, 'address': address, 'countryID': countryID,
        'stateID': stateID, 'cityID': cityID, 'pincode': pincode, 'items': items, 'estimatedCost': estimatedCost,
      });

  // ------------------------------------------------------------------ auth
  Future<ApiResponse> login({
    required String mobile,
    String fullName = '',
    String email = '',
    String partnerCode = '',
    String firmName = '',
    String customerAccountType = 'individual',
    String? deviceID,
    String? deviceIP,
    String? deviceToken,
    String deviceType = 'web',
    String appVersion = 'web',
  }) =>
      _c.post('auth', 'login', {
        'mobile': mobile, 'fullName': fullName, 'email': email, 'partnerCode': partnerCode, 'firmName': firmName,
        'customerAccountType': customerAccountType, 'deviceID': deviceID, 'deviceIP': deviceIP, 'deviceToken': deviceToken,
        'deviceType': deviceType, 'appVersion': appVersion,
      });
  Future<ApiResponse> sendVerificationOTP({required String mobile}) => _c.post('auth', 'send-verification-otp', {'mobile': mobile});
  Future<ApiResponse> verifyOTP({required String mobile, required String otp, String? deviceIP, String? deviceID, String deviceType = 'web', String appVersion = 'web'}) =>
      _c.post('auth', 'otp-verification',
          {'mobile': mobile, 'otp': otp, 'deviceIP': deviceIP, 'deviceID': deviceID, 'deviceType': deviceType, 'appVersion': appVersion});
  Future<ApiResponse> logout({String? deviceID, String? deviceIP, String deviceType = 'web', String appVersion = 'web'}) =>
      _c.post('auth', 'logout', {'deviceID': deviceID, 'deviceIP': deviceIP, 'deviceType': deviceType, 'appVersion': appVersion});
  Future<ApiResponse> refreshDeviceToken({required String deviceID, required String deviceToken}) =>
      _c.post('auth', 'refresh-device-token', {'deviceID': deviceID, 'deviceToken': deviceToken});

  // ------------------------------------------------------------------ profile
  Future<ApiResponse> getCustomerProfileDetail() => _c.get('profile', 'customer-profile-details');
  Future<ApiResponse> updateCustomerAvatar(String filePath) async => _c.multipart('profile', 'update-customer-avatar',
      FormData.fromMap({'customerAvatar': await MultipartFile.fromFile(filePath, filename: filePath.split('/').last)}));
  Future<ApiResponse> updateCustomerProfile({
    required String fullName,
    String firmName = '',
    required String mobile,
    required String email,
    String about = '',
    Object hasPartnerCode = 0,
    String partnerCode = '',
    String customerAccountType = 'individual',
  }) =>
      _c.post('profile', 'update-customer-profile', {
        'fullName': fullName, 'firmName': firmName, 'mobile': mobile, 'email': email, 'about': about,
        'hasPartnerCode': hasPartnerCode, 'partnerCode': partnerCode, 'customerAccountType': customerAccountType,
      });
  Future<ApiResponse> getAllCustomerAddress({String searchFilter = '', String statusFilter = ''}) =>
      _c.get('profile', 'customer-addresses', {'searchFilter': searchFilter, 'statusFilter': statusFilter});
  Future<ApiResponse> addCustomerAddress(Map<String, Object?> p) => _c.post('profile', 'add-customer-address', {'isDefault': 0, ...p});
  Future<ApiResponse> updateCustomerAddress(Map<String, Object?> p) => _c.post('profile', 'update-customer-address', {'isDefault': 0, ...p});
  Future<ApiResponse> updateCustomerAddressStatus({required Object addressID, required String status}) =>
      _c.post('profile', 'update-customer-address-status', {'addressID': addressID, 'status': status});
  Future<ApiResponse> getAllCustomerBranch({String subCustomerID = '', String cityFilter = '', String stateFilter = '', String statusFilter = ''}) =>
      _c.get('profile', 'customer-branches',
          {'subCustomerID': subCustomerID, 'cityFilter': cityFilter, 'stateFilter': stateFilter, 'statusFilter': statusFilter});
  Future<ApiResponse> addCustomerBranch(Map<String, Object?> p) => _c.post('profile', 'add-customer-branch', p);

  /// NOTE: the RN version referenced an undefined `designation` variable here and threw
  /// before sending; the request below sends exactly the fields that call intended.
  Future<ApiResponse> updateCustomerBranch(Map<String, Object?> p) => _c.post('profile', 'update-customer-branch', p);
  Future<ApiResponse> updateBranchStatus({required Object branchID, required String status}) =>
      _c.post('profile', 'update-customer-branch-status', {'branchID': branchID, 'status': status});
  Future<ApiResponse> getWalletTransactions({int page = 1, int limit = _page}) =>
      _c.get('profile', 'wallet-transactions', {'page': page, 'limit': limit});

  // ------------------------------------------------------------------ notification
  Future<ApiResponse> getAllNotifications() => _c.get('notification', 'notifications');
  Future<ApiResponse> getNotificationSetting() => _c.get('notification', 'notifications-settings');
  Future<ApiResponse> updateNotificationSetting(List<Map<String, dynamic>> notificationSettingDetails) =>
      _c.post('notification', 'update-notifications-settings', {'notificationSettingDetails': notificationSettingDetails});

  // ------------------------------------------------------------------ amc
  Future<ApiResponse> getAllAMCs() => _c.get('amc', 'amc-plans');
  Future<ApiResponse> getAMCPlanDetail({required Object amcPlanID}) => _c.get('amc', 'amc-plan-details', {'amcPlanID': amcPlanID});

  // ------------------------------------------------------------------ service call
  Future<ApiResponse> getAllServiceCallCounts({String branchFilter = ''}) =>
      _c.get('service-call', 'service-call-count', {'branchFilter': branchFilter});
  Future<ApiResponse> getAllServiceCalls({
    int page = 1,
    int limit = _page,
    String branchFilter = '',
    String stateFilter = '',
    String cityFilter = '',
    String callTypeFilter = '',
    String amcCallTypeFilter = '',
    String statusFilter = '',
  }) =>
      _c.get('service-call', 'service-calls', {
        'page': page, 'limit': limit, 'branchFilter': branchFilter, 'stateFilter': stateFilter, 'cityFilter': cityFilter,
        'callTypeFilter': callTypeFilter, 'amcCallTypeFilter': amcCallTypeFilter, 'statusFilter': statusFilter,
      });
  Future<ApiResponse> getServiceCallDetail({required Object serviceCallID}) =>
      _c.get('service-call', 'service-call-details', {'serviceCallID': serviceCallID});
  Future<ApiResponse> createServiceCall(Map<String, Object?> p) => _c.post('service-call', 'create-service-call', p);
  Future<ApiResponse> updateServiceCall({required Object serviceCallID, required String customerComments, required String status}) =>
      _c.post('service-call', 'update-service-call-status', {'serviceCallID': serviceCallID, 'customerComments': customerComments, 'status': status});
  Future<ApiResponse> updateServiceCallItemStatus({required Object serviceCallID, required Object serviceCallItemID, required String status, required String customerComments}) =>
      _c.post('service-call', 'update-service-call-item-status',
          {'serviceCallID': serviceCallID, 'serviceCallItemID': serviceCallItemID, 'status': status, 'customerComments': customerComments});
  Future<ApiResponse> uploadServiceCallImages({required Object serviceCallID, required List<String> paths}) async {
    final form = FormData();
    form.fields.add(MapEntry('serviceCallID', '$serviceCallID'));
    for (final p in paths) {
      form.files.add(MapEntry('serviceCallImage', await MultipartFile.fromFile(p, filename: p.split('/').last)));
    }
    return _c.multipart('service-call', 'upload-service-call-image', form);
  }

  Future<ApiResponse> updateServiceCallReview(Map<String, Object?> p) => _c.post('service-call', 'update-service-call-review', {
        'serviceCallID': 0, 'partnerID': 0, 'partnerRating': 0, 'partnerReview': '', 'freelancerID': 0, 'freelancerRating': 0,
        'freelancerReview': '', 'engineerID': 0, 'engineerRating': 0, 'engineerReview': '', 'deliveryBoyID': 0,
        'deliveryBoyRating': 0, 'deliveryBoyReview': '', ...p,
      });

  // ------------------------------------------------------------------ order
  Future<ApiResponse> getCartItems() => _c.get('order', 'cart');
  Future<ApiResponse> addOrUpdateCartItem({Object cartID = 0, Object masterProductID = 0, Object productID = 0, Object partnerID = 0, Object rentalProductID = 0, int quantity = 0}) =>
      _c.post('order', 'update-to-cart', {
        'cartID': cartID, 'masterProductID': masterProductID, 'productID': productID, 'partnerID': partnerID,
        'rentalProductID': rentalProductID, 'quantity': quantity,
      });
  Future<ApiResponse> getWishlistItems() => _c.get('order', 'wishlist');
  Future<ApiResponse> addOrUpdateWishlistItem({Object wishlistID = 0, Object masterProductID = 0, Object productID = 0, Object partnerID = 0}) =>
      _c.post('order', 'update-to-wishlist', {'wishlistID': wishlistID, 'masterProductID': masterProductID, 'productID': productID, 'partnerID': partnerID});
  Future<ApiResponse> createQuotationRequest(Map<String, Object?> p) => _c.post('order/quotation', 'create-quotation', {
        'masterProductID': 0, 'productCategoryID': 0, 'brandID': 0, 'productName': '', 'requestedQuantity': 0,
        'requestedCost': 0, 'description': '', ...p,
      });
  Future<ApiResponse> generateRazorpayOrderID(Map<String, Object?> p) => _c.post('order', 'generate-razorpay-order-id', {
        'amcPlanID': 0, 'amcPlanDetail': null, 'serviceCallID': 0, 'orderType': '', 'orderItems': <Object>[], 'orderInfo': <String, Object>{},
        'couponInfo': <String, Object>{}, 'discount': 0, 'amountBeforeDiscount': 0, 'orderAmount': 0, 'billingAddressID': 0,
        'shippingAddressID': 0, 'shippingAddressType': '', 'billingAddressType': '', ...p,
      });
  Future<ApiResponse> verifyPaymentStatus({required String razorpayOrderID, required String razorpayPaymentID}) =>
      _c.post('order', 'verify-payment-status', {'razorpayOrderID': razorpayOrderID, 'razorpayPaymentID': razorpayPaymentID});
  Future<ApiResponse> verifyOrderStatus({required String razorpayOrderID, required String razorpayPaymentID, required String razorpaySignature}) =>
      _c.post('order', 'verify-order-status',
          {'razorpayOrderID': razorpayOrderID, 'razorpayPaymentID': razorpayPaymentID, 'razorpaySignature': razorpaySignature});
  Future<ApiResponse> getAllOrdersCount() => _c.get('order', 'order-count');
  Future<ApiResponse> getAllOrders({String search = '', String statusFilter = '', String startDate = '', String endDate = '', int page = 1, int limit = _page}) =>
      _c.get('order', 'all-orders',
          {'page': page, 'limit': limit, 'statusFilter': statusFilter, 'search': search, 'startDate': startDate, 'endDate': endDate});
  Future<ApiResponse> getOrderDetail({required String orderNumber}) => _c.get('order', 'detail', {'orderNumber': orderNumber});

  // ------------------------------------------------------------------ product
  Future<ApiResponse> getAllProducts({
    String search = '',
    String brand = '',
    String category = '',
    String type = '',
    String price = '',
    String sortBy = 'newest',
    String storage = '',
    String screen = '',
    String screenType = '',
    String gpuType = '',
    String gpuBrand = '',
    String ram = '',
    int page = 1,
    int limit = _page,
  }) =>
      _c.get('product', 'all-products', {
        'page': page, 'limit': limit, 'search': search, 'brand': brand, 'category': category, 'type': type, 'price': price,
        'sortBy': sortBy, 'storage': storage, 'screen': screen, 'screenType': screenType, 'gpuType': gpuType, 'gpuBrand': gpuBrand, 'ram': ram,
      });
  Future<ApiResponse> getProductDetail({String productSlug = '', Object productID = ''}) =>
      _c.get('product', 'detail', {'productSlug': productSlug, 'productID': productID});
  Future<ApiResponse> getAllProductFilters() => _c.get('product', 'all-product-filters');
  Future<ApiResponse> getAllRentalProducts(Map<String, Object?> f, {int page = 1, int limit = _page}) => _c.get('product/rental', 'all-products', {
        'page': page, 'limit': limit, 'search': '', 'brand': '', 'category': '', 'price': '', 'sortBy': 'newest', 'processor': '',
        'ram': '', 'storage': '', 'printerType': '', 'printerTechnology': '', 'projectorType': '', 'port': '', ...f,
      });
  Future<ApiResponse> getRentalProductDetail({required String productUniqueID}) =>
      _c.get('product/rental', 'detail', {'productUniqueID': productUniqueID});
  Future<ApiResponse> getAllRentalProductFilters({required String category}) => _c.get('product/rental', 'all-product-filters', {'category': category});

  // ------------------------------------------------------------------ technical support
  Future<ApiResponse> getTechnicalSupportEngineers({int page = 1, int limit = _page, String searchFilter = '', String yearFilter = '', String ratingFilter = '', String stateFilter = '', String cityFilter = ''}) =>
      _c.get('technical-support', 'engineers', {
        'searchFilter': searchFilter, 'yearFilter': yearFilter, 'ratingFilter': ratingFilter, 'stateFilter': stateFilter,
        'cityFilter': cityFilter, 'page': page, 'limit': limit,
      });
  Future<ApiResponse> technicalSupportInitiateChat({required Object engineerID}) => _c.post('technical-support', 'initiate-chat', {'engineerID': engineerID});
  Future<ApiResponse> getTechnicalSupportChatDetail({required Object chatID}) => _c.get('technical-support', 'chat-detail', {'chatID': chatID});
  Future<ApiResponse> getTechnicalSupportChatHistory({required Object chatID}) => _c.get('technical-support', 'chat-history', {'chatID': chatID});
  Future<ApiResponse> technicalSupportChat({required Object chatID, String? message, String? imagePath}) async {
    final form = FormData();
    form.fields.add(MapEntry('chatID', '$chatID'));
    if (imagePath != null) form.files.add(MapEntry('messageImage', await MultipartFile.fromFile(imagePath, filename: imagePath.split('/').last)));
    if (message != null && message.isNotEmpty) form.fields.add(MapEntry('message', message));
    return _c.multipart('technical-support', 'chat', form);
  }

  Future<ApiResponse> updateTechnicalSupportChatReview({required Object chatID, required Object engineerID, required Object ratings, required String customerComments}) =>
      _c.post('technical-support', 'chat-review', {'chatID': chatID, 'engineerID': engineerID, 'ratings': ratings, 'customerComments': customerComments});
  Future<ApiResponse> updateTechnicalSupportChatStatus({required Object chatID, num callCharge = 0, num chatDuration = 0, String status = '', String customerComments = ''}) =>
      _c.post('technical-support', 'chat-status',
          {'chatID': chatID, 'callCharge': callCharge, 'chatDuration': chatDuration, 'status': status, 'customerComments': customerComments});
}

final apiProvider = Provider<FixpapaApi>((ref) => FixpapaApi(ref.watch(apiClientProvider)));
