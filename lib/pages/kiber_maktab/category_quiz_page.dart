import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';

const _bg = Color(0xFFF6F4FF);
const _bgAccent = Color(0xFFFFF3EC);
const _ink = Color(0xFF1C1B33);
const _inkMuted = Color(0xFF6B6A85);
const _mintDeep = Color(0xFF14B37C);
const _roseDeep = Color(0xFFE24A7A);

class CategoryQuizPage extends StatefulWidget {
  final int categoryId;
  final String categoryName;
  final String deviceHash;
  final Color accent;
  final int? userId;
  final String? recoveryToken;

  const CategoryQuizPage({
    super.key,
    required this.categoryId,
    required this.categoryName,
    required this.deviceHash,
    required this.accent,
    this.userId,
    this.recoveryToken,
  });

  @override
  State<CategoryQuizPage> createState() => _CategoryQuizPageState();
}

class _CategoryQuizPageState extends State<CategoryQuizPage> {
  List<CategoryQuizDto> _quizzes = [];
  bool _isLoading = true;
  int _currentIndex = 0;
  String? _selected;
  bool _submitting = false;
  QuizAttemptResult? _result;
  String? _error;
  int _attempt = 0;

  // Collected answers keyed by quiz.id.
  final Map<int, String> _answers = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final quizzes = await ApiService.getCategoryQuizzes(widget.categoryId);
    if (!mounted) return;
    setState(() {
      _quizzes = quizzes;
      _isLoading = false;
    });
  }

  bool get _isLastQuestion => _currentIndex + 1 >= _quizzes.length;

  Future<void> _advance() async {
    if (_selected == null || _submitting) return;
    _answers[_quizzes[_currentIndex].id] = _selected!;

    if (_isLastQuestion) {
      await _submitAll();
    } else {
      setState(() {
        _currentIndex++;
        _selected = null;
      });
    }
  }

  Future<void> _submitAll() async {
    setState(() { _submitting = true; _error = null; });
    final items = _answers.entries
        .map((e) => QuizAnswerItem(quizId: e.key, selectedOption: e.value))
        .toList();
    final res = await ApiService.submitCategoryQuizAttempt(
      widget.categoryId, items,
      userId: widget.userId,
      recoveryToken: widget.recoveryToken,
      deviceHash: widget.deviceHash,
    );
    if (!mounted) return;
    if (res.data != null) {
      setState(() { _result = res.data; _submitting = false; });
    } else {
      setState(() {
        _error = res.error ?? 'Xatolik. Qayta urinib ko\'ring.';
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_error!)),
      );
    }
  }

  void _retry() {
    setState(() {
      _answers.clear();
      _result = null;
      _error = null;
      _currentIndex = 0;
      _selected = null;
      _attempt++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          widget.categoryName,
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 18.sp,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: _ink),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_bg, _bgAccent],
          ),
        ),
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: widget.accent))
            : _quizzes.isEmpty
                ? _empty()
                : _result != null
                    ? _buildResult()
                    : _quizBody(),
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Text(
        'Bu kategoriya uchun test topilmadi',
        style: TextStyle(color: _inkMuted, fontSize: 14.sp),
      ),
    );
  }

  Widget _quizBody() {
    final quiz = _quizzes[_currentIndex];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(18.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Savol ${_currentIndex + 1} / ${_quizzes.length}',
                  style: TextStyle(
                      color: _inkMuted, fontWeight: FontWeight.w700),
                ),
                Spacer(),
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: 10.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: widget.accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Text(
                    '${_answers.length} javoblandi',
                    style: TextStyle(
                        color: widget.accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.sp),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(14.r),
              child: LinearProgressIndicator(
                value: (_currentIndex + 1) / _quizzes.length,
                backgroundColor: Colors.white,
                valueColor: AlwaysStoppedAnimation<Color>(widget.accent),
                minHeight: 6,
              ),
            ),
            SizedBox(height: 20.h),
            Container(
              padding: EdgeInsets.all(18.r),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                quiz.questionUz,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                  height: 1.35.h,
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Expanded(
              child: ListView(
                key: ValueKey('quiz_${_currentIndex}_$_attempt'),
                children: [
                  _option('A', quiz.optionA),
                  _option('B', quiz.optionB),
                  _option('C', quiz.optionC),
                  _option('D', quiz.optionD),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.accent,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 15.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r)),
                  elevation: 0,
                ),
                onPressed: (_selected == null || _submitting) ? null : _advance,
                child: _submitting
                    ? SizedBox(
                        width: 20.w,
                        height: 20.h,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        _isLastQuestion ? 'Yakunlash' : 'Keyingi',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15.sp),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(String letter, String text) {
    final isSelected = _selected == letter;

    final Color border = isSelected ? widget.accent : Colors.transparent;
    final Color bg = isSelected ? widget.accent.withOpacity(0.1) : Colors.white;
    final Color labelColor = isSelected ? widget.accent : _ink;

    return GestureDetector(
      onTap: () => setState(() => _selected = letter),
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: border, width: 1.5.w),
        ),
        child: Row(
          children: [
            Container(
              width: 32.w,
              height: 32.h,
              decoration: BoxDecoration(
                color: labelColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Center(
                child: Text(
                  letter,
                  style: TextStyle(
                    color: labelColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: _ink,
                  fontSize: 14.5.sp,
                  fontWeight: FontWeight.w600,
                  height: 1.35.h,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded,
                  color: widget.accent, size: 20.sp),
          ],
        ),
      ),
    );
  }

  Widget _buildResult() {
    final r = _result!;
    final passed = r.passed;
    final color = passed ? _mintDeep : _roseDeep;
    final icon = passed ? Icons.emoji_events_rounded : Icons.replay_rounded;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(22.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110.w,
              height: 110.h,
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 56.sp),
            ),
            SizedBox(height: 20.h),
            Text(
              passed ? 'O\'tdingiz!' : 'Muvaffaqiyatsiz',
              style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w800,
                  color: _ink),
            ),
            SizedBox(height: 10.h),
            Text(
              '${r.correctCount} / ${r.totalCount} to\'g\'ri javob',
              style: TextStyle(color: _inkMuted, fontSize: 15.sp),
            ),
            SizedBox(height: 10.h),
            Container(
              padding:
                  EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(24.r),
              ),
              child: Text(
                'Ball: ${r.scorePct}%  |  Minimal: ${r.passThreshold}%',
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.sp),
              ),
            ),
            if (!passed) ...[
              SizedBox(height: 10.h),
              Text(
                r.attemptsLeft > 0
                    ? 'Qolgan urinishlar: ${r.attemptsLeft}'
                    : 'Urinishlar tugadi.',
                style: TextStyle(color: _inkMuted, fontSize: 13.sp),
              ),
            ],
            SizedBox(height: 32.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.accent,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 15.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r)),
                  elevation: 0,
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text('Yopish',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15.sp)),
              ),
            ),
            if (!passed && r.attemptsLeft > 0) ...[
              SizedBox(height: 12.h),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: widget.accent,
                    side: BorderSide(color: widget.accent),
                    padding: EdgeInsets.symmetric(vertical: 15.h),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r)),
                  ),
                  onPressed: _retry,
                  child: Text('Qayta urinish',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 15.sp)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
