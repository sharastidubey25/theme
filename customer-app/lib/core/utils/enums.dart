// GENERATED from the React Native app's app/lib/enums.js — do not edit by hand.
// ignore_for_file: constant_identifier_names
import 'dart:ui';

const Map<String, String> enumAMCPlans = {
  'TotalServiceCalls': 'Total service calls',
  'CoveredGadgets': 'Gadgets covered',
  'AdditionalChargePerCall': 'Additional charge per call',
  'CoveredDevices': 'Number of Devices Covered',
  'EngineerVisitTime': 'Engineer visit time duration (in Business Working Hours)',
  'OnSiteSupport': 'On Site Support',
  'DiscountOnRefurbished': 'Discount on Refurbished Products',
  'AdditionalTenure': 'Additional tenure',
  'HealthReport': 'Health report of all device',
  'ReportHistory': 'Report history of all service',
  'MultiLocationInSameCity': 'Multi location cover in same city',
  'DedicatedEngineer': 'Dedicated engineer to attend the call',
};

const Map<String, String> enumChatStatus = {
  '': '-',
  'active': 'Call Active',
  'pending': 'Waiting for Engineer',
  'rejected': 'Call Rejected',
  'cancelled_by_engineer': 'Call Cancelled by Engineer',
  'cancelled_by_customer': 'Call Cancelled by Customer',
  'completed': 'Available',
};

const Map<String, Color> enumChatStatusColor = {
  'active': Color(0xFF2B358C),
  'pending': Color(0xFFFFCC00),
  'rejected': Color(0xFFBB4213),
  'cancelled_by_engineer': Color(0xFFC91433),
  'cancelled_by_customer': Color(0xFFC91433),
  'completed': Color(0xFF146C43),
};

const Map<String, String> enumCustomerAccountType = {
  'individual': 'B2C',
  'firm': 'B2B',
};

const Map<String, Color> enumCustomerAccountTypeColor = {
  'individual': Color(0xFF2B358C),
  'firm': Color(0xFF146C43),
};

const Map<String, String> enumCustomerAdminType = {
  '0': 'Admin',
  '1': 'Sub Admin',
};

const Map<String, Color> enumCustomerAdminTypeColor = {
  '0': Color(0xFF2B358C),
  '1': Color(0xFFFFCC00),
};

const Map<String, String> enumCustomerType = {
  'fixpapa': 'FixPapa',
  'partner': 'Partner',
};

const Map<String, Color> enumCustomerTypeColor = {
  'fixpapa': Color(0xFF2B358C),
  'partner': Color(0xFF146C43),
};

const Map<String, String> enumDateFormat = {
  '': '-',
  'DDMMYYYY': 'DD/MM/YYYY',
  'DashDDMMYYYY': 'DD-MM-YYYY',
  'DashYYYYMMDD': 'YYYY-MM-DD',
  'MMMDDYYYY': 'MMM DD, YYYY',
  'DDMMMYYYY': 'DD MMM, YYYY',
};

const Map<String, String> enumFAQType = {
  '': '-',
  'user_specific': 'User Specific',
  'common': 'Common',
};

const Map<String, Color> enumFAQTypeColor = {
  'user_specific': Color(0xFFFFCC00),
  'common': Color(0xFF2B358C),
};

const List<String> enumFullDays = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

const List<String> enumFullMonths = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

const Map<String, String> enumGlobalMessages = {
  'networkRequestError': 'Unable to connect to internet. Please check your connection.',
  'somethingWentWrong': 'Something went wrong. Please try again later.',
  'serverError': 'Server error. Please try again or Contact the administrator.',
  'loginError': 'Unable to process your authentication. Please try again or contact administrator.',
  'networkRequestFailed': ' Network request failed.',
};

const Map<String, String> enumNotificationType = {
  'newProductAvailable': 'New product available',
  'OrderUpdates': 'Order updates',
  'DiscountSell': 'Discount Or Sales',
};

const Map<String, String> enumOrderStatus = {
  '': '-',
  'initiated': 'Order initiated',
  'pending': 'Order pending',
  'accepted': 'Order accepted',
  'delivered': 'Order delivered',
  'cancelledrequested': 'Cancellation requested',
  'cancelled': 'Cancelled',
  'exchangerequested': 'Exchange requested',
  'exchangeinitiated': 'Exchange initiated',
  'exchanged': 'Exchanged',
  'returnrequested': 'Return requested',
  'returninitiated': 'Return Initiated',
  'returned': 'Returned',
  'refunded': 'Refunded',
  'completed': 'Completed',
  'created': 'Order have not placed',
  'success': 'Order placed successfully',
  'failed': 'Order failed',
};

