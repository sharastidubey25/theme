/// Mirrors `app/config/appConfig.js` (production) of the React Native app.
abstract final class AppConfig {
  static const env = 'production';
  static const apiBaseUrl = 'https://api.fixpapa.com/v1/customer/';
  static const cdnBaseUrl = 'https://cdn.fixpapa.com/';
  static const pageSize = 20;

  /// Razorpay publishable key (the RN app also shipped the key secret in the
  /// client; it is intentionally NOT copied here — checkout only needs the key).
  static const razorpayKey = 'rzp_live_SVwoORyjAf4MSI';

  static const termsUrl = 'https://fixpapa.com/terms-and-conditions';
  static const privacyUrl = 'https://fixpapa.com/privacy-policy';
  static const contactUrl = 'https://fixpapa.com/contact-us';
}

/// CDN folders (Config.FilePath in the RN app).
abstract final class CdnPath {
  static const banners = 'banners/';
  static const categoryLogo = 'category_logo/';
  static const ewasteLogo = 'ewaste_logo/';
  static const brandLogo = 'brand_logo/';
  static const productGallery = 'product_gallery/';
  static const engineerAvatar = 'engineer_avatar/';
  static const partnerAvatar = 'partner_avatar/';
  static const deliveryBoyAvatar = 'delivery_boy_avatar/';
  static const customerAvatar = 'customer_avatar/';
  static const serviceCallImages = 'service_call_images/';
  static const technicalSupportChat = 'technical_support_chat/';
  static const testimonialVideoThumbnail = 'testimonial_video_thumbnail/';

  /// File names can contain spaces/parentheses, e.g. `HB57C-EPSON (2).webp`.
  static String url(String folder, Object? file) {
    final f = (file == null || '$file'.isEmpty) ? 'default_image.png' : '$file';
    return '${AppConfig.cdnBaseUrl}$folder${Uri.encodeComponent(f)}';
  }
}
