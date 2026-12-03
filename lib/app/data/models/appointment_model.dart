class AppointmentListResponse {
  final String status;
  final String message;
  final List<Appointment> data;

  AppointmentListResponse({
    required this.status,
    required this.message,
    required this.data,
  });

  factory AppointmentListResponse.fromJson(Map<String, dynamic> json) {
    return AppointmentListResponse(
      status: json['status'].toString(),
      message: json['message'].toString(),
      data: (json['data'] as List)
          .map((item) => Appointment.fromJson(item))
          .toList(),
    );
  }
}

class Appointment {
  final int id;
  final UserDetail userDetail;
  final DoctorDetail doctorDetail;
  final Hospital hospitalId;
  final String name;
  final String email;
  final String mobile;
  final String date;
  final String comment;
  final String status;

  Appointment({
    required this.id,
    required this.userDetail,
    required this.doctorDetail,
    required this.hospitalId,
    required this.name,
    required this.email,
    required this.mobile,
    required this.date,
    required this.comment,
    required this.status,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    final userDetailMap = json['user_detail'] is Map<String, dynamic>
        ? json['user_detail'] as Map<String, dynamic>
        : <String, dynamic>{};
    final doctorDetailMap = json['doctor_detail'] is Map<String, dynamic>
        ? json['doctor_detail'] as Map<String, dynamic>
        : <String, dynamic>{};
    final hospitalMap = json['hospital_id'] is Map<String, dynamic>
        ? json['hospital_id'] as Map<String, dynamic>
        : <String, dynamic>{};

    return Appointment(
      id: parseInt(json['id']),
      userDetail: UserDetail.fromJson(userDetailMap),
      doctorDetail: DoctorDetail.fromJson(doctorDetailMap),
      hospitalId: Hospital.fromJson(hospitalMap),
      name: _parseString(json['name']),
      email: _parseString(json['email']),
      mobile: _parseString(json['mobile']),
      date: _parseString(json['date']),
      comment: _parseString(json['comment']),
      status: _parseString(json['status']),
    );
  }
}

class UserDetail {
  final int id;
  final String name;
  final String email;
  final String mobile;
  final String token;
  final String profilePicture;
  final String gender;
  final String dob;
  final int height;
  final int weight;
  final String bloodGroup;
  final String address;
  final String state;
  final String city;
  final String pincode;

  UserDetail({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.token,
    required this.profilePicture,
    required this.gender,
    required this.dob,
    required this.height,
    required this.weight,
    required this.bloodGroup,
    required this.address,
    required this.state,
    required this.city,
    required this.pincode,
  });

  factory UserDetail.fromJson(Map<String, dynamic> json) {
    return UserDetail(
      id: parseInt(json['id']),
      name: _parseString(json['name']),
      email: _parseString(json['email']),
      mobile: _parseString(json['mobile']),
      token: _parseString(json['token']),
      profilePicture: _parseString(json['profile_picture']),
      gender: _parseString(json['gender']),
      dob: _parseString(json['dob']),
      height: parseInt(json['height']),
      weight: parseInt(json['weight']),
      bloodGroup: _parseString(json['blood_group']),
      address: _parseString(json['address']),
      state: _parseString(json['state']),
      city: _parseString(json['city']),
      pincode: _parseString(json['pincode']),
    );
  }
}

class DoctorDetail {
  final String name;
  final String email;
  final String phone;
  final String gender;
  final String specialization;
  final String qualification;
  final int experience;
  final String image;
  final String fees; // ✅ added

  DoctorDetail({
    required this.name,
    required this.email,
    required this.phone,
    required this.gender,
    required this.specialization,
    required this.qualification,
    required this.experience,
    required this.image,
    required this.fees, // ✅ added
  });

  factory DoctorDetail.fromJson(Map<String, dynamic> json) {
    return DoctorDetail(
      name: _parseString(json['name']),
      email: _parseString(json['email']),
      phone: _parseString(json['phone']),
      gender: _parseString(json['gender']),
      specialization: _parseString(json['specialization']),
      qualification: _parseString(json['qualification']),
      experience: parseInt(json['experience']),
      image: _parseString(json['image']),
      fees: _parseString(json['fees'], defaultValue: '0'), // ✅ added
    );
  }
}

class Hospital {
  final String name;
  final String description;
  final String image;

  Hospital({
    required this.name,
    required this.description,
    required this.image,
  });

  factory Hospital.fromJson(Map<String, dynamic> json) {
    return Hospital(
      name: _parseString(json['name']),
      description: _parseString(json['description']),
      image: _parseString(json['image']),
    );
  }
}

/// Helper to safely parse String values from dynamic JSON fields
String _parseString(dynamic value, {String defaultValue = ''}) {
  if (value == null) return defaultValue;
  return value.toString();
}

/// Helper to safely parse int values from dynamic JSON fields
int parseInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is String) {
    return int.tryParse(value) ?? 0;
  }
  return 0;
}
