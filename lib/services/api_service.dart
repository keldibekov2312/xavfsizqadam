import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/models.dart';
import 'device_service.dart';
import 'progress_notifier.dart';

class ApiService {
  // Android emulyatori uchun: 'http://10.0.2.2:8081'
  // Haqiqiy qurilma (LAN) uchun: 'http://172.16.5.164:8081'
  // Production → 'https://api.kiberqalqon.uz'
  static const String baseUrl = 'http://192.168.0.63:8081';

  static const _defaultTimeout = Duration(seconds: 15);
  static const _aiTimeout = Duration(seconds: 60);

  // ── Device ────────────────────────────────────────────────────────────────

  static Future<bool> registerDevice(String deviceHash, String appVersion) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/device/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'deviceHash': deviceHash, 'appVersion': appVersion}),
          )
          .timeout(_defaultTimeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ── Categories ────────────────────────────────────────────────────────────

  static Future<List<CategoryDto>> getCategories() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/v1/categories'))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return data.map((e) => CategoryDto.fromJson(e)).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<List<CategoryDto>> getCourseCategories(
      int courseId, String deviceHash) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/courses/$courseId/categories')
          .replace(queryParameters: {'deviceHash': deviceHash});
      final res = await http.get(uri).timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return data.map((e) => CategoryDto.fromJson(e)).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<CategoryDto?> getCategoryById(int id) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/v1/categories/$id'))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        return CategoryDto.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Category Quiz ─────────────────────────────────────────────────────────

  static Future<List<CategoryQuizDto>> getCategoryQuizzes(int categoryId) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/v1/categories/$categoryId/quizzes'))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return data.map((e) => CategoryQuizDto.fromJson(e)).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<CategoryAnswerResponse?> submitCategoryAnswer(
      String deviceHash, int quizId, String selectedOption) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/category-quiz/answer'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'deviceHash': deviceHash,
              'quizId': quizId,
              'selectedOption': selectedOption,
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final parsed = CategoryAnswerResponse.fromJson(jsonDecode(res.body)['data']);
        ProgressNotifier.instance.ping();
        return parsed;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Overall Progress ──────────────────────────────────────────────────────

  /// Umumiy o'zlashtirish foizini olish.
  ///
  /// Agar [userId] va [recoveryToken] berilgan bo'lsa → yangi tizim
  /// (QuizAttemptsTable): `GET /api/v1/users/{userId}/progress/overall?recoveryToken=...`
  ///
  /// Aks holda → eski tizim (UserProgressTable / CategoryQuizResultsTable):
  /// `POST /api/v1/progress/overall` body: { deviceHash }
  static Future<OverallProgressResponse?> getOverallProgress(
      String deviceHash, {int? userId, String? recoveryToken}) async {
    try {
      if (userId != null && recoveryToken != null) {
        // Yangi endpoint — foydalanuvchi tizimi (QuizAttemptsTable)
        final uri = Uri.parse('$baseUrl/api/v1/users/$userId/progress/overall')
            .replace(queryParameters: {'recoveryToken': recoveryToken});
        final res = await http
            .get(uri, headers: _ownerHeaders(deviceHash: deviceHash))
            .timeout(_defaultTimeout);
        if (res.statusCode == 200) {
          return OverallProgressResponse.fromJson(jsonDecode(res.body)['data']);
        }
        return null;
      } else {
        // Eski endpoint — qurilma tizimi (fallback)
        final res = await http
            .post(
              Uri.parse('$baseUrl/api/v1/progress/overall'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'deviceHash': deviceHash, 'appVersion': '1.0.0'}),
            )
            .timeout(_defaultTimeout);
        if (res.statusCode == 200) {
          return OverallProgressResponse.fromJson(jsonDecode(res.body)['data']);
        }
        return null;
      }
    } catch (_) {
      return null;
    }
  }

  // ── User Sync / Status ────────────────────────────────────────────────────

  static Future<({UserSyncResponse? data, bool invalidCredentials})> syncUser(
    String recoveryCode,
    String deviceId, {
    List<int> completedSectionIds = const [],
    List<int> unlockedSectionIds = const [],
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/users/sync'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'recoveryToken': recoveryCode,
              'deviceId': deviceId,
              'completedSectionIds': completedSectionIds,
              'unlockedSectionIds': unlockedSectionIds,
              'appVersion': '1.0.0',
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final parsed = UserSyncResponse.fromJson(jsonDecode(res.body)['data']);
        ProgressNotifier.instance.ping();
        return (data: parsed, invalidCredentials: false);
      }
      // 400/401/403 — token DB da topilmadi yoki yaroqsiz
      final isCredentialError = res.statusCode == 400 ||
          res.statusCode == 401 ||
          res.statusCode == 403;
      return (data: null, invalidCredentials: isCredentialError);
    } catch (_) {
      return (data: null, invalidCredentials: false);
    }
  }

  static Future<List<SectionStatusDto>> getUserProgressStatus(
      int userId, String recoveryCode) async {
    try {
      final uri = Uri.parse(
              '$baseUrl/api/v1/users/$userId/progress/status')
          .replace(queryParameters: {'recoveryToken': recoveryCode});
      final deviceHash = await DeviceService.getDeviceHash();
      final res = await http
          .get(uri, headers: _ownerHeaders(deviceHash: deviceHash))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return data.map((e) => SectionStatusDto.fromJson(e)).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  // ── Tutorials ─────────────────────────────────────────────────────────────

  static Future<TutorialsResponse?> getTutorials(String deviceHash) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/v1/tutorials?deviceHash=$deviceHash'))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        return TutorialsResponse.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Sections ──────────────────────────────────────────────────────────────

  static Future<List<SectionListItemDto>> getSections(
      int categoryId, String deviceHash) async {
    try {
      final res = await http
          .get(Uri.parse(
              '$baseUrl/api/v1/sections?categoryId=$categoryId&deviceHash=$deviceHash'))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return data.map((e) => SectionListItemDto.fromJson(e)).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<SectionDto?> getSectionDetail(
      int sectionId, String deviceHash) async {
    try {
      final res = await http
          .get(Uri.parse(
              '$baseUrl/api/v1/sections/$sectionId?deviceHash=$deviceHash'))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        return SectionDto.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Quiz ──────────────────────────────────────────────────────────────────

  static Future<AnswerResponse?> submitAnswer(
      String deviceHash, int quizId, String selectedOption) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/quiz/answer'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'deviceHash': deviceHash,
              'quizId': quizId,
              'selectedOption': selectedOption,
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final parsed = AnswerResponse.fromJson(jsonDecode(res.body)['data']);
        ProgressNotifier.instance.ping();
        return parsed;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── AI ────────────────────────────────────────────────────────────────────

  static Future<AiModelsResponse?> getAiModels() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/v1/ai/models'))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        return AiModelsResponse.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // Extracts backend's Uzbek error string from an ErrorResponse body.
  static AiCallResult _parseAiError(http.Response res) {
    try {
      final decoded = jsonDecode(res.body);
      final msg = (decoded is Map && decoded['error'] is String)
          ? decoded['error'] as String
          : null;
      if (msg != null && msg.isNotEmpty) {
        return AiCallResult.error(msg, res.statusCode);
      }
    } catch (_) {}
    return AiCallResult.error(
      "Server javob bermadi. Internet aloqasini tekshiring.",
      res.statusCode,
    );
  }

  static Future<AiCallResult> askAi(
      String question, String deviceHash,
      {String? model}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/ai/ask'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'question': question,
              'deviceHash': deviceHash,
              if (model != null && model.isNotEmpty) 'model': model,
            }),
          )
          .timeout(_aiTimeout);
      debugPrint('[AI] askAi status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        return AiCallResult.success(
            AiAnalysisResponse.fromJson(jsonDecode(res.body)['data']));
      }
      return _parseAiError(res);
    } catch (e) {
      debugPrint('[AI] askAi error: $e');
      return AiCallResult.error(
          "Tarmoq xatosi. Internet aloqasini tekshiring.");
    }
  }

  static Future<AiCallResult> analyzeScreenshot(
      Uint8List imageBytes, String deviceHash,
      {String? model}) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/ai/analyze-screenshot');
      final request = http.MultipartRequest('POST', uri)
        ..fields['deviceHash'] = deviceHash
        ..files.add(http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: 'screenshot.jpg',
          contentType: MediaType('image', 'jpeg'),
        ));
      if (model != null && model.isNotEmpty) {
        request.fields['model'] = model;
      }
      final streamed = await request.send().timeout(_aiTimeout);
      final res = await http.Response.fromStream(streamed);
      debugPrint('[AI] analyzeScreenshot status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        return AiCallResult.success(
            AiAnalysisResponse.fromJson(jsonDecode(res.body)['data']));
      }
      return _parseAiError(res);
    } catch (e) {
      debugPrint('[AI] analyzeScreenshot error: $e');
      return AiCallResult.error(
          "Tarmoq xatosi. Internet aloqasini tekshiring.");
    }
  }

  // ── APK Analysis ───────────────────────────────────────────────────────────

  static Future<AiCallResult> analyzeApk(
      Uint8List apkBytes, String fileName, String deviceHash,
      {String? model}) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/ai/analyze-apk');
      final request = http.MultipartRequest('POST', uri)
        ..fields['deviceHash'] = deviceHash
        ..files.add(http.MultipartFile.fromBytes(
          'apk',
          apkBytes,
          filename: fileName,
          contentType: MediaType('application', 'vnd.android.package-archive'),
        ));
      if (model != null && model.isNotEmpty) {
        request.fields['model'] = model;
      }
      final streamed = await request.send().timeout(_aiTimeout);
      final res = await http.Response.fromStream(streamed);
      debugPrint('[AI] analyzeApk status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        return AiCallResult.success(
            AiAnalysisResponse.fromJson(jsonDecode(res.body)['data']));
      }
      return _parseAiError(res);
    } catch (e) {
      debugPrint('[AI] analyzeApk error: $e');
      return AiCallResult.error(
          "Tarmoq xatosi. Internet aloqasini tekshiring.");
    }
  }

  static Future<AiCallResult> analyzeLink(
      String url, String deviceHash,
      {String? model}) async {
    try {
      final body = <String, dynamic>{'url': url, 'deviceHash': deviceHash};
      if (model != null && model.isNotEmpty) body['model'] = model;
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/ai/analyze-link'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_aiTimeout);
      debugPrint('[AI] analyzeLink status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        return AiCallResult.success(
            AiAnalysisResponse.fromJson(jsonDecode(res.body)['data']));
      }
      return _parseAiError(res);
    } catch (e) {
      debugPrint('[AI] analyzeLink error: $e');
      return AiCallResult.error(
          "Tarmoq xatosi. Internet aloqasini tekshiring.");
    }
  }

  // ── Voice (audio in → text + audio out) ───────────────────────────────────

  /// Foydalanuvchi audio'sini backend'ga yuboradi va javob (transcript + reply
  /// text + AI ovozli javob PCM 24kHz mono base64) qaytaradi.
  /// audioMime: "audio/aac", "audio/wav", "audio/mp4" va h.k.
  static Future<({String transcript, String replyText, Uint8List? replyAudio, String? error})>
      voiceTurn(Uint8List audioBytes, String audioMime, String deviceHash) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/ai/voice');
      final mimeParts = audioMime.split('/');
      final request = http.MultipartRequest('POST', uri)
        ..fields['deviceHash'] = deviceHash
        ..fields['mime'] = audioMime
        ..files.add(http.MultipartFile.fromBytes(
          'audio',
          audioBytes,
          filename: 'voice.${mimeParts.elementAtOrNull(1) ?? "bin"}',
          contentType: mimeParts.length == 2
              ? MediaType(mimeParts[0], mimeParts[1])
              : MediaType('audio', 'aac'),
        ));
      final streamed = await request.send().timeout(_aiTimeout);
      final res = await http.Response.fromStream(streamed);
      debugPrint('[Voice] POST status=${res.statusCode} body=${res.body.length}B');
      if (res.statusCode != 200) {
        final err = _extractError(res) ?? 'Server xatosi (${res.statusCode})';
        return (transcript: '', replyText: '', replyAudio: null, error: err);
      }
      final data = jsonDecode(res.body)['data'] as Map<String, dynamic>;
      final audioB64 = data['replyAudioBase64'] as String? ?? '';
      final audio = audioB64.isNotEmpty ? base64Decode(audioB64) : null;
      return (
        transcript: (data['transcript'] as String?) ?? '',
        replyText: (data['replyText'] as String?) ?? '',
        replyAudio: audio,
        error: null,
      );
    } catch (e) {
      debugPrint('[Voice] voiceTurn error: $e');
      return (
        transcript: '',
        replyText: '',
        replyAudio: null,
        error: 'Tarmoq xatosi. Internet aloqasini tekshiring.',
      );
    }
  }

  // ── Progress Sync ──────────────────────────────────────────────────────────

  static Future<SyncResponse?> syncProgress(String deviceHash) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/progress/sync'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'deviceHash': deviceHash, 'appVersion': '1.0.0'}),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        return SyncResponse.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Comments ───────────────────────────────────────────────────────────────

  static Future<CommentsResponse?> getComments(
      int videoId, String deviceHash) async {
    try {
      final res = await http
          .get(Uri.parse(
              '$baseUrl/api/v1/videos/$videoId/comments?deviceHash=$deviceHash'))
          .timeout(_defaultTimeout);
      debugPrint('[API] getComments status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        return CommentsResponse.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (e) {
      debugPrint('[API] getComments error: $e');
      return null;
    }
  }

  static Future<CommentDto?> addComment(
      int videoId, String deviceHash, String text) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/videos/$videoId/comments'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'deviceHash': deviceHash, 'text': text}),
          )
          .timeout(_defaultTimeout);
      debugPrint('[API] addComment status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200 || res.statusCode == 201) {
        return CommentDto.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (e) {
      debugPrint('[API] addComment error: $e');
      return null;
    }
  }

  static Future<CommentDto?> addReply(
      int videoId, int parentCommentId, String deviceHash, String text) async {
    try {
      final res = await http
          .post(
            Uri.parse(
                '$baseUrl/api/v1/videos/$videoId/comments/$parentCommentId/reply'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'deviceHash': deviceHash, 'text': text}),
          )
          .timeout(_defaultTimeout);
      debugPrint('[API] addReply status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200 || res.statusCode == 201) {
        return CommentDto.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (e) {
      debugPrint('[API] addReply error: $e');
      return null;
    }
  }

  static Future<bool> deleteComment(
      int videoId, int commentId, String deviceHash) async {
    try {
      final res = await http
          .delete(Uri.parse(
              '$baseUrl/api/v1/videos/$videoId/comments/$commentId?deviceHash=$deviceHash'))
          .timeout(_defaultTimeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ── Likes ──────────────────────────────────────────────────────────────────

  static Future<LikesCountResponse?> getLikes(
      int videoId, String deviceHash) async {
    try {
      final res = await http
          .get(Uri.parse(
              '$baseUrl/api/v1/videos/$videoId/likes?deviceHash=$deviceHash'))
          .timeout(_defaultTimeout);
      debugPrint('[API] getLikes status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        return LikesCountResponse.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (e) {
      debugPrint('[API] getLikes error: $e');
      return null;
    }
  }

  static Future<LikeResponse?> toggleLike(
      int videoId, String deviceHash) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/videos/$videoId/like'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'deviceHash': deviceHash}),
          )
          .timeout(_defaultTimeout);
      debugPrint('[API] toggleLike status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        return LikeResponse.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (e) {
      debugPrint('[API] toggleLike error: $e');
      return null;
    }
  }

  // ── User Account ───────────────────────────────────────────────────────────

  static Future<RegisterResponse?> registerUser(String deviceId) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/users/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'deviceId': deviceId,
              'appVersion': '1.0.0',
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final response = RegisterResponse.fromJson(jsonDecode(res.body)['data']);
        await DeviceService.saveUserId(response.userId);
        await DeviceService.saveRecoveryCode(response.recoveryCode);
        return response;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Courses / Final Quiz / Certificates ───────────────────────────────────

  static Future<List<CoursePublicDto>> getCoursesAnonymous() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/v1/courses'))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return data.map((e) => CoursePublicDto.fromJson(e)).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<List<CoursePublicDto>> getDeviceCourses(
      String deviceHash) async {
    try {
      final res = await http
          .get(
            Uri.parse('$baseUrl/api/v1/courses'),
            headers: {'X-Device-Hash': deviceHash},
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return data.map((e) => CoursePublicDto.fromJson(e)).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<List<CoursePublicDto>> getUserCourses(
      int userId, String recoveryToken) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/users/$userId/courses')
          .replace(queryParameters: {'recoveryToken': recoveryToken});
      final deviceHash = await DeviceService.getDeviceHash();
      final res = await http
          .get(uri, headers: _ownerHeaders(deviceHash: deviceHash))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return data.map((e) => CoursePublicDto.fromJson(e)).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Returns (quizzes, statusCode). statusCode 200=ok, 403=auth error, 0=network error.
  /// Backend recoveryToken yaroqsiz bo'lsa X-Device-Hash header orqali ham
  /// avtorizatsiya qabul qiladi (ikki yo'nalishli zaxira).
  static Future<(List<CourseFinalQuizDto>, int)> getCourseFinalQuiz(
      int userId, int courseId, String recoveryToken) async {
    try {
      final uri = Uri.parse(
              '$baseUrl/api/v1/users/$userId/courses/$courseId/final-quiz')
          .replace(queryParameters: {'recoveryToken': recoveryToken});
      final deviceHash = await DeviceService.getDeviceHash();
      final res = await http
          .get(uri, headers: _ownerHeaders(deviceHash: deviceHash))
          .timeout(_defaultTimeout);
      debugPrint('[API] getCourseFinalQuiz status=${res.statusCode}');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return (data.map((e) => CourseFinalQuizDto.fromJson(e)).toList(), 200);
        }
        return (<CourseFinalQuizDto>[], 200);
      }
      return (<CourseFinalQuizDto>[], res.statusCode);
    } catch (_) {
      return (<CourseFinalQuizDto>[], 0);
    }
  }

  static Future<List<CourseFinalQuizDto>> getCourseFinalQuizQuestions(
    int courseId, {
    int? userId,
    String? recoveryToken,
    String? deviceHash,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/courses/$courseId/final-quiz')
          .replace(queryParameters: _ownerQuery(userId: userId, recoveryToken: recoveryToken));
      final res = await http
          .get(uri, headers: _ownerHeaders(deviceHash: deviceHash))
          .timeout(_defaultTimeout);
      debugPrint('[API] getCourseFinalQuizQuestions status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final data = decoded['data'];
        if (data is List) {
          return data.map((e) => CourseFinalQuizDto.fromJson(e)).toList();
        }
        if (data is Map) {
          for (final key in data.keys) {
            if (data[key] is List) {
              return (data[key] as List).map((e) => CourseFinalQuizDto.fromJson(e)).toList();
            }
          }
        }
      }
      return [];
    } catch (e) {
      debugPrint('[API] getCourseFinalQuizQuestions error: $e');
      rethrow;
    }
  }

  static Future<CourseFinalQuizSubmitResponse?> submitCourseFinalQuiz(
    int userId,
    int courseId,
    String recoveryToken,
    List<CourseFinalQuizAnswer> answers, {
    String? holderName,
  }) async {
    try {
      final uri = Uri.parse(
              '$baseUrl/api/v1/users/$userId/courses/$courseId/final-quiz/submit')
          .replace(queryParameters: {'recoveryToken': recoveryToken});
      final deviceHash = await DeviceService.getDeviceHash();
      final res = await http
          .post(
            uri,
            headers: _ownerHeaders(deviceHash: deviceHash),
            body: jsonEncode({
              'answers': answers.map((a) => a.toJson()).toList(),
              if (holderName != null) 'holderName': holderName,
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final parsed = CourseFinalQuizSubmitResponse.fromJson(
            jsonDecode(res.body)['data']);
        ProgressNotifier.instance.ping();
        return parsed;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<List<CertificateDto>> getUserCertificates(
      int userId, String recoveryToken) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/users/$userId/certificates')
          .replace(queryParameters: {'recoveryToken': recoveryToken});
      final deviceHash = await DeviceService.getDeviceHash();
      final res = await http
          .get(uri, headers: _ownerHeaders(deviceHash: deviceHash))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        if (data is List) {
          return data.map((e) => CertificateDto.fromJson(e)).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<CertificateVerifyResponse?> verifyCertificate(
      String certNumber) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/v1/certificates/verify/$certNumber'))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        return CertificateVerifyResponse.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<({RestoreUndoResponse? data, String? error})> undoRestore(
      String recoveryCode, String deviceId) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/users/restore/undo'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'recoveryCode': recoveryCode,
              'deviceId': deviceId,
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final parsed = RestoreUndoResponse.fromJson(jsonDecode(res.body)['data']);
        ProgressNotifier.instance.ping();
        return (data: parsed, error: null);
      }
      String? message;
      try {
        final body = jsonDecode(res.body);
        if (body is Map<String, dynamic>) {
          message = body['error'] as String? ?? body['message'] as String?;
        }
      } catch (_) {}
      return (
        data: null,
        error: message ?? 'Undo muvaffaqiyatsiz (${res.statusCode})',
      );
    } catch (e) {
      return (data: null, error: 'Tarmoq xatosi');
    }
  }

  // ── User Profile (Sertifikat uchun ro'yxat) ───────────────────────────────

  static Future<UserProfileDto?> getUserProfile(
      int userId, String recoveryToken) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/users/$userId/profile')
          .replace(queryParameters: {'recoveryToken': recoveryToken});
      final deviceHash = await DeviceService.getDeviceHash();
      final res = await http
          .get(uri, headers: _ownerHeaders(deviceHash: deviceHash))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        return UserProfileDto.fromJson(jsonDecode(res.body)['data']);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<({UserProfileDto? data, String? error})> submitUserProfile(
      int userId, String recoveryToken, UserProfileRequest req) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/users/$userId/profile')
          .replace(queryParameters: {'recoveryToken': recoveryToken});
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(req.toJson()),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        return (
          data: UserProfileDto.fromJson(jsonDecode(res.body)['data']),
          error: null
        );
      }
      return (data: null, error: _extractError(res));
    } catch (_) {
      return (data: null, error: 'Tarmoq xatosi');
    }
  }

  static Future<({DeviceProfileResponse? data, String? error})>
      submitDeviceProfile(String deviceId, UserProfileRequest req) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/devices/$deviceId/profile');
      final res = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'X-Device-Hash': deviceId,
            },
            body: jsonEncode(req.toJson()),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final parsed = DeviceProfileResponse.fromJson(
            jsonDecode(res.body)['data']);
        await DeviceService.saveUserId(parsed.userId);
        await DeviceService.saveRecoveryCode(parsed.recoveryCode);
        ProgressNotifier.instance.ping();
        return (data: parsed, error: null);
      }
      return (data: null, error: _extractError(res));
    } catch (_) {
      return (data: null, error: 'Tarmoq xatosi');
    }
  }

  // ── Attempt-based Quizzes (SECTION / CATEGORY / COURSE_FINAL) ─────────────

  static Map<String, String> _ownerHeaders({String? deviceHash}) {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (deviceHash != null && deviceHash.isNotEmpty) {
      h['X-Device-Hash'] = deviceHash;
    }
    return h;
  }

  static Map<String, String> _ownerQuery({
    int? userId,
    String? recoveryToken,
  }) {
    final q = <String, String>{};
    if (userId != null) q['userId'] = userId.toString();
    if (recoveryToken != null && recoveryToken.isNotEmpty) {
      q['recoveryToken'] = recoveryToken;
    }
    return q;
  }

  static Future<({QuizAttemptResult? data, String? error, int? statusCode})>
      submitSectionQuizAttempt(
    int sectionId,
    List<QuizAnswerItem> answers, {
    int? userId,
    String? recoveryToken,
    String? deviceHash,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/sections/$sectionId/quiz/submit')
          .replace(queryParameters: _ownerQuery(
              userId: userId, recoveryToken: recoveryToken));
      final res = await http
          .post(
            uri,
            headers: _ownerHeaders(deviceHash: deviceHash),
            body: jsonEncode({
              'answers': answers.map((a) => a.toJson()).toList(),
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        ProgressNotifier.instance.ping();
        return (
          data: QuizAttemptResult.fromJson(jsonDecode(res.body)['data']),
          error: null,
          statusCode: 200
        );
      }
      return (
        data: null,
        error: _extractError(res),
        statusCode: res.statusCode
      );
    } catch (_) {
      return (data: null, error: 'Tarmoq xatosi', statusCode: null);
    }
  }

  static Future<({QuizAttemptResult? data, String? error, int? statusCode})>
      submitCategoryQuizAttempt(
    int categoryId,
    List<QuizAnswerItem> answers, {
    int? userId,
    String? recoveryToken,
    String? deviceHash,
  }) async {
    try {
      final uri =
          Uri.parse('$baseUrl/api/v1/categories/$categoryId/quiz/submit')
              .replace(queryParameters: _ownerQuery(
                  userId: userId, recoveryToken: recoveryToken));
      final res = await http
          .post(
            uri,
            headers: _ownerHeaders(deviceHash: deviceHash),
            body: jsonEncode({
              'answers': answers.map((a) => a.toJson()).toList(),
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        ProgressNotifier.instance.ping();
        return (
          data: QuizAttemptResult.fromJson(jsonDecode(res.body)['data']),
          error: null,
          statusCode: 200
        );
      }
      return (
        data: null,
        error: _extractError(res),
        statusCode: res.statusCode
      );
    } catch (_) {
      return (data: null, error: 'Tarmoq xatosi', statusCode: null);
    }
  }

  static Future<({FinalQuizAttemptResult? data, String? error, int? statusCode})>
      submitCourseFinalQuizAttempt(
    int courseId,
    List<QuizAnswerItem> answers, {
    int? userId,
    String? recoveryToken,
    String? deviceHash,
  }) async {
    try {
      final uri =
          Uri.parse('$baseUrl/api/v1/courses/$courseId/final-quiz/submit')
              .replace(queryParameters: _ownerQuery(
                  userId: userId, recoveryToken: recoveryToken));
      final res = await http
          .post(
            uri,
            headers: _ownerHeaders(deviceHash: deviceHash),
            body: jsonEncode({
              'answers': answers.map((a) => a.toJson()).toList(),
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        ProgressNotifier.instance.ping();
        return (
          data: FinalQuizAttemptResult.fromJson(jsonDecode(res.body)['data']),
          error: null,
          statusCode: 200
        );
      }
      return (
        data: null,
        error: _extractError(res),
        statusCode: res.statusCode
      );
    } catch (_) {
      return (data: null, error: 'Tarmoq xatosi', statusCode: null);
    }
  }

  static Future<CourseProgressSnapshotDto?> getCourseProgressSnapshot(
    int courseId, {
    int? userId,
    String? recoveryToken,
    String? deviceHash,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/courses/$courseId/progress')
          .replace(queryParameters: _ownerQuery(
              userId: userId, recoveryToken: recoveryToken));
      final res = await http
          .get(uri, headers: _ownerHeaders(deviceHash: deviceHash))
          .timeout(_defaultTimeout);
      debugPrint('[API] getCourseProgressSnapshot status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        return CourseProgressSnapshotDto.fromJson(
            jsonDecode(res.body)['data']);
      }
      return null;
    } catch (e) {
      debugPrint('[API] getCourseProgressSnapshot error: $e');
      return null;
    }
  }

  static Future<({CertificateDto? data, String? error})> claimCertificate(
      int userId, int courseId, String recoveryToken, {String? deviceHash}) async {
    try {
      final uri = Uri.parse(
              '$baseUrl/api/v1/users/$userId/certificates/claim/$courseId')
          .replace(queryParameters: {'recoveryToken': recoveryToken});
      final res = await http
          .post(uri, headers: _ownerHeaders(deviceHash: deviceHash))
          .timeout(_defaultTimeout);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final parsed =
            CertificateDto.fromJson(jsonDecode(res.body)['data']);
        ProgressNotifier.instance.ping();
        return (data: parsed, error: null);
      }
      return (data: null, error: _extractError(res));
    } catch (_) {
      return (data: null, error: 'Tarmoq xatosi');
    }
  }

  static String? _extractError(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        return body['error'] as String? ?? body['message'] as String?;
      }
    } catch (_) {}
    return 'Xatolik (${res.statusCode})';
  }

  static Future<RestoreResponse?> restoreUser(
      String recoveryCode, String deviceId) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/v1/users/restore'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'recoveryCode': recoveryCode,
              'deviceId': deviceId,
              'appVersion': '1.0.0',
            }),
          )
          .timeout(_defaultTimeout);
      if (res.statusCode == 200) {
        final response = RestoreResponse.fromJson(jsonDecode(res.body)['data']);
        await DeviceService.saveUserId(response.userId);
        await DeviceService.saveRecoveryCode(response.recoveryCode);
        ProgressNotifier.instance.ping();
        return response;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
