class PunchResponse {
  const PunchResponse({
    this.entryType,
    this.ignored = false,
    this.message,
    this.time,
  });

  final int? entryType;
  final bool ignored;
  final String? message;
  final DateTime? time;

  bool get isCheckIn => !ignored && entryType == 1;
  bool get isCheckOut => !ignored && entryType == 2;

  factory PunchResponse.fromJson(Map<String, dynamic> json) {
    final rawType = json['entryType'];
    final int? parsedType = _parseEntryType(rawType);
    final rawMsg = (json['message'] ?? json['title'])?.toString().trim();
    final rawTime = json['time']?.toString();

    return PunchResponse(
      entryType: parsedType,
      ignored: json['ignored'] == true,
      message: (rawMsg != null && rawMsg.isNotEmpty) ? rawMsg : null,
      time: rawTime != null ? DateTime.tryParse(rawTime) : null,
    );
  }

  static int? _parseEntryType(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    final str = raw.toString().trim().toLowerCase();
    if (str == '1' || str == 'in' || str == 'checkin' || str == 'check_in') {
      return 1;
    }
    if (str == '2' || str == 'out' || str == 'checkout' || str == 'check_out') {
      return 2;
    }
    return int.tryParse(str);
  }
}
