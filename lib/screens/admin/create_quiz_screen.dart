import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/quiz_model.dart';
import '../../models/question_model.dart';
import '../../utils/app_theme.dart';

class CreateQuizScreen extends StatefulWidget {
  final int adminId;
  final QuizModel? quiz; // null = create, non-null = edit

  const CreateQuizScreen({super.key, required this.adminId, this.quiz});

  @override
  State<CreateQuizScreen> createState() => _CreateQuizScreenState();
}

class _CreateQuizScreenState extends State<CreateQuizScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _quizFormKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  int _timeLimit = 10;
  bool _isActive = true;
  bool _saving = false;

  QuizModel? _savedQuiz;
  List<QuestionModel> _questions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (widget.quiz != null) {
      _titleCtrl.text = widget.quiz!.title;
      _descCtrl.text = widget.quiz!.description ?? '';
      _timeLimit = widget.quiz!.timeLimitMinutes;
      _isActive = widget.quiz!.isActive;
      _savedQuiz = widget.quiz;
      _loadQuestions();
    }
  }

  Future<void> _loadQuestions() async {
    if (_savedQuiz == null) return;
    final q = await DatabaseHelper().getQuizQuestions(_savedQuiz!.id!);
    setState(() => _questions = q);
  }

  Future<void> _saveQuiz() async {
    if (!_quizFormKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (_savedQuiz == null) {
        final quiz = QuizModel(
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          timeLimitMinutes: _timeLimit,
          isActive: _isActive,
          createdBy: widget.adminId,
          createdAt: DateTime.now().toIso8601String(),
        );
        final id = await DatabaseHelper().createQuiz(quiz);
        setState(() => _savedQuiz =
            QuizModel(id: id, title: quiz.title, description: quiz.description,
                timeLimitMinutes: quiz.timeLimitMinutes, isActive: quiz.isActive,
                createdBy: quiz.createdBy, createdAt: quiz.createdAt));
        _showSnack('Quiz created! Now add questions.');
        _tabController.animateTo(1);
      } else {
        final updated = _savedQuiz!.copyWith(
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          timeLimitMinutes: _timeLimit,
          isActive: _isActive,
        );
        await DatabaseHelper().updateQuiz(updated);
        setState(() => _savedQuiz = updated);
        _showSnack('Quiz updated!');
      }
    } finally {
      setState(() => _saving = false);
    }
  }

  void _showAddQuestionDialog({QuestionModel? existing}) {
    final qCtrl = TextEditingController(text: existing?.questionText);
    final aCtrl = TextEditingController(text: existing?.optionA);
    final bCtrl = TextEditingController(text: existing?.optionB);
    final cCtrl = TextEditingController(text: existing?.optionC);
    final dCtrl = TextEditingController(text: existing?.optionD);
    String correct = existing?.correctOption ?? 'A';
    int marks = existing?.marks ?? 1;
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
              left: 20, right: 20, top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(
                  child: Container(width: 40, height: 4,
                      decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2))),
                ),
                const SizedBox(height: 16),
                Text(existing == null ? 'Add Question' : 'Edit Question',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                  controller: qCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Question *'),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                ...['A', 'B', 'C', 'D'].asMap().entries.map((e) {
                  final ctrl = [aCtrl, bCtrl, cCtrl, dCtrl][e.key];
                  final letter = e.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextFormField(
                      controller: ctrl,
                      decoration: InputDecoration(
                        labelText: 'Option $letter *',
                        prefixIcon: Container(
                          margin: const EdgeInsets.all(10),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: correct == letter
                                ? AppTheme.success
                                : AppTheme.border,
                            shape: BoxShape.circle,
                          ),
                          child: Text(letter,
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.bold,
                                  color: correct == letter
                                      ? Colors.white
                                      : AppTheme.textSecondary)),
                        ),
                      ),
                      validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null,
                    ),
                  );
                }),
                const SizedBox(height: 4),
                const Text('Correct Answer:',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(children: ['A', 'B', 'C', 'D'].map((l) => Expanded(
                  child: GestureDetector(
                    onTap: () => setModal(() => correct = l),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: correct == l
                            ? AppTheme.success
                            : AppTheme.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: correct == l
                                ? AppTheme.success
                                : AppTheme.border),
                      ),
                      child: Center(
                        child: Text(l,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: correct == l
                                    ? Colors.white
                                    : AppTheme.textSecondary)),
                      ),
                    ),
                  ),
                )).toList()),
                const SizedBox(height: 16),
                Row(children: [
                  const Text('Marks: ',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 12),
                  ...[1, 2, 3, 5].map((m) => GestureDetector(
                    onTap: () => setModal(() => marks = m),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: marks == m
                            ? AppTheme.primary
                            : AppTheme.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: marks == m
                                ? AppTheme.primary
                                : AppTheme.border),
                      ),
                      child: Text('$m',
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: marks == m
                                  ? Colors.white
                                  : AppTheme.textSecondary)),
                    ),
                  )),
                ]),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final q = QuestionModel(
                        id: existing?.id,
                        quizId: _savedQuiz!.id!,
                        questionText: qCtrl.text.trim(),
                        optionA: aCtrl.text.trim(),
                        optionB: bCtrl.text.trim(),
                        optionC: cCtrl.text.trim(),
                        optionD: dCtrl.text.trim(),
                        correctOption: correct,
                        marks: marks,
                      );
                      if (existing == null) {
                        await DatabaseHelper().addQuestion(q);
                      } else {
                        await DatabaseHelper().updateQuestion(q);
                      }
                      await _loadQuestions();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(existing == null ? 'Add Question' : 'Save Changes'),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.quiz == null ? 'Create Quiz' : 'Edit Quiz'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: 'Quiz Details'), Tab(text: 'Questions')],
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.primary,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_quizDetailsTab(), _questionsTab()],
      ),
    );
  }

  Widget _quizDetailsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _quizFormKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextFormField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
                labelText: 'Quiz Title *', prefixIcon: Icon(Icons.title)),
            validator: (v) => v == null || v.isEmpty ? 'Title required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
                labelText: 'Description (optional)',
                prefixIcon: Icon(Icons.description_outlined)),
          ),
          const SizedBox(height: 24),
          Text('Time Limit: $_timeLimit minutes',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Slider(
            value: _timeLimit.toDouble(),
            min: 1, max: 60, divisions: 59,
            label: '$_timeLimit min',
            activeColor: AppTheme.primary,
            onChanged: (v) => setState(() => _timeLimit = v.toInt()),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('1 min', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            const Text('60 min', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          ]),
          const SizedBox(height: 20),
          SwitchListTile(
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
            title: const Text('Active (visible to students)',
                style: TextStyle(fontWeight: FontWeight.w600)),
            activeColor: AppTheme.success,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppTheme.border)),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _saveQuiz,
              icon: _saving
                  ? const SizedBox(height: 18, width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_outlined),
              label: Text(_savedQuiz == null ? 'Save & Continue' : 'Update Quiz'),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _questionsTab() {
    if (_savedQuiz == null) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.info_outline, size: 48, color: AppTheme.textSecondary),
          const SizedBox(height: 12),
          const Text('Save quiz details first',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextButton(
              onPressed: () => _tabController.animateTo(0),
              child: const Text('Go to Details tab')),
        ]),
      );
    }

    final totalMarks =
    _questions.fold<int>(0, (sum, q) => sum + q.marks);

    return Stack(
      children: [
        _questions.isEmpty
            ? Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.help_outline,
                  size: 64, color: AppTheme.textSecondary.withOpacity(0.4)),
              const SizedBox(height: 12),
              const Text('No questions yet',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              const Text('Tap + to add your first question',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ]))
            : ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: _questions.length + 1,
            itemBuilder: (_, i) {
              if (i == 0) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppTheme.primary.withOpacity(0.2))),
                  child: Row(children: [
                    const Icon(Icons.quiz, color: AppTheme.primary, size: 20),
                    const SizedBox(width: 10),
                    Text(
                        '${_questions.length} Questions • $totalMarks Total Marks',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primary)),
                  ]),
                );
              }
              final q = _questions[i - 1];
              return _questionCard(q, i);
            }),
        Positioned(
          bottom: 16, right: 16,
          child: FloatingActionButton.extended(
            heroTag: 'addQ',
            onPressed: () => _showAddQuestionDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Add Question'),
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _questionCard(QuestionModel q, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.12),
                  shape: BoxShape.circle),
              child: Center(
                child: Text('$index',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Text(q.questionText,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: AppTheme.warning.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6)),
              child: Text('${q.marks} mark${q.marks > 1 ? 's' : ''}',
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.warning,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 10),
          ...['A', 'B', 'C', 'D'].map((l) => Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: q.correctOption == l
                  ? AppTheme.success.withOpacity(0.1)
                  : AppTheme.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: q.correctOption == l
                    ? AppTheme.success
                    : AppTheme.border,
              ),
            ),
            child: Row(children: [
              Text(l,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: q.correctOption == l
                          ? AppTheme.success
                          : AppTheme.textSecondary)),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(q.getOption(l),
                      style: TextStyle(
                          fontSize: 13,
                          color: q.correctOption == l
                              ? AppTheme.success
                              : AppTheme.textPrimary))),
              if (q.correctOption == l)
                const Icon(Icons.check_circle, color: AppTheme.success, size: 16),
            ]),
          )),
          const Divider(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton.icon(
              onPressed: () => _showAddQuestionDialog(existing: q),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Edit'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () async {
                await DatabaseHelper().deleteQuestion(q.id!);
                _loadQuestions();
              },
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('Delete'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            ),
          ]),
        ]),
      ),
    );
  }
}