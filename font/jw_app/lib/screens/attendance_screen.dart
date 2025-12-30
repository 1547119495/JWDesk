// lib/screens/attendance_screen.dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/token_manager.dart';
import '../models/attendance.dart';
import '../exceptions/token_expired_exception.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final List<String> _years = ['2025', '2024', '2023'];
  final Map<String, String> _termMap = {
    '第一学期': '3',
    '第二学期': '12',
  };

  String? _selectedYear;
  String? _selectedTermLabel;
  List<AttendanceRecord> _records = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedYear = _years.first;
    _selectedTermLabel = '第一学期';
    _fetchAttendance();
  }

  Future<void> _fetchAttendance() async {
    final token = await TokenManager.getToken();
    if (token == null) {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/login');
      return;
    }

    final xnm = _selectedYear!;
    final xqm = _termMap[_selectedTermLabel!]!;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final records = await ApiService().getAttendance(token, xnm: xnm, xqm: xqm);
      if (!mounted) return;
      setState(() {
        _records = records;
        _isLoading = false;
      });
    } on TokenExpiredException {
      if (!mounted) return;
      await TokenManager.clearToken();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('登录已过期，请重新登录')),
      );
      Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceAll('Exception: ', '');
      setState(() {
        _error = message;
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('加载失败：$message')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('点名情况'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 学年 + 学期选择
            Row(
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: '学年',
                      border: OutlineInputBorder(),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _selectedYear,
                        items: _years.map((year) {
                          return DropdownMenuItem<String>(
                            value: year,
                            child: Text('$year - ${int.parse(year) + 1} 学年'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _selectedYear = value;
                            });
                            _fetchAttendance();
                          }
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: '学期',
                      border: OutlineInputBorder(),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _selectedTermLabel,
                        items: _termMap.keys.map((label) {
                          return DropdownMenuItem<String>(
                            value: label,
                            child: Text(label),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _selectedTermLabel = value;
                            });
                            _fetchAttendance();
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 内容区域
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline, size: 60, color: Colors.red),
                              const SizedBox(height: 16),
                              Text('$_error', textAlign: TextAlign.center),
                            ],
                          ),
                        )
                      : _records.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.event_available_outlined, size: 60, color: Colors.grey),
                                  SizedBox(height: 16),
                                  Text(
                                    '暂无点名记录',
                                    style: TextStyle(fontSize: 16, color: Colors.grey),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              itemCount: _records.length,
                              itemBuilder: (context, index) {
                                final record = _records[index];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          record.courseName,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        _buildStatRow('正常出勤', record.normal, Colors.green),
                                        _buildStatRow('迟到', record.late, Colors.orange),
                                        _buildStatRow('早退', record.earlyLeave, Colors.blue),
                                        _buildStatRow('缺勤', record.absent, Colors.red),
                                        _buildStatRow('请假', record.leave, Colors.purple),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, int count, Color color) {
    return Row(
      children: [
        Container(
          width: 80,
          child: Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        Text(
          '$count 次',
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}