import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/quiz_model.dart';
import '../../utils/app_theme.dart';
import '../../utils/session_manager.dart';
import '../login_screen.dart';
import 'quiz_screen.dart';
import 'my_results_screen.dart';

class StudentDashboard extends StatefulWidget {
  final int userId;
  const StudentDashboard({super.key, required this.userId});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  List<QuizModel> _quizzes = [];
  Map<int, bool> _attempted = {};
  bool _loading = true;
  String _studentName = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final session = await SessionManager.getSession();
    final quizzes = await DatabaseHelper().getActiveQuizzes();
    final attempted = <int, bool>{};
    for (final q in quizzes) {
      attempted[q.id!] = await DatabaseHelper()
          .hasStudentAttempted(widget.userId, q.id!);
    }
    setState(() {
      _quizzes = quizzes;
      _attempted = attempted;
      _studentName = session?['name'] ?? 'Student';
      _loading = false;
    });
  }

  Future<void> _logout() async {
    await SessionManager.clearSession();
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Quizzes'),
        actions: [
          IconButton(
              icon: const Icon(Icons.history_rounded),
              tooltip: 'My Results',
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => MyResultsScreen(studentId: widget.userId)))),
          IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Logout',
              onPressed: _logout),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadData,
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primary, AppTheme.primaryDark],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hello, $_studentName! 👋',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700,
                            color: Colors.white)),
                    const SizedBox(height: 6),
                    Text(
                        '${_quizzes.where((q) => _attempted[q.id] != true).length} quizzes available',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.8))),
                    const SizedBox(height: 16),
                    Row(children: [
                      _heroStat('Total', _quizzes.length),
                      const SizedBox(width: 20),
                      _heroStat('Done',
                          _attempted.values.where((v) => v).length),
                      const SizedBox(width: 20),
                      _heroStat(
                          'Pending',
                          _attempted.values.where((v) => !v).length),
                    ]),
                  ]),
            ),
          ),
          _quizzes.isEmpty
              ? SliverFillRemaining(
              child: Center(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.hourglass_empty_rounded,
                          size: 64,
                          color: AppTheme.textSecondary.withOpacity(0.4)),
                      const SizedBox(height: 12),
                      const Text('No quizzes available yet',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      const Text('Check back later!',
                          style: TextStyle(
                              color: AppTheme.textSecondary)),
                    ]),
              ))
              : SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                    (_, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text('Available Quizzes',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge),
                    );
                  }
                  return _quizCard(_quizzes[i - 1]);
                },
                childCount: _quizzes.length + 1,
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _heroStat(String label, int value) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$value',
          style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
      Text(label,
          style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7))),
    ]);
  }

  Widget _quizCard(QuizModel quiz) {
    final done = _attempted[quiz.id] == true;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: done ? null : () async {
          await Navigator.push(context, MaterialPageRoute(
              builder: (_) =>
                  QuizScreen(quiz: quiz, studentId: widget.userId)));
          _loadData();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(quiz.title,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: done ? AppTheme.textSecondary : AppTheme.textPrimary)),
              ),
              if (done)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppTheme.success.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.check_circle, size: 13, color: AppTheme.success),
                    SizedBox(width: 4),
                    Text('Completed',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600,
                            color: AppTheme.success)),
                  ]),
                ),
            ]),
            if (quiz.description != null && quiz.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(quiz.description!,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13),
                  maxLines: 2),
            ],
            const SizedBox(height: 14),
            Row(children: [
              _chip(Icons.timer_outlined, '${quiz.timeLimitMinutes} min',
                  AppTheme.accent),
              const Spacer(),
              if (!done)
                ElevatedButton(
                  onPressed: () async {
                    await Navigator.push(context,
                        MaterialPageRoute(
                            builder: (_) => QuizScreen(
                                quiz: quiz, studentId: widget.userId)));
                    _loadData();
                  },
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10)),
                  child: const Text('Start Quiz'),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 13, color: color)),
      ]),
    );
  }
}