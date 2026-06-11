import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/quiz_model.dart';
import '../../models/result_model.dart';
import '../../utils/app_theme.dart';

class AdminResultsScreen extends StatefulWidget {
  const AdminResultsScreen({super.key});

  @override
  State<AdminResultsScreen> createState() => _AdminResultsScreenState();
}

class _AdminResultsScreenState extends State<AdminResultsScreen> {
  List<QuizModel> _quizzes = [];
  QuizModel? _selected;
  List<ResultModel> _results = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadQuizzes();
  }

  Future<void> _loadQuizzes() async {
    final q = await DatabaseHelper().getAllQuizzes();
    setState(() => _quizzes = q);
  }

  Future<void> _loadResults(QuizModel quiz) async {
    setState(() { _selected = quiz; _loading = true; });
    final r = await DatabaseHelper().getQuizResults(quiz.id!);
    setState(() { _results = r; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Results')),
      body: Column(children: [
        // Quiz selector
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(bottom: BorderSide(color: AppTheme.border))),
          child: DropdownButtonFormField<QuizModel>(
            value: _selected,
            decoration: const InputDecoration(
                labelText: 'Select Quiz',
                prefixIcon: Icon(Icons.quiz_outlined)),
            items: _quizzes
                .map((q) => DropdownMenuItem(value: q, child: Text(q.title)))
                .toList(),
            onChanged: (q) { if (q != null) _loadResults(q); },
          ),
        ),
        Expanded(
          child: _selected == null
              ? const Center(
              child: Text('Select a quiz to view results',
                  style: TextStyle(color: AppTheme.textSecondary)))
              : _loading
              ? const Center(child: CircularProgressIndicator())
              : _results.isEmpty
              ? const Center(
              child: Text('No students have attempted this quiz yet',
                  style: TextStyle(color: AppTheme.textSecondary)))
              : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _results.length,
            itemBuilder: (_, i) => _resultCard(_results[i], i + 1),
          ),
        ),
      ]),
    );
  }

  Widget _resultCard(ResultModel r, int rank) {
    Color rankColor = rank == 1
        ? const Color(0xFFFFD700)
        : rank == 2
        ? const Color(0xFFC0C0C0)
        : rank == 3
        ? const Color(0xFFCD7F32)
        : AppTheme.textSecondary;

    Color gradeColor = r.percentage >= 70
        ? AppTheme.success
        : r.percentage >= 50
        ? AppTheme.warning
        : AppTheme.danger;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          // Rank
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
                color: rankColor.withOpacity(0.15), shape: BoxShape.circle),
            child: Center(
              child: Text('$rank',
                  style: TextStyle(fontWeight: FontWeight.w700, color: rankColor)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.studentName ?? 'Student',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              Row(children: [
                const Icon(Icons.timer_outlined, size: 13,
                    color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(r.formattedTime,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
                const SizedBox(width: 10),
                const Icon(Icons.calendar_today_outlined, size: 13,
                    color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(r.attemptedAt.substring(0, 10),
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
              ]),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${r.score}/${r.totalMarks}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                  color: gradeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6)),
              child: Text(
                  '${r.percentage.toStringAsFixed(0)}% · ${r.grade}',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: gradeColor)),
            ),
          ]),
        ]),
      ),
    );
  }
}