const Map<String, Color> enumOrderStatusColor = {
  'initiated': Color(0xFF2B358C),
  'pending': Color(0xFF2933AA),
  'accepted': Color(0xFF2B358C),
  'delivered': Color(0xFF146C43),
  'cancelledrequested': Color(0xFFFFCC00),
  'cancelled': Color(0xFFC91433),
  'returnrequested': Color(0xFFFFCC00),
  'returninitiated': Color(0xFFF49043),
  'returned': Color(0xFFE25814),
  'exchangerequested': Color(0xFFFFCC00),
  'exchangeinitiated': Color(0xFFF49043),
  'exchanged': Color(0xFFE25814),
  'refunded': Color(0xFF146C43),
  'completed': Color(0xFF146C43),
  'created': Color(0xFFC91433),
  'success': Color(0xFF146C43),
  'failed': Color(0xFFC91433),
};

const Map<String, String> enumOrderStatusDescription = {
  '': '-',
  'initiated': 'Order initiated',
  'pending': 'Order pending',
  'accepted': 'Order accepted',
  'delivered': 'Your order has been delivered',
  'cancelledrequested': 'You requested for cancellation',
  'cancelled': 'Your cancellation request has been accepted',
  'exchangerequested': 'You requested for exchange',
  'exchangeinitiated': 'Your exchange request has been accepted',
  'exchanged': 'Your order has been exchanges',
  'returnrequested': 'You requested for returned',
  'returninitiated': 'Your return request has been accepted',
  'returned': 'Your order has been returned',
  'refunded': 'You get the refund',
  'completed': 'Completed',
  'created': 'Order have not placed',
  'success': 'Order placed successfully',
  'failed': 'Order failed',
};

const Map<String, String> enumOrderTypeStatus = {
  '': '-',
  'amc_plan': 'AMC Plan',
  'service_call': 'Service Call Request',
  'e_commerce': 'eCommerce Order',
};

const Map<String, Color> enumOrderTypeStatusColor = {
  'amc_plan': Color(0xFF2933AA),
  'service_call': Color(0xFF146C43),
  'e_commerce': Color(0xFFF49043),
};

const Map<String, String> enumPaymentMethod = {
  '': '-',
  'cash': 'Cash / Cheque',
  'online': 'Online',
};

const Map<String, Color> enumPaymentMethodColor = {
  'cash': Color(0xFFF17829),
  'online': Color(0xFF2B358C),
};

const Map<String, String> enumPaymentStatus = {
  '': '-',
  'pending': 'Payment pending',
  'created': 'Payment not completed',
  'success': 'Payment completed',
  'failed': 'Payment failed',
  'refunded': 'Payment refunded',
  'cancelled': 'Payment cancelled',
};

const Map<String, Color> enumPaymentStatusColor = {
  'pending': Color(0xFFF17829),
  'created': Color(0xFFC91433),
  'success': Color(0xFF146C43),
  'failed': Color(0xFFC91433),
  'refunded': Color(0xFFFFCC00),
  'cancelled': Color(0xFFC91433),
};

const Map<String, String> enumProductCategoryType = {
  '': '-',
  'service': 'Service',
  'ecommerce': 'eCommerce',
  'both': 'For Both',
};

const Map<String, Color> enumProductCategoryTypeColor = {
  'service': Color(0xFFFFCC00),
  'ecommerce': Color(0xFF2B358C),
  'both': Color(0xFFF17829),
};

const Map<String, String> enumProductFilter = {
  '': '-',
  'brand': 'Brand',
  'category': 'Category',
  'storage': 'Storage',
  'ram': 'RAM',
  'processor': 'Processor',
  'screen': 'Screen Size',
  'screenType': 'Screen Type',
  'gpuType': 'GPU Type',
  'gpuBrand': 'GPU Brand',
  'printerType': 'Printer Type',
  'printerTechnology': 'Printer Technology',
  'projectorType': 'Projector Type',
  'port': 'Connectivity',
};

const Map<String, String> enumReviewType = {
  '': '-',
  'video': 'Video Review',
  'text': 'Text Review',
};

const Map<String, Color> enumReviewTypeColor = {
  'video': Color(0xFFF17829),
  'text': Color(0xFF2B358C),
};

const Map<String, String> enumServiceCallImage = {
  '': '-',
  'before_pickup': 'Before pickup',
  'after_pickup': 'After pickup',
  'before_delivered': 'Before delivered',
  'after_delivered': 'After delivered',
  'before_eng_service': 'Before service',
  'after_eng_service': 'After service',
};

