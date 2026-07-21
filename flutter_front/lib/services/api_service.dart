import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'auth_service.dart';

class ApiService {
  // Override at build time for on-device testing, e.g.
  //   flutter build apk --dart-define=BASE_URL=http://192.168.1.20:3000
  static const String _baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://localhost:3000',
  );
  final AuthService _authService = AuthService();

  // Get live match
  Future<Map<String, dynamic>?> getLiveMatch() async {
    try {
      final token = await _authService.getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/matches/live'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return null;
        }
        try {
          return jsonDecode(response.body) as Map<String, dynamic>?;
        } on FormatException catch (_) {
          print('Error fetching live match: empty or malformed JSON');
          return null;
        }
      }
      return null;
    } catch (e) {
      print('Error fetching live match: $e');
      return null;
    }
  }

  // Get coaching tip from Gemini
  Future<Map<String, dynamic>?> getCoachingTip() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/coach/tip'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Error fetching coaching tip: $e');
      return null;
    }
  }

  // Get news
  Future<List<dynamic>> getNews({String category = 'all'}) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/news?category=$category'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      print('Error fetching news: $e');
      return [];
    }
  }

  // Get user profile
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/users/profile'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Error fetching profile: $e');
      return null;
    }
  }

  // Upload video (web-compatible with bytes)
  Future<Map<String, dynamic>?> uploadVideo({
    required Uint8List fileBytes,
    required String fileName,
    required String title,
    String? description,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/videos/upload'),
      );

      // Add auth header
      final token = await _authService.getToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      // Determine content type based on file extension
      String contentType = 'video/mp4';
      final ext = fileName.toLowerCase().split('.').last;
      switch (ext) {
        case 'mp4':
          contentType = 'video/mp4';
          break;
        case 'avi':
          contentType = 'video/x-msvideo';
          break;
        case 'mov':
          contentType = 'video/quicktime';
          break;
        case 'wmv':
          contentType = 'video/x-ms-wmv';
          break;
        case 'flv':
          contentType = 'video/x-flv';
          break;
        case 'webm':
          contentType = 'video/webm';
          break;
      }

      // Add file from bytes (web compatible)
      final multipartFile = http.MultipartFile.fromBytes(
        'video',
        fileBytes,
        filename: fileName,
        contentType: MediaType.parse(contentType),
      );
      request.files.add(multipartFile);

      // Add fields
      request.fields['title'] = title;
      if (description != null && description.isNotEmpty) {
        request.fields['description'] = description;
      }

      print('Uploading video: $fileName (${fileBytes.length} bytes)');
      print('Content-Type: $contentType');
      print('Title: $title');

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('Upload response status: ${response.statusCode}');
      print('Upload response body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('Upload failed with status ${response.statusCode}: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error uploading video: $e');
      return null;
    }
  }

  // Get all videos
  Future<List<dynamic>> getVideos() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/videos'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      print('Error fetching videos: $e');
      return [];
    }
  }

  // Get my videos
  Future<List<dynamic>> getMyVideos() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/videos/my-videos'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      print('Error fetching my videos: $e');
      return [];
    }
  }

  // Get video details
  Future<Map<String, dynamic>?> getVideo(int id) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/videos/$id'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Error fetching video: $e');
      return null;
    }
  }

  // Delete video
  Future<bool> deleteVideo(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/videos/$id'),
        headers: _authService.authHeaders,
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error deleting video: $e');
      return false;
    }
  }

  // -----------------------------------------------------------------------
  // Analysis API methods
  // -----------------------------------------------------------------------

  /// Trigger AI analysis for a video. Returns the job ID.
  Future<Map<String, dynamic>?> triggerAnalysis(int videoId) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/videos/$videoId/analyze'),
        headers: {
          ..._authService.authHeaders,
          'Content-Type': 'application/json',
        },
      );

      print('Trigger analysis response: ${response.statusCode} ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('Trigger analysis failed: ${response.statusCode} ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error triggering analysis: $e');
      return null;
    }
  }

  /// Poll the analysis status for a video.
  Future<Map<String, dynamic>?> getAnalysisStatus(int videoId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/videos/$videoId/analysis-status'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Error fetching analysis status: $e');
      return null;
    }
  }

  /// Fetch cached analysis results for a video (cache-aside read).
  /// Returns the parsed result JSON when a completed analysis exists,
  /// otherwise null. Does not trigger a new analysis job.
  Future<Map<String, dynamic>?> getVideoAnalysis(int videoId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/videos/$videoId/analysis'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final cached = data['cached'] == true;
        return cached ? (data as Map<String, dynamic>) : null;
      }
      return null;
    } catch (e) {
      print('Error fetching video analysis: $e');
      return null;
    }
  }

  /// Auth headers (Bearer token). Used for authenticated video streaming on
  /// mobile, where the player can attach request headers directly to the
  /// network request.
  Map<String, String> get authHeaders => _authService.authHeaders;

  /// Convenience accessor for the current JWT (used to authenticate the
  /// browser <video> stream via a `?token=` query param).
  Future<String?> get authServiceToken => _authService.getToken();

  /// Stream URL for the raw (pre-analysis) uploaded video.
  String rawVideoStreamUrl(int videoId) {
    return '$_baseUrl/videos/$videoId/stream';
  }

  /// Stream URL for the raw (pre-analysis) uploaded video, with the JWT as a
  /// `?token=` query param so it can be played by a browser <video> element
  /// (which cannot set an Authorization header).
  Future<String> authenticatedRawStreamUrl(int videoId) async {
    final token = await _authService.getToken();
    final base = rawVideoStreamUrl(videoId);
    return token != null ? '$base?token=$token' : base;
  }

  /// Stream URL for the analyzed (annotated) video.
  String analyzedVideoStreamUrl(int videoId) {
    return '$_baseUrl/videos/$videoId/analyzed-stream';
  }

  /// Save analysis data for a video (used after analysis completes).
  Future<Map<String, dynamic>?> saveVideoAnalysis(
    int videoId,
    Map<String, dynamic> analysisData,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/videos/$videoId/save-analysis'),
        headers: {
          ..._authService.authHeaders,
          'Content-Type': 'application/json',
        },
        body: jsonEncode(analysisData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Error saving video analysis: $e');
      return null;
    }
  }

  /// Get AI coaching insights based on the latest analyzed video.
  Future<Map<String, dynamic>?> getCoachInsights() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/coach/insights'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error fetching coach insights: $e');
      return null;
    }
  }

  // -----------------------------------------------------------------------
  // Training Schedule API methods
  // -----------------------------------------------------------------------

  Future<List<dynamic>> getTrainingSchedule() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/coach/training-schedule'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        return jsonDecode(response.body) as List<dynamic>;
      }
      return [];
    } catch (e) {
      print('Error fetching training schedule: $e');
      return [];
    }
  }

  Future<List<dynamic>?> saveTrainingSchedule(List<dynamic> slots) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/coach/training-schedule'),
        headers: {
          ..._authService.authHeaders,
          'Content-Type': 'application/json',
        },
        body: jsonEncode(slots),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body) as List<dynamic>;
      }
      return null;
    } catch (e) {
      print('Error saving training schedule: $e');
      return null;
    }
  }

  Future<List<dynamic>?> regenerateTrainingSchedule(List<dynamic> slots) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/coach/training-schedule/regenerate'),
        headers: {
          ..._authService.authHeaders,
          'Content-Type': 'application/json',
        },
        body: jsonEncode(slots),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body) as List<dynamic>;
      }
      return null;
    } catch (e) {
      print('Error regenerating training schedule: $e');
      return null;
    }
  }

  Future<bool> deleteTrainingSchedule() async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/coach/training-schedule'),
        headers: _authService.authHeaders,
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error deleting schedule: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> addScheduleSlot(Map<String, dynamic> slot) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/coach/training-schedule/slot'),
        headers: {
          ..._authService.authHeaders,
          'Content-Type': 'application/json',
        },
        body: jsonEncode(slot),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error adding schedule slot: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateScheduleSlot(String id, Map<String, dynamic> updates) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/coach/training-schedule/$id'),
        headers: {
          ..._authService.authHeaders,
          'Content-Type': 'application/json',
        },
        body: jsonEncode(updates),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error updating schedule slot: $e');
      return null;
    }
  }

  Future<bool> deleteScheduleSlot(String id) async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/coach/training-schedule/$id'),
        headers: _authService.authHeaders,
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error deleting schedule slot: $e');
      return false;
    }
  }

  // -----------------------------------------------------------------------
  // Tactics Board API methods
  // -----------------------------------------------------------------------

  Future<Map<String, dynamic>?> getTacticsBoard({int team = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/coach/tactics-board?team=$team'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error fetching tactics board: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> saveTacticsBoard(List<dynamic> positions, String? formation, {int team = 1}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/coach/tactics-board'),
        headers: {
          ..._authService.authHeaders,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'positions': positions,
          'formation': formation,
          'team': team,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error saving tactics board: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> resetTacticsBoard(List<dynamic> positions, String formation, {int team = 1}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/coach/tactics-board/reset'),
        headers: {
          ..._authService.authHeaders,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'positions': positions,
          'formation': formation,
          'team': team,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error resetting tactics board: $e');
      return null;
    }
  }

  // Get last results for favorite teams
  Future<List<dynamic>> getLastFavoriteResults() async {
    try {
      final token = await _authService.getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/matches/last-results'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return [];
        }
        try {
          return jsonDecode(response.body) as List<dynamic>;
        } on FormatException catch (_) {
          print('Error fetching last favorite results: empty or malformed JSON');
          return [];
        }
      }
      return [];
    } catch (e) {
      print('Error fetching last favorite results: $e');
      return [];
    }
  }

  // Get upcoming matches
  Future<List<dynamic>> getUpcomingMatches() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/matches/upcoming'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as List<dynamic>;
      }
      return [];
    } catch (e) {
      print('Error fetching upcoming matches: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getNextFavoriteMatch() async {
    try {
      final token = await _authService.getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/matches/next-favorite'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return null;
        }
        try {
          return jsonDecode(response.body) as Map<String, dynamic>?;
        } on FormatException catch (_) {
          print('Error fetching next favorite match: empty or malformed JSON');
          return null;
        }
      }
      return null;
    } catch (e) {
      print('Error fetching next favorite match: $e');
      return null;
    }
  }

  Future<List<dynamic>> searchTeams(String query) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/teams/search?q=${Uri.encodeQueryComponent(query)}'),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List<dynamic>) {
          return decoded;
        }
        return [];
      }
      return [];
    } catch (e) {
      print('Error searching teams: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getTeam(int id) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/teams/$id'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error fetching team: $e');
      return null;
    }
  }

  Future<List<dynamic>> getTeamSquad(int teamId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/teams/$teamId/squad'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as List<dynamic>;
      }
      return [];
    } catch (e) {
      print('Error fetching squad: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getTeamFixtures(int teamId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/teams/$teamId/fixtures'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error fetching fixtures: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getMatchDetail(int matchId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/matches/detail/$matchId'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error fetching match detail: $e');
      return null;
    }
  }

  Future<List<dynamic>> getFavorites() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/favorites'),
        headers: _authService.authHeaders,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as List<dynamic>;
      }
      return [];
    } catch (e) {
      print('Error fetching favorites: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> addFavorite(Map<String, dynamic> favoriteData) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/favorites/teams'),
        headers: {
          ..._authService.authHeaders,
          'Content-Type': 'application/json',
        },
        body: jsonEncode(favoriteData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error adding favorite: $e');
      return null;
    }
  }

  Future<bool> removeFavorite(int teamId) async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/favorites/teams/$teamId'),
        headers: _authService.authHeaders,
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error removing favorite: $e');
      return false;
    }
  }
}
