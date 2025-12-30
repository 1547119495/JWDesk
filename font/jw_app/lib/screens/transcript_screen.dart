// lib/screens/transcript_screen.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data'; // 👈 必须导入
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import '../utils/token_manager.dart';

class TranscriptScreen extends StatefulWidget {
  const TranscriptScreen({super.key});

  @override
  State<TranscriptScreen> createState() => _TranscriptScreenState();
}

class _TranscriptScreenState extends State<TranscriptScreen> {
  File? _pdfFile;
  bool _isLoading = true;
  String? _error;

  // 用于强制重建 PdfViewPinch
  late Key _pdfKey;

  @override
  void initState() {
    super.initState();
    _pdfKey = UniqueKey(); // 初始 key
    _loadTranscriptPdf();
  }

  Future<void> _loadTranscriptPdf() async {
    try {
      final token = await TokenManager.getToken();
      if (token == null) {
        if (mounted) {
          setState(() {
            _error = '未登录，请重新登录';
            _isLoading = false;
          });
        }
        return;
      }

      final url = Uri.parse('http://192.168.0.196:8000/transcript');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token}),
      );

      if (response.statusCode == 200 &&
          response.headers['content-type'] != null &&
          response.headers['content-type']!.contains('application/pdf')) {

        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/transcript.pdf');
        await file.writeAsBytes(response.bodyBytes);

        if (mounted) {
          setState(() {
            _pdfFile = file;
            _isLoading = false;
            _error = null;
            _pdfKey = UniqueKey(); // 👈 换 key，强制重建 widget
          });
        }

      } else {
        String message;
        try {
          final body = utf8.decode(response.bodyBytes);
          final json = jsonDecode(body);
          message = json is Map ? json['message']?.toString() ?? body : body;
        } catch (e) {
          message = '服务器未返回有效的 PDF 文件';
        }
        throw Exception(message);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('学业成绩表'),
        actions: [
          if (_pdfFile != null)
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PDF 已保存到应用目录')),
                );
              },
            ),
        ],
      ),
      body: _error != null
          ? Center(child: Text('❌ $_error', style: const TextStyle(color: Colors.red)))
          : _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _pdfFile != null
                  ? PdfViewPinch(
                      key: _pdfKey, // 👈 用 key 控制重建
                      controller: PdfControllerPinch(
                        document: PdfDocument.openFile(_pdfFile!.path),
                      ),
                    )
                  : const Center(child: Text('无法加载 PDF')),
    );
  }
}