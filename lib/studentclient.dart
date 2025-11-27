import 'dart:convert';
import 'package:http/http.dart' as http;
import 'baseclient.dart';
import 'consts.dart';

class StudentClient extends BaseClient {
  String studentCode;
  String dateOfBirth;

  StudentClient(this.studentCode, this.dateOfBirth) : super(API_BASE_STUDENT);

  @override
  Future<void> login() async {
    if (studentCode.isEmpty) {
      throw Exception("Student Code not provided");
    }

    // Build login form
    final body = {
      '_method': 'POST',
      'code': studentCode.toUpperCase(),
      'dob': dateOfBirth,
      'remember_me': '1',
      'recaptcha-token': 'no-token-available',
    };

    // Send POST request
    final response = await http.post(
      Uri.parse('$BASE_URL/student/login'),
      body: body,
      // Important: do not follow redirects automatically, we expect a 302
      headers: {'Accept': 'text/html,application/xhtml+xml'},
    );

    // Check login success
    if (response.statusCode != 302 ||
        !response.headers.containsKey('set-cookie')) {
      throw Exception("Unauthenticated: no authentication cookies returned");
    }

    // Save raw cookies
    final cookieHeader = response.headers['set-cookie']!;
    authCookies = cookieHeader.split(',');

    // Parse cookies
    final sessionCookies = _parseCookies(cookieHeader);

    // Extract session credentials cookie
    final rawSession = sessionCookies['student_session_credentials'];
    if (rawSession == null) {
      throw Exception("No session credentials found in cookies");
    }

    // Decode URL-encoded JSON before parsing
    final decoded = Uri.decodeComponent(rawSession);
    final sessionJson = jsonDecode(decoded);

    sessionId = sessionJson['session_id'];

    // Refresh session ID immediately
    await getNewSessionId();

    // Fetch student info to get studentId
    final user = await getStudentInfo();
    studentId = user['data']['user']['id'];

    print("Login successful! Student ID: $studentId");
  }

  /// Get reward shop items
  Future<Map<String, dynamic>> getRewards() {
    return makeAuthedRequest("$apiBase/rewards/$studentId");
  }

  /// Purchase reward
  Future<Map<String, dynamic>> purchaseReward(int itemId) {
    return makeAuthedRequest(
      "$apiBase/purchase/$itemId",
      method: "POST",
      body: {'pupil_id': studentId.toString()},
    );
  }

  /// Get student code (DOB format YYYY-MM-DD)
  Future<Map<String, dynamic>> getStudentCode(String dob) {
    return makeAuthedRequest(
      "$apiBase/getcode",
      method: "POST",
      headers: {'content-type': 'application/x-www-form-urlencoded'},
      body: {'date': dob},
    );
  }

  /// Cookie parser
  Map<String, String> _parseCookies(String cookieString) {
    final cookies = <String, String>{};

    for (final part in cookieString.split(',')) {
      final eq = part.indexOf('=');
      if (eq == -1) continue;

      final key = part.substring(0, eq).trim();
      final value = part.substring(eq + 1).split(';').first.trim();
      cookies[key] = value;
    }

    return cookies;
  }
}
