import 'dart:async';
import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/quiz_model.dart';
import '../../models/question_model.dart';
import '../../models/result_model.dart';
import '../../utils/app_theme.dart';
import 'result_screen.dart';

class QuizScreen extends StatefulWidget {
  final QuizModel quiz;
  final int studentId;

  const QuizScreen({super.key, required this.quiz, required this.studentId});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<QuestionModel> _questions = [];
  Map<int, String?> _answers = {}; // question index -> selected option
  int _currentIndex = 0;
  bool _loading = true;
  bool _submitting = false;

  late int _remainingSeconds;
  Timer? _timer;
  late int _startTime;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.quiz.timeLimitMinutes * 60;
    _startTime = DateTime.now().millisecondsSinceEpoch;
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final questions = await DatabaseHelper().getQuizQuestions(widget.quiz.id!);
    setState(() { _questions = questions; _loading = false; });
    if (questions.isNotEmpty) _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remainingSeconds <= 0) {
        _timer?.cancel();
        _submitQuiz(autoSubmit: true);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  Future<void> _submitQuiz({bool autoSubmit = false}) async {
    if (_submitting) return;

    // Confirm if manual submit
    if (!autoSubmit) {
      final unanswered = _questions.length - _answers.values.where((v) => v != null).length;
      final confirm = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Submit Quiz?'),
          content: unanswered > 0
              ? Text('You have $unanswered unanswered question${unanswered > 1 ? 's' : ''}. Submit anyway?')
              : const Text('Are you sure you want to submit?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false),
                child: const Text('Continue Quiz')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true),
                child: const Text('Submit')),
          ],
        ),
      );
      if (confirm != true) return;
    }

    _timer?.cancel();
    setState(() => _submitting = true);

    final timeTaken = ((DateTime.now().millisecondsSinceEpoch - _startTime) / 1000).round();
    int score = 0;
    int totalMarks = 0;
    final answersList = <Map<String, dynamic>>[];

    for (int i = 0; i < _questions.length; i++) {
      final q = _questions[i];
      final selected = _answers[i];
      final isCorrect = selected == q.correctOption;
      totalMarks += q.marks;
      if (isCorrect) score += q.marks;
      answersList.add({
        'question_id': q.id!,
        'selected_option': selected,
        'is_correct': isCorrect,
      });
    }

    final result = ResultModel(
      studentId: widget.studentId,
      quizId: widget.quiz.id!,
      score: score,
      totalMarks: totalMarks,
      timeTakenSeconds: timeTaken,
      attemptedAt: DateTime.now().toIso8601String(),
    );

    final resultId = await DatabaseHelper().saveResult(result, answersList);

    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => ResultScreen(
          resultId: resultId,
          score: score,
          totalMarks: totalMarks,
          timeTaken: timeTaken,
          questions: _questions,
          answers: _answers,
          quizTitle: widget.quiz.title,
        )));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _timerText {
    final m = _remainingSeconds ~/ 60;
    final s = _remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Color get _timerColor {
    if (_remainingSeconds < 60) return AppTheme.danger;
    if (_remainingSeconds < 180) return AppTheme.warning;
    return AppTheme.success;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.quiz.title)),
        body: const Center(child: Text('No questions in this quiz yet.')),
      );
    }

    final q = _questions[_currentIndex];
    final answered = _answers.values.where((v) => v != null).length;

    return WillPopScope(
      onWillPop: () async {
        final leave = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Leave Quiz?'),
            content: const Text('Your progress will be lost.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false),
                  child: const Text('Stay')),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
                child: const Text('Leave'),
              ),
            ],
          ),
        );
        return leave ?? false;
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: SafeArea(
          child: Column(children: [
            // Top bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  border: Border(bottom: BorderSide(color: AppTheme.border))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.quiz.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15),
                            overflow: TextOverflow.ellipsis),
                        Text('$answered / ${_questions.length} answered',
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary)),
                      ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                      color: _timerColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _timerColor.withOpacity(0.3))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.timer_outlined, color: _timerColor, size: 18),
                    const SizedBox(width: 6),
                    Text(_timerText,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: _timerColor,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                  ]),
                ),
              ]),
            ),

            // Progress bar
            LinearProgressIndicator(
              value: (_currentIndex + 1) / _questions.length,
              backgroundColor: AppTheme.border,
              valueColor: const AlwaysStoppedAnimation(AppTheme.primary),
              minHeight: 3,
            ),

            // Question
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Question counter
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                              color: AppTheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(
                              'Q ${_currentIndex + 1} of ${_questions.length}',
                              style: const TextStyle(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                              color: AppTheme.warning.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20)),
                          child: Text('${q.marks} mark${q.marks > 1 ? 's' : ''}',
                              style: const TextStyle(
                                  color: AppTheme.warning,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ),
                      ]),
                      const SizedBox(height: 18),

                      // Question text
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.border)),
                        child: Text(q.questionText,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w600,
                                height: 1.5)),
                      ),
                      const SizedBox(height: 20),

                      // Options
                      ...['A', 'B', 'C', 'D'].asMap().entries.map((e) {
                        final letter = e.value;
                        final optText = q.getOption(letter);
                        final isSelected = _answers[_currentIndex] == letter;
                        return GestureDetector(
                          onTap: () =>
                              setState(() => _answers[_currentIndex] = letter),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.primary.withOpacity(0.08)
                                  : AppTheme.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primary
                                      : AppTheme.border,
                                  width: isSelected ? 2 : 1),
                            ),
                            child: Row(children: [
                              Container(
                                width: 34, height: 34,
                                decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primary
                                        : AppTheme.background,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: isSelected
                                            ? AppTheme.primary
                                            : AppTheme.border)),
                                child: Center(
                                  child: Text(letter,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: isSelected
                                              ? Colors.white
                                              : AppTheme.textSecondary)),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                  child: Text(optText,
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                          color: isSelected
                                              ? AppTheme.primary
                                              : AppTheme.textPrimary))),
                              if (isSelected)
                                const Icon(Icons.check_circle,
                                    color: AppTheme.primary, size: 20),
                            ]),
                          ),
                        );
                      }),
                    ]),
              ),
            ),

            // Navigation
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  border: Border(top: BorderSide(color: AppTheme.border))),
              child: Column(children: [
                // Question dots
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_questions.length, (i) {
                      final isCurrent = i == _currentIndex;
                      final isAnswered = _answers[i] != null;
                      return GestureDetector(
                        onTap: () => setState(() => _currentIndex = i),
                        child: Container(
                          width: isCurrent ? 28 : 22,
                          height: isCurrent ? 28 : 22,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? AppTheme.primary
                                : isAnswered
                                ? AppTheme.success.withOpacity(0.15)
                                : AppTheme.background,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: isCurrent
                                    ? AppTheme.primary
                                    : isAnswered
                                    ? AppTheme.success
                                    : AppTheme.border),
                          ),
                          child: Center(
                            child: Text('${i + 1}',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: isCurrent
                                        ? Colors.white
                                        : isAnswered
                                        ? AppTheme.success
                                        : AppTheme.textSecondary)),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  if (_currentIndex > 0)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            setState(() => _currentIndex--),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Previous'),
                      ),
                    ),
                  if (_currentIndex > 0) const SizedBox(width: 12),
                  if (_currentIndex < _questions.length - 1)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            setState(() => _currentIndex++),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Next'),
                      ),
                    )
                  else
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _submitting ? null : () => _submitQuiz(),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.success),
                        icon: _submitting
                            ? const SizedBox(height: 18, width: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.send_rounded),
                        label: const Text('Submit Quiz'),
                      ),
                    ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}