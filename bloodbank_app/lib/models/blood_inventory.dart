class BloodInventory {
  final int bloodId;
  final String bloodGroup;
  final int unitsAvailable;
  final String expiryDate;
  final int? donorId;

  BloodInventory({
    required this.bloodId,
    required this.bloodGroup,
    required this.unitsAvailable,
    required this.expiryDate,
    this.donorId,
  });

  factory BloodInventory.fromJson(Map<String, dynamic> json) => BloodInventory(
        bloodId: json['blood_id'],
        bloodGroup: json['blood_group'],
        unitsAvailable: json['units_available'],
        expiryDate: json['expiry_date'],
        donorId: json['donor_id'],
      );
}