const Map<String, String> enumServiceCallLog = {
  '': '-',
  'AssignCallToPartner': 'The service call assign to the partner by admin',
  'ReferCallToNewPartner': 'The service call refer to the new partner by admin',
  'AssignCallToFreelancer': 'The service call assign to the freelancer by admin',
  'ReferCallToNewFreelancer': 'The service call refer to the new freelancer by admin',
  'AssignCallToEngineer': 'The service call assign to the engineer by the admin',
  'ReferCallToNewEngineer': 'The service call assign to the new engineer by the admin',
  'CancelledCallByAdmin': 'The service call has been cancelled by the admin',
  'CompletedCallByAdmin': 'The service call has been marked as completed by the admin',
};

const List<String> enumShortDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

const List<String> enumShortMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

const Map<String, String> enumStatus = {
  '0': 'Not Active',
  '1': 'Active',
  '': '-',
  'true': 'Active',
  'false': 'Not Active',
  'active': 'Active',
  'approved': 'Approved',
  'pending': 'Pending',
  'deleted': 'Deleted',
  'inactive': 'Inactive',
  'not_taken': 'Not Taken',
  'expired': 'Expired',
  'blocked': 'Blocked',
  'partner_assigned': 'Assigned to partner',
  'freelancer_assigned': 'Assigned to freelancer',
  'accepted_by_partner': 'Accepted by partner',
  'accepted_by_freelancer': 'Accepted by freelancer',
  'engineer_assigned': 'Engineer assigned',
  'engineer_not_available': 'Engineer not available',
  'engineer_reassigned': 'Engineer reassigned',
  'parts_ordered': 'Parts ordered',
  'cancelled_by_partner': 'Cancelled by partner',
  'cancelled_by_admin': 'Cancelled by admin',
  'cancelled_by_customer': 'Cancelled by customer',
  'transferred_another_partner': 'Assigned to partner',
  'completed': 'Completed',
  'payment_pending': 'Payment Pending',
  'partner_customer': 'Partner\'s Customer',
  'fixpapa_direct': 'Direct Customer',
  'referral': 'Referred customer',
  'assigned': 'Job assigned',
  'accepted': 'Job accepted',
  'cancelled_by_engineer': 'Cancelled by engineer',
  'rejected': 'Rejected',
  'in_progress': 'In Progress',
  'not_installed': 'Not Installed',
  'not_required': 'Not Required',
  'not_applicable': 'Not Applicable',
  'cancelled_by_freelancer': 'Cancelled by freelancer',
  'transferred_another_freelancer': 'Assigned to freelancer',
  'reopen_by_customer': 'Reopen by customer',
  'pickup_requested_by_engineer': 'Pickup requested by engineer',
  'pickup_by_engineer': 'Pickup by engineer',
  'escalated_by_engineer': 'Escalated by engineer',
  'given': 'Given',
  'requested': 'Requested',
  'rejected_by_second_party': 'Rejected',
  'cancelled': 'Cancelled',
  'accepted_by_second_party': 'Accepted',
  'normal': 'Non AMC Customer',
  'amc': 'AMC Customer',
  'repair': 'Repair service',
  'installation': 'Installation Service',
  'site_inspection': 'Site Inspection',
  'private_maintenance': 'Private Maintenance',
  'new': 'Brand New Product',
  'refurbished': 'Refurbished Product',
  'openbox': 'Open Box Deal',
  'fair': 'Fair Condition',
  'good': 'Good Condition',
  'superb': 'Superb Condition',
  'engineer': 'Engineer',
  'freelancer': 'Freelancer',
};

