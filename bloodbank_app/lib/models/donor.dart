class Donor {
  final int donorId;
  final String name;
  final int age;
  final String bloodGroup;
  final String phone;
  final String? lastDonationDate;
  final bool eligibilityStatus;
  final String location;

  Donor({
    required this.donorId,
    required this.name,
    required this.age,
    required this.bloodGroup,
    required this.phone,
    this.lastDonationDate,
    required this.eligibilityStatus,
    required this.location,
  });

  factory Donor.fromJson(Map<String, dynamic> json) => Donor(
        donorId: json['donor_id'],
        name: json['name'],
        age: json['age'],
        bloodGroup: json['blood_group'],
        phone: json['phone'],
        lastDonationDate: json['last_donation_date'],
        eligibilityStatus: json['eligibility_status'] == 1 ||
            json['eligibility_status'] == true,
        location: json['location'] ?? '',
      );
}
