class CategoryDto {
  final int id;
  final String nameUz;
  final int orderIndex;
  final int totalSections;
  final bool isUnlocked;

  CategoryDto({
    required this.id,
    required this.nameUz,
    required this.orderIndex,
    required this.totalSections,
    this.isUnlocked = true,
  });

  factory CategoryDto.fromJson(Map<String, dynamic> json) => CategoryDto(
        id: json['id'],
        nameUz: json['nameUz'],
        orderIndex: json['orderIndex'],
        totalSections: json['totalSections'] ?? 0,
        isUnlocked: json['isUnlocked'] ?? true,
      );
}

class SectionListItemDto {
  final int id;
  final int categoryId;
  final String titleUz;
  final int orderIndex;
  final bool isBlocked;
  final bool isCompleted;

  SectionListItemDto({
    required this.id,
    required this.categoryId,
    required this.titleUz,
    required this.orderIndex,
    required this.isBlocked,
    required this.isCompleted,
  });

  factory SectionListItemDto.fromJson(Map<String, dynamic> json) =>
      SectionListItemDto(
        id: json['id'],
        categoryId: json['categoryId'],
        titleUz: json['titleUz'],
        orderIndex: json['orderIndex'],
        isBlocked: json['isBlocked'] ?? true,
        isCompleted: json['isCompleted'] ?? false,
      );
}

class QuizDto {
  final int id;
  final int sectionId;
  final String questionUz;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final int orderIndex;

  QuizDto({
    required this.id,
    required this.sectionId,
    required this.questionUz,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    this.orderIndex = 0,
  });

  factory QuizDto.fromJson(Map<String, dynamic> json) => QuizDto(
        id: json['id'],
        sectionId: json['sectionId'],
        questionUz: json['questionUz'],
        optionA: json['optionA'],
        optionB: json['optionB'],
        optionC: json['optionC'],
        optionD: json['optionD'],
        orderIndex: json['orderIndex'] ?? 0,
      );

  String optionText(String letter) {
    switch (letter.toUpperCase()) {
      case 'A':
        return optionA;
      case 'B':
        return optionB;
      case 'C':
        return optionC;
      case 'D':
        return optionD;
      default:
        return '';
    }
  }
}

class SectionVideoDto {
  final int id;
  final int sectionId;
  final String name;
  final String videoUrl;
  final int orderIndex;

  SectionVideoDto({
    required this.id,
    required this.sectionId,
    required this.name,
    required this.videoUrl,
    required this.orderIndex,
  });

  factory SectionVideoDto.fromJson(Map<String, dynamic> json) =>
      SectionVideoDto(
        id: json['id'],
        sectionId: json['sectionId'],
        name: json['name'] ?? '',
        videoUrl: json['videoUrl'],
        orderIndex: json['orderIndex'] ?? 0,
      );
}

class SectionDto {
  final int id;
  final int categoryId;
  final String titleUz;
  final String? videoUrl;
  final List<String> videoUrls;
  final List<SectionVideoDto> videos;
  final String? contentText;
  final int orderIndex;
  final bool isBlocked;
  final List<QuizDto> quizzes;

  SectionDto({
    required this.id,
    required this.categoryId,
    required this.titleUz,
    this.videoUrl,
    this.videoUrls = const [],
    this.videos = const [],
    this.contentText,
    required this.orderIndex,
    required this.isBlocked,
    this.quizzes = const [],
  });

