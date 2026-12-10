class WorkerEducation {
  final String qualification;
  final String instituteName;
  final String yearOfPassing;
  final String? grade;

  const WorkerEducation({
    required this.qualification,
    this.instituteName = '',
    this.yearOfPassing = '',
    this.grade,
  });

  factory WorkerEducation.fromJson(Map<String, dynamic> json) {
    return WorkerEducation(
      qualification: json['qualification']?.toString() ??
          json['degree']?.toString() ??
          json['title']?.toString() ??
          json['level']?.toString() ??
          '',
      instituteName: json['instituteName']?.toString() ??
          json['institution']?.toString() ??
          json['school']?.toString() ??
          json['board']?.toString() ??
          '',
      yearOfPassing: json['yearOfPassing']?.toString() ??
          json['year']?.toString() ??
          '',
      grade: json['percentageOrCgpa']?.toString() ??
          json['grade']?.toString() ??
          json['score']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'qualification': qualification,
      if (instituteName.isNotEmpty) 'instituteName': instituteName,
      if (yearOfPassing.isNotEmpty) 'yearOfPassing': yearOfPassing,
      if (grade != null && grade!.isNotEmpty) 'percentageOrCgpa': grade,
    };
  }
}

class WorkerExperience {
  final String company;
  final String role;
  final int years;
  final String? summary;

  const WorkerExperience({
    required this.company,
    required this.role,
    this.years = 0,
    this.summary,
  });

  factory WorkerExperience.fromJson(Map<String, dynamic> json) {
    int parseYears(dynamic val) {
      if (val == null) return 0;
      if (val is num) return val.toInt();
      if (val is String) return int.tryParse(val) ?? 0;
      return 0;
    }

    return WorkerExperience(
      company: json['company']?.toString() ?? '',
      role: json['title']?.toString() ?? json['role']?.toString() ?? '',
      years: parseYears(json['years'] ?? json['experienceYears']),
      summary: json['summary']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': role,
      'company': company,
      'years': years.toString(),
      if (summary != null) 'summary': summary,
    };
  }
}

class WorkerProfileModel {
  final String id;
  final String? userId;
  final String fullName;
  final String phone;
  final String city;
  final List<String> skills;
  final String salaryExpectation;
  final List<WorkerExperience> experience;
  final String? email;
  final List<WorkerEducation> education;
  final String? profilePhoto;
  final String? resumeUrl;
  final int? experienceYears;
  final String? availabilityStatus;
  final List<Map<String, dynamic>> documents;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const WorkerProfileModel({
    required this.id,
    this.userId,
    required this.fullName,
    required this.phone,
    required this.city,
    this.skills = const [],
    this.salaryExpectation = '',
    this.experience = const [],
    this.email,
    this.education = const [],
    this.profilePhoto,
    this.resumeUrl,
    this.experienceYears,
    this.availabilityStatus,
    this.documents = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory WorkerProfileModel.fromJson(Map<String, dynamic> json) {
    int? parseYears(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toInt();
      if (val is String) return int.tryParse(val);
      return null;
    }

    final rawName = json['fullName']?.toString() ??
        json['name']?.toString() ??
        json['displayName']?.toString() ??
        'Worker';

    final rawPhoto = json['profilePhoto']?.toString() ??
        json['profilePhotoUrl']?.toString() ??
        json['photoUrl']?.toString() ??
        json['avatarUrl']?.toString();

    final rawResume = json['resumeUrl']?.toString() ??
        json['resume']?.toString() ??
        json['cvUrl']?.toString();

    final List<WorkerExperience> parsedExp = [];
    if (json['experience'] is List) {
      for (final item in json['experience'] as List) {
        if (item is Map) {
          parsedExp.add(WorkerExperience.fromJson(Map<String, dynamic>.from(item)));
        } else if (item is String) {
          parsedExp.add(WorkerExperience(company: '', role: item));
        }
      }
    }

    final List<WorkerEducation> parsedEdu = [];
    if (json['education'] is List) {
      for (final item in json['education'] as List) {
        if (item is Map) {
          parsedEdu.add(WorkerEducation.fromJson(Map<String, dynamic>.from(item)));
        } else if (item is String && item.trim().isNotEmpty) {
          parsedEdu.add(WorkerEducation(qualification: item.trim()));
        }
      }
    }

    final rawDocs = (json['documents'] as List?)
            ?.whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList() ??
        const <Map<String, dynamic>>[];

    return WorkerProfileModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString(),
      fullName: rawName,
      phone: json['phone']?.toString() ?? json['contactPhone']?.toString() ?? '',
      city: json['city']?.toString() ?? json['location']?.toString() ?? '',
      skills: List<String>.from(
        (json['skills'] as List?)?.map((e) => e.toString()) ?? const [],
      ),
      salaryExpectation: json['salaryExpectation']?.toString() ?? '',
      experience: parsedExp,
      email: json['email']?.toString(),
      education: parsedEdu,
      profilePhoto: rawPhoto,
      resumeUrl: rawResume,
      experienceYears: parseYears(json['experienceYears'] ?? json['totalExperienceYears']),
      availabilityStatus: json['availabilityStatus']?.toString(),
      documents: rawDocs,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (userId != null) 'userId': userId,
      'fullName': fullName,
      'phone': phone,
      'city': city,
      'skills': skills,
      'salaryExpectation': salaryExpectation,
      'experience': experience.map((e) => e.toJson()).toList(),
      if (email != null) 'email': email,
      'education': education.map((e) => e.toJson()).toList(),
      if (profilePhoto != null) 'profilePhoto': profilePhoto,
      if (resumeUrl != null) 'resumeUrl': resumeUrl,
      if (experienceYears != null) 'experienceYears': experienceYears,
      if (availabilityStatus != null) 'availabilityStatus': availabilityStatus,
      'documents': documents,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  /// Request body for PUT /profile
  Map<String, dynamic> toUpdatePayload() {
    return {
      'city': city,
      'skills': skills,
      'salaryExpectation': salaryExpectation,
      'experience': experience.map((e) => e.toJson()).toList(),
      if (email != null && email!.isNotEmpty) 'email': email,
      if (resumeUrl != null && resumeUrl!.isNotEmpty) 'resumeUrl': resumeUrl,
      'education': education.map((e) => e.toJson()).toList(),
      if (fullName.isNotEmpty) 'name': fullName,
    };
  }
}
