import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'studentclient.dart';
import 'behavior.dart';
import 'announcements.dart';
import 'homework.dart';
import 'timetable.dart';
import 'login.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureProvider<StudentClient?>(
      create: (_) async {
        try {
          final client = StudentClient("", "21/10/2011");
          await client.login();

          return client;
        } catch (e) {
          print("Error logging in: $e");
          return null;
        }
      },
      initialData: null,
      child: MaterialApp(
        title: 'ClassCharts',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        ),
        home: const LoginScreen(),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ClassCharts'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Behavior"),
            Tab(text: "Announcements"),
            Tab(text: "Homework"),
            Tab(text: "Timetable"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Behavior Tab
          BehaviorTab(),

          // Announcements Tab
          AnnouncementsTab(),

          // Homework Tab
          HomeworkTab(),

          // Timetable Tab
          TimetableTab(),
        ],
      ),
    );
  }
}
