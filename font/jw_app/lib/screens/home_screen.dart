// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import '../utils/token_manager.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 1; // 默认选中“教务中心”

  final List<FunctionItem> _functionItems = [
    FunctionItem('考试安排', Icons.calendar_today, '/exams'),
    FunctionItem('成绩查询', Icons.bar_chart, '/grades'),
    FunctionItem('点名情况', Icons.checklist, '/attendance'),
    FunctionItem('学业成绩表', Icons.assignment, '/transcript'), // 注意：你原写的是 /attendance，这里修正为独立路由
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('教务助手'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primary,
        actions: [
          IconButton(
            tooltip: '退出登录',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await TokenManager.clearToken();
              if (!mounted) return;
              Navigator.of(context).pushReplacementNamed('/login');
            },
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey[600],
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.help_outline),
            label: '辅助',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.school),
            label: '教务中心',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: '我的',
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return const Center(child: Text('辅助功能', style: TextStyle(fontSize: 20)));
      case 1:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '教务服务',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final maxWidth = constraints.maxWidth;
                    final buttonPerRow = maxWidth > 600 ? 3 : 2; // 平板显示3列，手机2列
                    final itemWidth = (maxWidth - 24 * (buttonPerRow - 1)) / buttonPerRow;

                    return GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: buttonPerRow,
                        crossAxisSpacing: 24,
                        mainAxisSpacing: 24,
                        childAspectRatio: 0.9,
                      ),
                      itemCount: _functionItems.length,
                      itemBuilder: (context, index) {
                        final item = _functionItems[index];
                        return _buildFunctionCard(
                          context,
                          item.label,
                          item.icon,
                          item.route,
                          width: itemWidth,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      case 2:
        return const Center(child: Text('个人中心', style: TextStyle(fontSize: 20)));
      default:
        return const SizedBox();
    }
  }

  Widget _buildFunctionCard(
    BuildContext context,
    String label,
    IconData icon,
    String route, {
    double? width,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.hardEdge,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 辅助数据类
class FunctionItem {
  final String label;
  final IconData icon;
  final String route;

  FunctionItem(this.label, this.icon, this.route);
}