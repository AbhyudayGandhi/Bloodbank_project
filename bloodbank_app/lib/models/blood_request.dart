class BloodRequest {
  final int requestId;
  final int recipientId;
  final String bloodGroup;
  final int unitsRequired;
  final String status;
  final String requestDate;

  BloodRequest({
    required this.requestId,
    required this.recipientId,
    required this.bloodGroup,
    required this.unitsRequired,
    required this.status,
    required this.requestDate,
  });

  factory BloodRequest.fromJson(Map<String, dynamic> json) => BloodRequest(
        requestId: json['request_id'],
        recipientId: json['recipient_id'],
        bloodGroup: json['blood_group'],
        unitsRequired: json['units_required'],
        status: json['status'],
        requestDate: json['request_date'],
      );
}
