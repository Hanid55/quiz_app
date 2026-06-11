import 'package:flutter/material.dart';
import '../../models/question_model.dart';
import '../../utils/app_theme.dart';

class ResultScreen extends StatelessWidget {
  final int resultId;
  final int score;
  final int totalMarks;
  final int timeTaken;
  final List<QuestionModel> questions;
  final Map<int, String?> answers;
  final String quizTitle;

  const ResultScreen({
    super.key,
    required this.resultId,
    required this.score,
    required this.totalMarks,
    required this.timeTaken,
    required this.questions,
    required this.answers,
    required this.quizTitle,
  });

  double get percentage => totalMarks == 0 ? 0 : (score / totalMarks) * 100;

  String get grade {
    if (percentage >= 90) return 'A+';
    if (percentage >= 80) return 'A';
    if (percentage >= 70) return 'B';
    if (percentage >= 60) return 'C';
    if (percentage >= 50) return 'D';
    return 'F';
  }

  Color get gradeColor {
    if (percentage >= 70) return AppTheme.success;
    if (percentage >= 50) return AppTheme.warning;
    return AppTheme.danger;
  }

  String get timerText {
    final m = timeTaken ~/ 60;
    final s = timeTaken % 60;
    return '${m}m ${s}s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(children: [
          // Result header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [gradeColor, gradeColor.withOpacity(0.7)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: Column(children: [
              const Icon(Icons.emoji_events_rounded, size: 56, color: Colors.white),
              const SizedBox(height: 12),
              Text(quizTitle,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 18,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('$score',
                    style: const TextStyle(
                        fontSize: 52, fontWeight: FontWeight.w800,
                        color: Colors.white)),
                Text('/$totalMarks',
                    style: TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w600,
                        color: Colors.white.withOpacity(0.7))),
              ]),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(
                    'Grade $grade  •  ${percentage.toStringAsFixed(1)}%',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16)),
              ),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.timer_outlined, color: Colors.white70, size: 16),
                const SizedBox(width: 6),
                Text('Time: $timerText',
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 14)),
              ]),
            ]),
          ),

          // Stats row
          Container(
            color: AppTheme.surface,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Row(children: [
              _stat('Correct',
                  questions.where((q) => answers[questions.indexOf(q)] == q.correctOption).length.toString(),
                  AppTheme.success),
              _divider(),
              _stat('Wrong',
                  questions.where((q) {
                    final a = answers[questions.indexOf(q)];
                    return a != null && a != q.correctOption;
                  }).length.toString(),
                  AppTheme.danger),
              _divider(),
              _stat('Skipped',
                  questions.where((q) => answers[questions.indexOf(q)] == null).length.toString(),
                  AppTheme.warning),
              _divider(),
              _stat('Total', questions.length.toString(), AppTheme.primary),
            ]),
          ),

          const Divider(height: 1),

          // Answer review
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: questions.length + 1,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('Answer Review',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  );
                }
                return _reviewCard(questions[i - 1], i - 1);
              },
            ),
          ),

          // Done button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
                icon: const Icon(Icons.home_rounded),
                label: const Text('Back to Dashboard'),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Expanded(
      child: Column(children: [
        Text(value,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w700, color: color)),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ]),
    );
  }

  Widget _divider() {
    return Container(
        width: 1, height: 32, color: AppTheme.border,
        margin: const EdgeInsets.symmetric(horizontal: 4));
  }

  Widget _reviewCard(QuestionModel q, int index) {
    final selected = answers[index];
    final isCorrect = selected == q.correctOption;
    final isSkipped = selected == null;

    Color cardColor = isSkipped
        ? AppTheme.warning.withOpacity(0.05)
        : isCorrect
        ? AppTheme.success.withOpacity(0.05)
        : AppTheme.danger.withOpacity(0.05);

    Color borderColor = isSkipped
        ? AppTheme.warning
        : isCorrect
        ? AppTheme.success
        : AppTheme.danger;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor.withOpacity(0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(
            isSkipped ? Icons.help_outline
                : isCorrect ? Icons.check_circle
                : Icons.cancel_outlined,
            color: borderColor, size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Q${index + 1}. ${q.questionText}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        ]),
        const SizedBox(height: 10),
        ...['A', 'B', 'C', 'D'].map((l) {
          final isCorrectOpt = l == q.correctOption;
          final isSelectedOpt = l == selected;
          Color optColor = isCorrectOpt
              ? AppTheme.success
              : isSelectedOpt && !isCorrectOpt
              ? AppTheme.danger
              : AppTheme.textSecondary;

          return Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(children: [
              Container(
                width: 22, height: 22,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCorrectOpt
                        ? AppTheme.success.withOpacity(0.15)
                        : isSelectedOpt
                        ? AppTheme.danger.withOpacity(0.15)
                        : Colors.transparent,
                    border: Border.all(color: optColor.withOpacity(0.5))),
                child: Center(
                    child: Text(l,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: optColor))),
              ),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(q.getOption(l),
                      style: TextStyle(fontSize: 13, color: optColor,
                          fontWeight: isCorrectOpt || isSelectedOpt
                              ? FontWeight.w600 : FontWeight.normal))),
              if (isCorrectOpt)
                const Icon(Icons.check, color: AppTheme.success, size: 15),
              if (isSelectedOpt && !isCorrectOpt)
                const Icon(Icons.close, color: AppTheme.danger, size: 15),
            ]),
          );
        }),
      ]),
    );
  }
}