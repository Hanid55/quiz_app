import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/quiz_model.dart';
import '../../utils/app_theme.dart';
import '../../utils/session_manager.dart';
import '../login_screen.dart';
import 'create_quiz_screen.dart';
import 'admin_results_screen.dart';

class AdminDashboard extends StatefulWidget {
  final int userId;
  const AdminDashboard({super.key, required this.userId});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  List<QuizModel> _quizzes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadQuizzes();
  }

  Future<void> _loadQuizzes() async {
    setState(() => _loading = true);
    final quizzes = await DatabaseHelper().getAllQuizzes();
    setState(() { _quizzes = quizzes; _loading = false; });
  }

  Future<void> _toggleStatus(QuizModel quiz) async {
    await DatabaseHelper().toggleQuizStatus(quiz.id!, !quiz.isActive);
    _loadQuizzes();
  }

  Future<void> _deleteQuiz(QuizModel quiz) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Quiz'),
        content: Text('Delete "${quiz.title}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper().deleteQuiz(quiz.id!);
      _loadQuizzes();
    }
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
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
              icon: const Icon(Icons.bar_chart_rounded),
              tooltip: 'All Results',
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AdminResultsScreen()))),
          IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Logout',
              onPressed: _logout),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context,
              MaterialPageRoute(
                  builder: (_) => CreateQuizScreen(adminId: widget.userId)));
          _loadQuizzes();
        },
        icon: const Icon(Icons.add),
        label: const Text('New Quiz'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _quizzes.isEmpty
          ? _emptyState()
          : RefreshIndicator(
        onRefresh: _loadQuizzes,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _statsRow(),
            const SizedBox(height: 20),
            Text('Your Quizzes (${_quizzes.length})',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ..._quizzes.map((q) => _quizCard(q)),
          ],
        ),
      ),
    );
  }

  Widget _statsRow() {
    final active = _quizzes.where((q) => q.isActive).length;
    return Row(children: [
      _statCard('Total', _quizzes.length.toString(), Icons.quiz_outlined,
          AppTheme.primary),
      const SizedBox(width: 12),
      _statCard('Active', active.toString(), Icons.play_circle_outline,
          AppTheme.success),
      const SizedBox(width: 12),
      _statCard('Inactive', (_quizzes.length - active).toString(),
          Icons.pause_circle_outline, AppTheme.warning),
    ]);
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w700, color: color)),
          Text(label,
              style:
              const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ]),
      ),
    );
  }

  Widget _quizCard(QuizModel quiz) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.push(context,
              MaterialPageRoute(
                  builder: (_) =>
                      CreateQuizScreen(adminId: widget.userId, quiz: quiz)));
          _loadQuizzes();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(quiz.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 16)),
              ),
              _statusBadge(quiz.isActive),
            ]),
            if (quiz.description != null && quiz.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(quiz.description!,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: 12),
            Row(children: [
              _chip(Icons.timer_outlined, '${quiz.timeLimitMinutes} min',
                  AppTheme.accent),
              const SizedBox(width: 8),
              _chip(Icons.calendar_today_outlined,
                  quiz.createdAt.substring(0, 10), AppTheme.primary),
              const Spacer(),
              // Toggle button
              InkWell(
                onTap: () => _toggleStatus(quiz),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: quiz.isActive
                        ? AppTheme.warning.withOpacity(0.1)
                        : AppTheme.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    quiz.isActive ? 'Deactivate' : 'Activate',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: quiz.isActive
                            ? AppTheme.warning
                            : AppTheme.success),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => _deleteQuiz(quiz),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.delete_outline,
                      color: AppTheme.danger, size: 18),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _statusBadge(bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive
            ? AppTheme.success.withOpacity(0.12)
            : AppTheme.textSecondary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isActive ? AppTheme.success : AppTheme.textSecondary),
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: color)),
      ]),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.quiz_outlined, size: 80, color: AppTheme.textSecondary.withOpacity(0.4)),
        const SizedBox(height: 16),
        const Text('No quizzes yet',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text('Tap the + button to create your first quiz',
            style: TextStyle(color: AppTheme.textSecondary)),
      ]),
    );
  }
}