const Map<String, Color> enumStatusColor = {
  '0': Color(0xFFC91433),
  '1': Color(0xFF146C43),
  'true': Color(0xFF146C43),
  'false': Color(0xFFC91433),
  'active': Color(0xFF146C43),
  'approved': Color(0xFF146C43),
  'pending': Color(0xFFF17829),
  'deleted': Color(0xFFC91433),
  'inactive': Color(0xFFC91433),
  'not_taken': Color(0xFFFFCC00),
  'expired': Color(0xFFC91433),
  'blocked': Color(0xFFC91433),
  'partner_assigned': Color(0xFF2B358C),
  'freelancer_assigned': Color(0xFF2B358C),
  'accepted_by_partner': Color(0xFF2B358C),
  'accepted_by_freelancer': Color(0xFF2B358C),
  'engineer_assigned': Color(0xFF2B358C),
  'accepted': Color(0xFF2B358C),
  'engineer_not_available': Color(0xFFF17829),
  'engineer_reassigned': Color(0xFF2B358C),
  'parts_ordered': Color(0xFF2B358C),
  'cancelled_by_partner': Color(0xFFC91433),
  'cancelled_by_admin': Color(0xFFC91433),
  'cancelled_by_customer': Color(0xFFC91433),
  'transferred_another_partner': Color(0xFFFFCC00),
  'completed': Color(0xFF146C43),
  'payment_pending': Color(0xFFFFCC00),
  'assigned': Color(0xFF2B358C),
  'partner_customer': Color(0xFFFFCC00),
  'fixpapa_direct': Color(0xFF2B358C),
  'referral': Color(0xFFC91433),
  'cancelled_by_engineer': Color(0xFFC91433),
  'rejected': Color(0xFFFFCC00),
  'in_progress': Color(0xFF2B358C),
  'not_installed': Color(0xFFFFCC00),
  'not_required': Color(0xFF2B358C),
  'not_applicable': Color(0xFF2B358C),
  'cancelled_by_freelancer': Color(0xFFC91433),
  'transferred_another_freelancer': Color(0xFF2B358C),
  'reopen_by_customer': Color(0xFFFFCC00),
  'pickup_requested_by_engineer': Color(0xFF2B358C),
  'pickup_by_engineer': Color(0xFF2B358C),
  'escalated_by_engineer': Color(0xFFFFCC00),
  'given': Color(0xFF2B358C),
  'requested': Color(0xFFF17829),
  'rejected_by_second_party': Color(0xFFFFCC00),
  'cancelled': Color(0xFFC91433),
  'accepted_by_second_party': Color(0xFF146C43),
  'normal': Color(0xFF2B358C),
  'amc': Color(0xFFF17829),
  'repair': Color(0xFF2B358C),
  'installation': Color(0xFFF17829),
  'site_inspection': Color(0xFFBB4213),
  'private_maintenance': Color(0xFF2F39D3),
  'new': Color(0xFF146C43),
  'refurbished': Color(0xFFF17829),
  'openbox': Color(0xFF2F39D3),
  'fair': Color(0xFF3D4CEE),
  'good': Color(0xFF2933AA),
  'superb': Color(0xFF146C43),
  'engineer': Color(0xFF146C43),
  'freelancer': Color(0xFFF17829),
};

const List<Map<String, String>> enumTimeSlots = [{'label': '09:00AM - 09:30AM', 'value': '09:00AM - 09:30AM'}, {'label': '09:30AM - 10:00AM', 'value': '09:30AM - 10:00AM'}, {'label': '10:00AM - 10:30AM', 'value': '10:00AM - 10:30AM'}, {'label': '10:30AM - 11:00AM', 'value': '10:30AM - 11:00AM'}, {'label': '11:00AM - 11:30AM', 'value': '11:00AM - 11:30AM'}, {'label': '11:30AM - 12:00PM', 'value': '11:30AM - 12:00PM'}, {'label': '12:00PM - 12:30PM', 'value': '12:00PM - 12:30PM'}, {'label': '12:30PM - 01:00PM', 'value': '12:30PM - 01:00PM'}, {'label': '01:00PM - 01:30PM', 'value': '01:00PM - 01:30PM'}, {'label': '01:30PM - 02:00PM', 'value': '01:30PM - 02:00PM'}, {'label': '02:00PM - 02:30PM', 'value': '02:00PM - 02:30PM'}, {'label': '02:30PM - 03:00PM', 'value': '02:30PM - 03:00PM'}, {'label': '03:00PM - 03:30PM', 'value': '03:00PM - 03:30PM'}, {'label': '03:30PM - 04:00PM', 'value': '03:30PM - 04:00PM'}, {'label': '04:00PM - 04:30PM', 'value': '04:00PM - 04:30PM'}, {'label': '04:30PM - 05:00PM', 'value': '04:30PM - 05:00PM'}, {'label': '05:00PM - 05:30PM', 'value': '05:00PM - 05:30PM'}, {'label': '05:30PM - 06:00PM', 'value': '05:30PM - 06:00PM'}, {'label': '06:00PM - 06:30PM', 'value': '06:00PM - 06:30PM'}, {'label': '06:30PM - 07:00PM', 'value': '06:30PM - 07:00PM'}, {'label': '07:00PM - 07:30PM', 'value': '07:00PM - 07:30PM'}, {'label': '07:30PM - 08:00PM', 'value': '07:30PM - 08:00PM'}];

const Map<String, String> enumUserStatus = {
  '': '-',
  'active': 'active',
  'blocked': 'User has been blocked',
  'deleted': 'User has been deleted',
  'inactive': 'User has been inactive',
};

const Map<String, String> enumUserType = {
  '': '-',
  'admin': 'Admin',
  'partner': 'Partner',
  'customer': 'Customer',
  'engineer': 'Engineer',
  'freelancer': 'Freelancer',
  'delivery_boy': 'Delivery Boy',
};

const Map<String, Color> enumUserTypeColor = {
  'admin': Color(0xFFFFCC00),
  'partner': Color(0xFF2B358C),
  'customer': Color(0xFF0C0C0C),
  'engineer': Color(0xFFF17829),
  'freelancer': Color(0xFFFFCC00),
  'delivery_boy': Color(0xFF2B358C),
};

