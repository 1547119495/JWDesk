// lib/services/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/exam.dart';
import '../models/grade.dart';
import '../models/attendance.dart';
import '../exceptions/token_expired_exception.dart'; // ← 新增导入

const String baseUrl = 'http://192.168.0.196:8000';

class ApiService {
  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? '登录失败');
    }
  }

  // 通用检查函数：判断是否 token 失效
  void _checkForTokenExpiration(http.Response response, dynamic data) {
    // 方式1：检查 HTTP 状态码
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw TokenExpiredException('身份验证已失效，请重新登录');
    }

    // 方式2：检查业务逻辑中的 code（根据你的后端设计）
    if (data is Map<String, dynamic>) {
      if (data['code'] == 401 || data['code'] == 403) {
        throw TokenExpiredException(data['message'] ?? '登录状态已过期');
      }
      // 如果你的后端用 detail 字段说明 token 问题
      final detail = data['detail'];
      if (detail != null && detail is String) {
        if (detail.contains('token') && (detail.contains('expired') || detail.contains('invalid'))) {
          throw TokenExpiredException(detail);
        }
      }
    }
  }

  Future<List<Exam>> getExams(String token, {String xnm = "2024", String xqm = "12"}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/exam-schedule'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({'token': token, 'xnm': xnm, 'xqm': xqm}),
    );

    final data = jsonDecode(response.body);
    _checkForTokenExpiration(response, data); // ← 关键：检查 token

    if (response.statusCode == 200 && data['code'] == 200) {
      return (data['data'] as List).map((e) => Exam.fromJson(e)).toList();
    } else {
      throw Exception(data['message'] ?? '查询考试失败');
    }
  }

  Future<List<Grade>> getGrades(String token, {String xnm = "2024", String xqm = "12"}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/grades'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({'token': token, 'xnm': xnm, 'xqm': xqm}),
    );

    final data = jsonDecode(response.body);
    _checkForTokenExpiration(response, data); // ← 关键：检查 token

    if (response.statusCode == 200 && data['code'] == 200) {
      return (data['data'] as List).map((e) => Grade.fromJson(e)).toList();
    } else {
      throw Exception(data['message'] ?? '查询成绩失败');
    }
  }

  Future<List<AttendanceRecord>> getAttendance(String token, {String xnm = "2025", String xqm = "3"}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/attendance'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({'token': token, 'xnm': xnm, 'xqm': xqm}),
    );

    final data = jsonDecode(response.body);
    _checkForTokenExpiration(response, data); // ← 关键：检查 token

    if (response.statusCode == 200 && data['code'] == 200) {
      return (data['data'] as List).map((e) => AttendanceRecord.fromJson(e)).toList();
    } else {
      throw Exception(data['message'] ?? '查询点名失败');
    }
  }
}