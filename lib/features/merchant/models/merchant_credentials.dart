class MerchantCredentials {
  final String merchantId;
  final String state;
  final String revision;
  final String? maskedKey;
  const MerchantCredentials({
    required this.merchantId,
    required this.state,
    required this.revision,
    this.maskedKey,
  });
  factory MerchantCredentials.fromJson(Map<String, dynamic> json) {
    final state = json['state']?.toString();
    final revision = json['revision']?.toString();
    if (!['UNCONFIGURED', 'ACTIVE', 'REVOKED'].contains(state) ||
        revision == null ||
        !RegExp(r'^\d+$').hasMatch(revision) ||
        json['merchant_id'] is! String) {
      throw const FormatException('Dữ liệu credentials không hợp lệ');
    }
    return MerchantCredentials(
      merchantId: json['merchant_id'],
      state: state!,
      revision: revision,
      maskedKey: json['api_key_masked']?.toString(),
    );
  }
}

class MerchantCredentialResult {
  final MerchantCredentials credentials;
  final int cancelledPayments;
  String? _secret;
  MerchantCredentialResult(
    this._secret, {
    required this.credentials,
    required this.cancelledPayments,
  });
  String? takeSecret() {
    final value = _secret;
    _secret = null;
    return value;
  }
}