  factory SectionDto.fromJson(Map<String, dynamic> json) {
    List<QuizDto> quizzes = [];
    final quizzesList = json['quizzes'] as List<dynamic>?;
    if (quizzesList != null && quizzesList.isNotEmpty) {
      quizzes = quizzesList.map((e) => QuizDto.fromJson(e)).toList();
      quizzes.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    } else if (json['quiz'] != null) {
      quizzes = [QuizDto.fromJson(json['quiz'])];
    }

    return SectionDto(
      id: json['id'],
      categoryId: json['categoryId'],
      titleUz: json['titleUz'],
      videoUrl: json['videoUrl'],
      videoUrls: (json['videoUrls'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      videos: (json['videos'] as List<dynamic>?)
              ?.map((e) => SectionVideoDto.fromJson(e))
              .toList() ??
          [],
      contentText: json['contentText'],
      orderIndex: json['orderIndex'],
      isBlocked: json['isBlocked'] ?? false,
      quizzes: quizzes,
    );
  }
}

class AnswerResponse {
  final bool isCorrect;
  final String correctOption;
  final bool nextSectionUnlocked;
  final int? nextSectionId;
  final bool isCourseCompleted;

  AnswerResponse({
    required this.isCorrect,
    required this.correctOption,
    required this.nextSectionUnlocked,
    this.nextSectionId,
    required this.isCourseCompleted,
  });

  factory AnswerResponse.fromJson(Map<String, dynamic> json) => AnswerResponse(
        isCorrect: json['isCorrect'],
        correctOption: json['correctOption'],
        nextSectionUnlocked: json['nextSectionUnlocked'],
        nextSectionId: json['nextSectionId'],
        isCourseCompleted: json['isCourseCompleted'] ?? false,
      );
}

class AiModelDto {
  final String id;
  final String provider;
  final String displayName;
  final bool supportsVision;

  AiModelDto({
    required this.id,
    required this.provider,
    required this.displayName,
    required this.supportsVision,
  });

  factory AiModelDto.fromJson(Map<String, dynamic> json) => AiModelDto(
    id: json['id'] ?? '',
    provider: json['provider'] ?? '',
    displayName: json['displayName'] ?? '',
    supportsVision: json['supportsVision'] ?? false,
  );
}

class AiModelsResponse {
  final String defaultModelId;
  final List<AiModelDto> models;

  AiModelsResponse({
    required this.defaultModelId,
    required this.models,
  });

  factory AiModelsResponse.fromJson(Map<String, dynamic> json) =>
      AiModelsResponse(
        defaultModelId: json['defaultModelId'] ?? '',
        models: (json['models'] as List<dynamic>?)
            ?.map((e) => AiModelDto.fromJson(e))
            .toList() ??
            [],
      );
}

class AiCallResult {
  final AiAnalysisResponse? data;
  final String? errorMessage;
  final int? statusCode;

  AiCallResult._(this.data, this.errorMessage, this.statusCode);

  factory AiCallResult.success(AiAnalysisResponse d) =>
      AiCallResult._(d, null, 200);
  factory AiCallResult.error(String msg, [int? code]) =>
      AiCallResult._(null, msg, code);

  bool get isSuccess => data != null;
}

class AiAnalysisResponse {
  final String analysis;
  final String riskLevel;
  final List<String> recommendations;

  AiAnalysisResponse({
    required this.analysis,
    required this.riskLevel,
    required this.recommendations,
  });

  factory AiAnalysisResponse.fromJson(Map<String, dynamic> json) =>
      AiAnalysisResponse(
        analysis: json['analysis'] ?? '',
        riskLevel: json['riskLevel'] ?? 'LOW',
        recommendations: (json['recommendations'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
            [],
      );
}
// ── Progress Sync ─────────────────────────────────────────────────────────────

class SyncResponse {
  final List<int> completedSectionIds;
  final List<int> unlockedSectionIds;
  final int totalCompleted;
  final bool isCourseCompleted;

  SyncResponse({
    required this.completedSectionIds,
    required this.unlockedSectionIds,
    required this.totalCompleted,
    required this.isCourseCompleted,
  });

  factory SyncResponse.fromJson(Map<String, dynamic> json) => SyncResponse(
        completedSectionIds: (json['completedSectionIds'] as List<dynamic>?)
                ?.map((e) => (e as num).toInt())
                .toList() ??
            [],
        unlockedSectionIds: (json['unlockedSectionIds'] as List<dynamic>?)
                ?.map((e) => (e as num).toInt())
                .toList() ??
            [],
        totalCompleted: json['totalCompleted'] ?? 0,
        isCourseCompleted: json['isCourseCompleted'] ?? false,
      );
}

// ── Comments ──────────────────────────────────────────────────────────────────

class CommentDto {
  final int id;
  final int videoId;
  final String text;
  final String createdAt;
  final int? parentId;
  final List<CommentDto> replies;

  CommentDto({
    required this.id,
    required this.videoId,
    required this.text,
    required this.createdAt,
    this.parentId,
    this.replies = const [],
  });

  factory CommentDto.fromJson(Map<String, dynamic> json) => CommentDto(
        id: json['id'],
        videoId: json['videoId'],
        text: json['text'],
        createdAt: json['createdAt'],
        parentId: json['parentId'],
        replies: (json['replies'] as List<dynamic>?)
                ?.map((e) => CommentDto.fromJson(e))
                .toList() ??
            [],
      );
}

class CommentsResponse {
  final List<CommentDto> comments;
  final int total;
  final List<int> ownerCommentIds;

  CommentsResponse({
    required this.comments,
    required this.total,
    required this.ownerCommentIds,
  });

  factory CommentsResponse.fromJson(Map<String, dynamic> json) =>
      CommentsResponse(
        comments: (json['comments'] as List<dynamic>)
            .map((e) => CommentDto.fromJson(e))
            .toList(),
        total: json['total'] ?? 0,
        ownerCommentIds: (json['ownerCommentIds'] as List<dynamic>?)
                ?.map((e) => (e as num).toInt())
                .toList() ??
            [],
      );
}

// ── Likes ─────────────────────────────────────────────────────────────────────

class LikeResponse {
  final bool liked;
  final int totalLikes;

  LikeResponse({required this.liked, required this.totalLikes});

  factory LikeResponse.fromJson(Map<String, dynamic> json) => LikeResponse(
        liked: json['liked'],
        totalLikes: json['totalLikes'] ?? 0,
      );
}

class LikesCountResponse {
  final int videoId;
  final int totalLikes;
  final bool likedByDevice;

  LikesCountResponse({
    required this.videoId,
    required this.totalLikes,
    required this.likedByDevice,
  });

  factory LikesCountResponse.fromJson(Map<String, dynamic> json) =>
      LikesCountResponse(
        videoId: json['videoId'],
        totalLikes: json['totalLikes'] ?? 0,
        likedByDevice: json['likedByDevice'] ?? false,
      );
}

// ── User Account ──────────────────────────────────────────────────────────────

class RegisterResponse {
  final int userId;
  final String recoveryCode;

  RegisterResponse({required this.userId, required this.recoveryCode});

  factory RegisterResponse.fromJson(Map<String, dynamic> json) =>
      RegisterResponse(
        userId: json['userId'],
        recoveryCode: json['recoveryCode'],
      );
}

class SectionStatusDto {
  final int sectionId;
  final String status; // LOCKED, AVAILABLE, COMPLETED

  SectionStatusDto({required this.sectionId, required this.status});

  factory SectionStatusDto.fromJson(Map<String, dynamic> json) =>
      SectionStatusDto(
        sectionId: json['sectionId'],
        status: json['status'],
      );
}

class RestoreResponse {
  final int userId;
  final String recoveryCode;
  final List<SectionStatusDto> sectionStatuses;
  final int? undoSnapshotId;
  final String? undoAvailableUntil;
  final String? undoWarningMessage;

  RestoreResponse({
    required this.userId,
    required this.recoveryCode,
    required this.sectionStatuses,
    this.undoSnapshotId,
    this.undoAvailableUntil,
    this.undoWarningMessage,
  });

  factory RestoreResponse.fromJson(Map<String, dynamic> json) =>
      RestoreResponse(
        userId: json['userId'],
        recoveryCode: json['recoveryCode'],
        sectionStatuses: (json['sectionStatuses'] as List<dynamic>)
            .map((e) => SectionStatusDto.fromJson(e))
            .toList(),
        undoSnapshotId: json['undoSnapshotId'],
        undoAvailableUntil: json['undoAvailableUntil'],
        undoWarningMessage: json['undoWarningMessage'],
      );
}

class RestoreUndoResponse {
  final int userId;
  final List<SectionStatusDto> restoredToSectionStatuses;
  final String message;

  RestoreUndoResponse({
    required this.userId,
    required this.restoredToSectionStatuses,
    required this.message,
  });

  factory RestoreUndoResponse.fromJson(Map<String, dynamic> json) =>
      RestoreUndoResponse(
        userId: json['userId'],
        restoredToSectionStatuses:
            (json['restoredToSectionStatuses'] as List<dynamic>)
                .map((e) => SectionStatusDto.fromJson(e))
                .toList(),
        message: json['message'] ?? '',
      );
}

// ── Tutorials ────────────────────────────────────────────────────────────────

class TutorialSectionDto {
  final int id;
  final String titleUz;
  final String? contentText;
  final int orderIndex;
  final bool isBlocked;
  final bool isCompleted;
  final bool hasVideo;
  final bool hasQuiz;

  TutorialSectionDto({
    required this.id,
    required this.titleUz,
    this.contentText,
    required this.orderIndex,
    required this.isBlocked,
    required this.isCompleted,
    required this.hasVideo,
    required this.hasQuiz,
  });

  factory TutorialSectionDto.fromJson(Map<String, dynamic> json) =>
      TutorialSectionDto(
        id: json['id'],
        titleUz: json['titleUz'],
        contentText: json['contentText'],
        orderIndex: json['orderIndex'] ?? 0,
        isBlocked: json['isBlocked'] ?? true,
        isCompleted: json['isCompleted'] ?? false,
        hasVideo: json['hasVideo'] ?? false,
        hasQuiz: json['hasQuiz'] ?? false,
      );
}

class TutorialCategoryDto {
  final int id;
  final String nameUz;
  final int orderIndex;
  final List<TutorialSectionDto> sections;

  TutorialCategoryDto({
    required this.id,
    required this.nameUz,
    required this.orderIndex,
    required this.sections,
  });

  factory TutorialCategoryDto.fromJson(Map<String, dynamic> json) =>
      TutorialCategoryDto(
        id: json['id'],
        nameUz: json['nameUz'],
        orderIndex: json['orderIndex'] ?? 0,
        sections: (json['sections'] as List<dynamic>?)
                ?.map((e) => TutorialSectionDto.fromJson(e))
                .toList() ??
            [],
      );
}

// ── Category Quiz ────────────────────────────────────────────────────────────

class CategoryQuizDto {
  final int id;
  final int categoryId;
  final String questionUz;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final int orderIndex;

  CategoryQuizDto({
    required this.id,
    required this.categoryId,
    required this.questionUz,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    required this.orderIndex,
  });

  factory CategoryQuizDto.fromJson(Map<String, dynamic> json) =>
      CategoryQuizDto(
        id: json['id'],
        categoryId: json['categoryId'],
        questionUz: json['questionUz'] ?? '',
        optionA: json['optionA'] ?? '',
        optionB: json['optionB'] ?? '',
        optionC: json['optionC'] ?? '',
        optionD: json['optionD'] ?? '',
        orderIndex: json['orderIndex'] ?? 0,
      );
}

class CategoryAnswerResponse {
  final bool isCorrect;
  final String correctOption;
  final double categoryProgress;

  CategoryAnswerResponse({
    required this.isCorrect,
    required this.correctOption,
    required this.categoryProgress,
  });

  factory CategoryAnswerResponse.fromJson(Map<String, dynamic> json) =>
      CategoryAnswerResponse(
        isCorrect: json['isCorrect'] ?? false,
        correctOption: json['correctOption'] ?? '',
        categoryProgress: (json['categoryProgress'] as num?)?.toDouble() ?? 0.0,
      );
}

// ── Overall Progress ─────────────────────────────────────────────────────────

class CategoryProgressDto {
  final int categoryId;
  final String categoryName;
  final double sectionProgress;
  final double categoryTestProgress;
  final double overallProgress;

  CategoryProgressDto({
    required this.categoryId,
    required this.categoryName,
    required this.sectionProgress,
    required this.categoryTestProgress,
    required this.overallProgress,
  });

  factory CategoryProgressDto.fromJson(Map<String, dynamic> json) =>
      CategoryProgressDto(
        categoryId: json['categoryId'] ?? 0,
        categoryName: json['categoryName'] ?? '',
        sectionProgress:
            (json['sectionProgress'] as num?)?.toDouble() ?? 0.0,
        categoryTestProgress:
            (json['categoryTestProgress'] as num?)?.toDouble() ?? 0.0,
        overallProgress:
            (json['overallProgress'] as num?)?.toDouble() ?? 0.0,
      );
}

class OverallProgressResponse {
  final List<CategoryProgressDto> categories;
  final double overallProgress;

  OverallProgressResponse({
    required this.categories,
    required this.overallProgress,
  });

  factory OverallProgressResponse.fromJson(Map<String, dynamic> json) =>
      OverallProgressResponse(
        categories: (json['categories'] as List<dynamic>?)
                ?.map((e) => CategoryProgressDto.fromJson(e))
                .toList() ??
            [],
        overallProgress:
            (json['overallProgress'] as num?)?.toDouble() ?? 0.0,
      );
}

// ── User Sync ────────────────────────────────────────────────────────────────

class UserSyncResponse {
  final List<SectionStatusDto> sectionStatuses;

  UserSyncResponse({required this.sectionStatuses});

  factory UserSyncResponse.fromJson(Map<String, dynamic> json) =>
      UserSyncResponse(
        sectionStatuses: (json['sectionStatuses'] as List<dynamic>?)
                ?.map((e) => SectionStatusDto.fromJson(e))
                .toList() ??
            [],
      );
}

class TutorialsResponse {
  final int totalCategories;
  final int totalSections;
  final List<TutorialCategoryDto> categories;

  TutorialsResponse({
    required this.totalCategories,
    required this.totalSections,
    required this.categories,
  });

  factory TutorialsResponse.fromJson(Map<String, dynamic> json) =>
      TutorialsResponse(
        totalCategories: json['totalCategories'] ?? 0,
        totalSections: json['totalSections'] ?? 0,
        categories: (json['categories'] as List<dynamic>?)
                ?.map((e) => TutorialCategoryDto.fromJson(e))
                .toList() ??
            [],
      );
}

// ── Kurslar (Final quiz + Sertifikat) ─────────────────────────────────────────

class CoursePublicDto {
  final int id;
  final String nameUz;
  final String? descriptionUz;
  final String? coverUrl;
  final String level;
  final int durationHours;
  final String? author;
  final int orderIndex;
  final int totalCategories;
  final bool isUnlocked;
  final bool isCompleted;
  final int finalScore;
  final bool hasCertificate;

  CoursePublicDto({
    required this.id,
    required this.nameUz,
    this.descriptionUz,
    this.coverUrl,
    this.level = 'BEGINNER',
    this.durationHours = 0,
    this.author,
    this.orderIndex = 0,
    this.totalCategories = 0,
    required this.isUnlocked,
    required this.isCompleted,
    this.finalScore = 0,
    this.hasCertificate = false,
  });

  factory CoursePublicDto.fromJson(Map<String, dynamic> json) =>
      CoursePublicDto(
        id: json['id'],
        nameUz: json['nameUz'] ?? '',
        descriptionUz: json['descriptionUz'],
        coverUrl: json['coverUrl'],
        level: json['level'] ?? 'BEGINNER',
        durationHours: json['durationHours'] ?? 0,
        author: json['author'],
        orderIndex: json['orderIndex'] ?? 0,
        totalCategories: json['totalCategories'] ?? 0,
        isUnlocked: json['isUnlocked'] ?? false,
        isCompleted: json['isCompleted'] ?? false,
        finalScore: json['finalScore'] ?? 0,
        hasCertificate: json['hasCertificate'] ?? false,
      );
}

class CourseFinalQuizDto {
  final int id;
  final int courseId;
  final String questionUz;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final int orderIndex;

  CourseFinalQuizDto({
    required this.id,
    required this.courseId,
    required this.questionUz,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    this.orderIndex = 0,
  });

  factory CourseFinalQuizDto.fromJson(Map<String, dynamic> json) =>
      CourseFinalQuizDto(
        id: json['id'],
        courseId: json['courseId'],
        questionUz: json['questionUz'] ?? '',
        optionA: json['optionA'] ?? '',
        optionB: json['optionB'] ?? '',
        optionC: json['optionC'] ?? '',
        optionD: json['optionD'] ?? '',
        orderIndex: json['orderIndex'] ?? 0,
      );

  String optionText(String letter) {
    switch (letter.toUpperCase()) {
      case 'A':
        return optionA;
      case 'B':
        return optionB;
      case 'C':
        return optionC;
      case 'D':
        return optionD;
      default:
        return '';
    }
  }
}

class CourseFinalQuizAnswer {
  final int quizId;
  final String selectedOption;

  CourseFinalQuizAnswer({required this.quizId, required this.selectedOption});

  Map<String, dynamic> toJson() =>
      {'quizId': quizId, 'selectedOption': selectedOption};
}

class CertificateDto {
  final int id;
  final int userId;
  final int courseId;
  final String courseName;
  final String certificateNumber;
  final String issuedAt;
  final String? registeredAt;
  final int score;
  final String? holderName;
  final String? filePdfUrl;
  final String? filePngUrl;
  final String? verifyUrl;

  CertificateDto({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.courseName,
    required this.certificateNumber,
    required this.issuedAt,
    this.registeredAt,
    required this.score,
    this.holderName,
    this.filePdfUrl,
    this.filePngUrl,
    this.verifyUrl,
  });

  factory CertificateDto.fromJson(Map<String, dynamic> json) => CertificateDto(
        id: json['id'],
        userId: json['userId'],
        courseId: json['courseId'],
        courseName: json['courseName'] ?? '',
        certificateNumber: json['certificateNumber'] ?? '',
        issuedAt: json['issuedAt'] ?? '',
        registeredAt: json['registeredAt'],
        score: json['score'] ?? 0,
        holderName: json['holderName'],
        filePdfUrl: json['filePdfUrl'],
        filePngUrl: json['filePngUrl'],
        verifyUrl: json['verifyUrl'],
      );
}

class CourseFinalQuizSubmitResponse {
  final int score;
  final bool passed;
  final int passThreshold;
  final int correctCount;
  final int totalCount;
  final int? nextCourseId;
  final CertificateDto? certificate;

  CourseFinalQuizSubmitResponse({
    required this.score,
    required this.passed,
    required this.passThreshold,
    required this.correctCount,
    required this.totalCount,
    this.nextCourseId,
    this.certificate,
  });

  factory CourseFinalQuizSubmitResponse.fromJson(Map<String, dynamic> json) =>
      CourseFinalQuizSubmitResponse(
        score: json['score'] ?? 0,
        passed: json['passed'] ?? false,
        passThreshold: json['passThreshold'] ?? 70,
        correctCount: json['correctCount'] ?? 0,
        totalCount: json['totalCount'] ?? 0,
        nextCourseId: json['nextCourseId'],
        certificate: json['certificate'] == null
            ? null
            : CertificateDto.fromJson(json['certificate']),
      );
}

class CertificateVerifyResponse {
  final bool valid;
  final String certificateNumber;
  final String? holderName;
  final String? courseName;
  final String? issuedAt;
  final int? score;

  CertificateVerifyResponse({
    required this.valid,
    required this.certificateNumber,
    this.holderName,
    this.courseName,
    this.issuedAt,
    this.score,
  });

  factory CertificateVerifyResponse.fromJson(Map<String, dynamic> json) =>
      CertificateVerifyResponse(
        valid: json['valid'] ?? false,
        certificateNumber: json['certificateNumber'] ?? '',
        holderName: json['holderName'],
        courseName: json['courseName'],
        issuedAt: json['issuedAt'],
        score: json['score'],
      );
}

// ── User Profile (Sertifikat uchun ro'yxatdan o'tish) ────────────────────────

class UserProfileRequest {
  final String firstName;
  final String lastName;
  final String pinfl;     // 14 digits
  final String idNumber;  // AD1797213 (2 letters + 7 digits)

  UserProfileRequest({
    required this.firstName,
    required this.lastName,
    required this.pinfl,
    required this.idNumber,
  });

  Map<String, dynamic> toJson() => {
        'firstName': firstName,
        'lastName': lastName,
        'pinfl': pinfl,
        'idNumber': idNumber,
      };

  static final RegExp pinflRegex = RegExp(r'^\d{14}$');
  static final RegExp idNumberRegex = RegExp(r'^[A-Z]{2}\d{7}$');

  String? validate() {
    if (firstName.trim().isEmpty) return "Ism kiritilmagan";
    if (lastName.trim().isEmpty) return "Familiya kiritilmagan";
    if (!pinflRegex.hasMatch(pinfl)) return "JSHSHR 14 ta raqamdan iborat bo'lishi kerak";
    if (!idNumberRegex.hasMatch(idNumber)) {
      return "ID raqam formati: AD1234567 (2 harf + 7 raqam)";
    }
    return null;
  }
}

class UserProfileDto {
  final String firstName;
  final String lastName;
  final String pinfl;
  final String idNumber;
  final String? submittedAt;

  UserProfileDto({
    required this.firstName,
    required this.lastName,
    required this.pinfl,
    required this.idNumber,
    this.submittedAt,
  });

  String get fullName => "$firstName $lastName".trim();

  factory UserProfileDto.fromJson(Map<String, dynamic> json) => UserProfileDto(
        firstName: json['firstName'] ?? '',
        lastName: json['lastName'] ?? '',
        pinfl: json['pinfl'] ?? '',
        idNumber: json['idNumber'] ?? '',
        submittedAt: json['submittedAt'],
      );
}

class DeviceProfileResponse {
  final int userId;
  final String recoveryCode;
  final UserProfileDto profile;

  DeviceProfileResponse({
    required this.userId,
    required this.recoveryCode,
    required this.profile,
  });

  factory DeviceProfileResponse.fromJson(Map<String, dynamic> json) =>
      DeviceProfileResponse(
        userId: json['userId'],
        recoveryCode: json['recoveryCode'] ?? '',
        profile: UserProfileDto.fromJson(json['profile'] ?? {}),
      );
}

// ── Quiz Attempts (SECTION / CATEGORY / COURSE_FINAL) ────────────────────────

class QuizAnswerItem {
  final int quizId;
  final String selectedOption;

  QuizAnswerItem({required this.quizId, required this.selectedOption});

  Map<String, dynamic> toJson() =>
      {'quizId': quizId, 'selectedOption': selectedOption};
}

class QuizAttemptResult {
  final int attemptNo;
  final int attemptsLeft;
  final int maxAttempts;
  final int scorePct;         // current attempt score
  final int aggregateScore;   // average (SECTION) or best (CATEGORY/FINAL)
  final bool passed;
  final int passThreshold;
  final int correctCount;
  final int totalCount;

  QuizAttemptResult({
    required this.attemptNo,
    required this.attemptsLeft,
    required this.maxAttempts,
    required this.scorePct,
    required this.aggregateScore,
    required this.passed,
    required this.passThreshold,
    required this.correctCount,
    required this.totalCount,
  });

  factory QuizAttemptResult.fromJson(Map<String, dynamic> json) =>
      QuizAttemptResult(
        attemptNo: json['attemptNo'] ?? 0,
        attemptsLeft: json['attemptsLeft'] ?? 0,
        maxAttempts: json['maxAttempts'] ?? 0,
        scorePct: json['scorePct'] ?? 0,
        aggregateScore: json['aggregateScore'] ?? 0,
        passed: json['passed'] ?? false,
        passThreshold: json['passThreshold'] ?? 70,
        correctCount: json['correctCount'] ?? 0,
        totalCount: json['totalCount'] ?? 0,
      );
}

class FinalQuizAttemptResult {
  final QuizAttemptResult base;
  final bool requireRegistration;   // profil yo'q
  final bool certificateClaimable;  // profil bor, claim qilish mumkin
  final int? nextCourseId;

  FinalQuizAttemptResult({
    required this.base,
    required this.requireRegistration,
    required this.certificateClaimable,
    this.nextCourseId,
  });

  factory FinalQuizAttemptResult.fromJson(Map<String, dynamic> json) =>
      FinalQuizAttemptResult(
        base: QuizAttemptResult(
          attemptNo: json['attemptNo'] ?? 0,
          attemptsLeft: json['attemptsLeft'] ?? 0,
          maxAttempts: 0,
          scorePct: json['scorePct'] ?? 0,
          aggregateScore: json['bestScore'] ?? 0,
          passed: json['passed'] ?? false,
          passThreshold: json['passThreshold'] ?? 70,
          correctCount: json['correctCount'] ?? 0,
          totalCount: json['totalCount'] ?? 0,
        ),
        requireRegistration: json['requireRegistration'] ?? false,
        certificateClaimable: json['certificateClaimable'] ?? false,
        nextCourseId: json['nextCourseId'],
      );
}

// ── Progress Snapshot (GET /courses/{id}/progress) ───────────────────────────

class SectionQuizStatusDto {
  final int sectionId;
  final String titleUz;
  final int attemptsUsed;
  final int attemptsLeft;
  final int aggregateScore; // average
  final bool passed;
  final bool hasQuiz;

  SectionQuizStatusDto({
    required this.sectionId,
    required this.titleUz,
    required this.attemptsUsed,
    required this.attemptsLeft,
    required this.aggregateScore,
    required this.passed,
    required this.hasQuiz,
  });

  factory SectionQuizStatusDto.fromJson(Map<String, dynamic> json) =>
      SectionQuizStatusDto(
        sectionId: json['sectionId'] ?? 0,
        titleUz: json['titleUz'] ?? '',
        attemptsUsed: json['attemptsUsed'] ?? 0,
        attemptsLeft: json['attemptsLeft'] ?? 0,
        aggregateScore: json['aggregateScore'] ?? 0,
        passed: json['passed'] ?? false,
        hasQuiz: json['hasQuiz'] ?? false,
      );
}

class CategoryQuizStatusDto {
  final int categoryId;
  final int attemptsUsed;
  final int attemptsLeft;
  final int aggregateScore; // best
  final bool passed;
  final bool unlocked;
  final bool hasQuiz;

  CategoryQuizStatusDto({
    required this.categoryId,
    required this.attemptsUsed,
    required this.attemptsLeft,
    required this.aggregateScore,
    required this.passed,
    required this.unlocked,
    required this.hasQuiz,
  });

  factory CategoryQuizStatusDto.fromJson(Map<String, dynamic> json) =>
      CategoryQuizStatusDto(
        categoryId: json['categoryId'] ?? 0,
        attemptsUsed: json['attemptsUsed'] ?? 0,
        attemptsLeft: json['attemptsLeft'] ?? 0,
        aggregateScore: json['bestScore'] ?? 0,
        passed: json['passed'] ?? false,
        unlocked: !(json['isBlocked'] as bool? ?? true),
        hasQuiz: json['hasQuiz'] ?? false,
      );
}

class FinalQuizStatusDto {
  final int attemptsUsed;
  final int attemptsLeft;
  final int aggregateScore; // best
  final bool passed;
  final bool unlocked;
  final bool hasQuiz;

  FinalQuizStatusDto({
    required this.attemptsUsed,
    required this.attemptsLeft,
    required this.aggregateScore,
    required this.passed,
    required this.unlocked,
    required this.hasQuiz,
  });

  factory FinalQuizStatusDto.fromJson(Map<String, dynamic> json) =>
      FinalQuizStatusDto(
        attemptsUsed: json['attemptsUsed'] ?? 0,
        attemptsLeft: json['attemptsLeft'] ?? 0,
        aggregateScore: json['bestScore'] ?? 0,
        passed: json['passed'] ?? false,
        unlocked: !(json['isBlocked'] as bool? ?? true),
        hasQuiz: json['hasQuiz'] ?? false,
      );
}

class CategoryProgressSnapshotDto {
  final int categoryId;
  final String nameUz;
  final List<SectionQuizStatusDto> sections;
  final CategoryQuizStatusDto categoryQuiz;

  CategoryProgressSnapshotDto({
    required this.categoryId,
    required this.nameUz,
    required this.sections,
    required this.categoryQuiz,
  });

  factory CategoryProgressSnapshotDto.fromJson(Map<String, dynamic> json) =>
      CategoryProgressSnapshotDto(
        categoryId: json['categoryId'] ?? 0,
        nameUz: json['nameUz'] ?? '',
        sections: (json['sections'] as List<dynamic>?)
                ?.map((e) => SectionQuizStatusDto.fromJson(e))
                .toList() ??
            [],
        categoryQuiz:
            CategoryQuizStatusDto.fromJson(json['categoryQuiz'] ?? {}),
      );
}

class CourseProgressSnapshotDto {
  final int courseId;
  final String nameUz;
  final List<CategoryProgressSnapshotDto> categories;
  final FinalQuizStatusDto finalQuiz;
  final bool hasProfile;
  final bool certificateClaimable;
  final bool hasCertificate;

  CourseProgressSnapshotDto({
    required this.courseId,
    required this.nameUz,
    required this.categories,
    required this.finalQuiz,
    required this.hasProfile,
    required this.certificateClaimable,
    required this.hasCertificate,
  });

  factory CourseProgressSnapshotDto.fromJson(Map<String, dynamic> json) =>
      CourseProgressSnapshotDto(
        courseId: json['courseId'] ?? 0,
        nameUz: json['nameUz'] ?? '',
        categories: (json['categories'] as List<dynamic>?)
                ?.map((e) => CategoryProgressSnapshotDto.fromJson(e))
                .toList() ??
            [],
        finalQuiz: FinalQuizStatusDto.fromJson(json['finalQuiz'] ?? {}),
        hasProfile: json['profileSubmitted'] ?? false,
        certificateClaimable: json['certificateClaimable'] ?? false,
        hasCertificate: json['hasCertificate'] ?? false,
      );
}
