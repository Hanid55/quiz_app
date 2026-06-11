import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/result_model.dart';
import '../../utils/app_theme.dart';

class MyResultsScreen extends StatefulWidget {
  final int studentId;
  const MyResultsScreen({super.key, required this.studentId});

  @override
  State<MyResultsScreen> createState() => _MyResultsScreenState();
}

class _MyResultsScreenState extends State<MyResultsScreen> {
  List<ResultModel> _results = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await DatabaseHelper().getStudentResults(widget.studentId);
    setState(() { _results = r; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Results')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _results.isEmpty
          ? Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history_outlined, size: 64,
                    color: AppTheme.textSecondary.withOpacity(0.4)),
                const SizedBox(height: 12),
                const Text('No quizzes attempted yet',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                const Text('Take a quiz to see your results here',
                    style: TextStyle(color: AppTheme.textSecondary)),
              ]))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _results.length,
        itemBuilder: (_, i) => _resultCard(_results[i]),
      ),
    );
  }

  Widget _resultCard(ResultModel r) {
    final gradeColor = r.percentage >= 70
        ? AppTheme.success
        : r.percentage >= 50
        ? AppTheme.warning
        : AppTheme.danger;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(r.quizTitle ?? 'Quiz',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                  color: gradeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20)),
              child: Text('Grade ${r.grade}',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: gradeColor, fontSize: 13)),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.score} / ${r.totalMarks}',
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.w800,
                            color: gradeColor)),
                    Text('${r.percentage.toStringAsFixed(1)}%',
                        style: const TextStyle(color: AppTheme.textSecondary)),
                  ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Row(children: [
                const Icon(Icons.timer_outlined, size: 14,
                    color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(r.formattedTime,
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 13)),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.calendar_today_outlined, size: 14,
                    color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(r.attemptedAt.substring(0, 10),
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 13)),
              ]),
            ]),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: r.percentage / 100,
              backgroundColor: gradeColor.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation(gradeColor),
              minHeight: 6,
            ),
          ),
        ]),
      ),
    );
  }
}