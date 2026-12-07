class ChatArgs {
  const ChatArgs({required this.chatID, required this.engineerID, required this.engineerCharge, required this.engineerName, required this.engineerCode, this.engineerAvatar = ''});
  final Object chatID, engineerID;
  final num engineerCharge;
  final String engineerName, engineerCode;

  /// engineer_avatar file name (CDN) — shown in the chat header.
  final String engineerAvatar;
}
