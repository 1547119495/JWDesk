// lib/screens/exam_screen.dart
import 'package:flutter/material.dart';
import '../models/exam.dart';
import '../services/api_service.dart';
import '../utils/token_manager.dart';
import '../exceptions/token_expired_exception.dart'; // ← 新增

class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key});

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  final List<String> _academicYears = [
    '2022-2023',
    '2023-2024',
    '2024-2025',
    '2025-2026',
  ];

  final List<String> _terms = [
    '第一学期',
    '第二学期',
  ];

  String _selectedYearLabel = '2024-2025';
  String _selectedTermLabel = '第一学期';

  String? _token;
  List<Exam> _exams = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTokenAndFetch();
  }

  Future<void> _loadTokenAndFetch() async {
    try {
      final token = await TokenManager.getToken();
      if (token == null) {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed('/login');
        return;
      }
      if (!mounted) return;
      setState(() {
        _token = token;
      });
      _fetchExams();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('获取登录信息失败: $e')),
      );
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  String get _xnm => _selectedYearLabel.split('-')[0];
  String get _xqm => _selectedTermLabel == '第一学期' ? '3' : '12';

  Future<void> _fetchExams() async {
    if (_token == null || !mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final exams = await ApiService().getExams(_token!, xnm: _xnm, xqm: _xqm);
      if (!mounted) return;
      setState(() {
        _exams = exams;
      });
    } on TokenExpiredException {
      if (!mounted) return;
      await TokenManager.clearToken();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '加载失败：$e';
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('考试安排')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('学年', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedYearLabel,
                  items: _academicYears.map((year) {
                    return DropdownMenuItem<String>(
                      value: year,
                      child: Text(year),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null && value != _selectedYearLabel) {
                      setState(() {
                        _selectedYearLabel = value;
                      });
                      _fetchExams();
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text('学期', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedTermLabel,
                  items: _terms.map((term) {
                    return DropdownMenuItem<String>(
                      value: term,
                      child: Text(term),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null && value != _selectedTermLabel) {
                      setState(() {
                        _selectedTermLabel = value;
                      });
                      _fetchExams();
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                      : _exams.isEmpty
                          ? const Center(child: Text('暂无考试安排'))
                          : ListView.builder(
                              itemCount: _exams.length,
                              itemBuilder: (context, index) {
                                final exam = _exams[index];
                                return Card(
                                  margin: const EdgeInsets.symmetric(vertical: 6),
                                  child: ListTile(
                                    title: Text(exam.courseName),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('时间：${exam.examDate} ${exam.examTime}'),
                                        Text('地点：${exam.location}'),
                                        Text('座位号：${exam.seatNumber}'),
                                        Text('类型：${exam.examType}'),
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
}