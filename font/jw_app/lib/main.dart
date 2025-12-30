import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/exam_screen.dart';
import 'screens/grade_screen.dart';
import 'screens/attendance_screen.dart';
import 'screens/test.dart';
import 'utils/token_manager.dart';
import 'screens/transcript_screen.dart'; // ← 添加这行！
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '教务系统',
      theme: ThemeData(primarySwatch: Colors.blue),
      initialRoute: '/',
      routes: {
        '/': (context) => FutureBuilder(
          future: TokenManager.getToken(),
          builder: (context, snapshot) {
            if (snapshot.data != null) {
              return HomeScreen();
            } else {
              return LoginScreen();
            }
          },
        ),
        '/login': (context) => LoginScreen(),
        '/home': (context) => HomeScreen(),
        '/exams': (context) => ExamScreen(),
        '/grades': (context) => GradeScreen(),
        '/attendance': (context) => AttendanceScreen(),
        '/transcript': (context) => TranscriptScreen(),
      },
    );
  }
}