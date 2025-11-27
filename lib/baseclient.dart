import 'dart:convert';
import 'package:http/http.dart' as http;
import 'consts.dart';

/// Base client for student/parent APIs.
abstract class BaseClient {
  /// Currently selected student ID
  int studentId = 0;

  /// Authentication cookies
  List<String> authCookies = [];

  /// Session ID
  String sessionId = '';

  /// Last time sessionId was refreshed
  int lastPing = 0;

  /// Base URL (student/parent)
  final String apiBase;

  BaseClient(this.apiBase);

  Future<void> login();

  /// Refreshes the session ID
  Future<void> getNewSessionId() async {
    final body = {'include_data': 'true'};

    final data = await makeAuthedRequest(
      '$apiBase/ping',
      method: 'POST',
      body: body,
      revalidateToken: false,
    );

    sessionId = data['meta']['session_id'];
    lastPing = DateTime.now().millisecondsSinceEpoch;
  }

  /// Makes an authenticated request
  Future<Map<String, dynamic>> makeAuthedRequest(
    String url, {
    String method = 'GET',
    Map<String, String>? headers,
    Map<String, dynamic>? body,
    bool revalidateToken = true,
  }) async {
    print("[DEBUG] URL: $url");

    if (sessionId.isEmpty) {
      throw Exception("No session ID");
    }

    // Token revalidation
    if (revalidateToken && lastPing > 0) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - lastPing + 5000 > PING_INTERVAL) {
        await getNewSessionId();
      }
    }

    final requestHeaders = {
      'Cookie': authCookies.join('; '),
      'Authorization': 'Basic $sessionId',
      'User-Agent': 'classcharts-api dart-port',
      if (headers != null) ...headers,
    };

    http.Response response;
    final uri = Uri.parse(url);

    if (method == 'POST') {
      response = await http.post(
        uri,
        headers: requestHeaders,
        body: body is Map<String, String>
            ? body
            : body?.map((k, v) => MapEntry(k, v.toString())),
      );
    } else {
      response = await http.get(uri, headers: requestHeaders);
    }

    Map<String, dynamic> jsonResp;

    try {
      jsonResp = jsonDecode(response.body);
    } catch (_) {
      throw Exception("Error parsing JSON: ${response.body}");
    }

    if (jsonResp['success'] == 0) {
      throw Exception(jsonResp['error']);
    }

    return jsonResp;
  }

  Future<Map<String, dynamic>> getStudentInfo() async {
    return makeAuthedRequest(
      '$apiBase/ping',
      method: 'POST',
      body: {'include_data': 'true'},
    );
  }

  // ---- Activity / Behaviour / Homeworks / etc ----
  Future<Map<String, dynamic>> getActivity({
    String? from,
    String? to,
    String? lastId,
  }) {
    final params = {
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (lastId != null) 'last_id': lastId,
    };

    final uri = Uri.parse(
      "$apiBase/activity/$studentId",
    ).replace(queryParameters: params);

    return makeAuthedRequest(uri.toString());
  }

  Future<List<dynamic>> getFullActivity({
    required String from,
    required String to,
  }) async {
    List<dynamic> data = [];
    int? prevLast;
    bool keepGoing = true;

    while (keepGoing) {
      final resp = await getActivity(
        from: from,
        to: to,
        lastId: prevLast?.toString(),
      );

      final fragment = resp['data'];
      if (fragment == null || fragment.isEmpty) {
        keepGoing = false;
      } else {
        data.addAll(fragment);
        prevLast = fragment.last['id'];
      }
    }

    return data;
  }

  Future<Map<String, dynamic>> getBehaviour({String? from, String? to}) {
    final uri = Uri.parse("$apiBase/behaviour/$studentId").replace(
      queryParameters: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
      },
    );

    return makeAuthedRequest(uri.toString());
  }

  Future<Map<String, dynamic>> getHomeworks({
    String? from,
    String? to,
    String? displayDate,
  }) {
    final uri = Uri.parse("$apiBase/homeworks/$studentId").replace(
      queryParameters: {
        if (displayDate != null) 'display_date': displayDate,
        if (from != null) 'from': from,
        if (to != null) 'to': to,
      },
    );

    return makeAuthedRequest(uri.toString());
  }

  Future<Map<String, dynamic>> getLessons({required String date}) {
    final uri = Uri.parse(
      "$apiBase/timetable/$studentId",
    ).replace(queryParameters: {'date': date});

    return makeAuthedRequest(uri.toString());
  }

  Future<Map<String, dynamic>> getBadges() {
    return makeAuthedRequest("$apiBase/eventbadges/$studentId");
  }

  Future<Map<String, dynamic>> getAnnouncements() {
    return makeAuthedRequest("$apiBase/announcements/$studentId");
  }

  Future<Map<String, dynamic>> getDetentions() {
    return makeAuthedRequest("$apiBase/detentions/$studentId");
  }

  Future<Map<String, dynamic>> getAttendance({String? from, String? to}) {
    final uri = Uri.parse("$apiBase/attendance/$studentId").replace(
      queryParameters: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
      },
    );

    return makeAuthedRequest(uri.toString());
  }

  Future<Map<String, dynamic>> getPupilFields() {
    return makeAuthedRequest("$apiBase/customfields/$studentId");
  }

  Future<Map<String, dynamic>> toggleHomework(int id) {
    return makeAuthedRequest("$apiBase/homeworkticked/$id?pupil_id=$studentId");
  }
}
