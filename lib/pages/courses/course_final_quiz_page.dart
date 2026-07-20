import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/device_service.dart';

const _bg = Color(0xFFF6F4FF);
const _bgAccent = Color(0xFFFFF3EC);
const _ink = Color(0xFF1C1B33);
const _inkMuted = Color(0xFF6B6A85);
const _mint = Color(0xFFCFF4E0);
const _mintDeep = Color(0xFF14B37C);
const _rose = Color(0xFFFFD6E4);
const _roseDeep = Color(0xFFE24A7A);
const _lavenderDeep = Color(0xFF7C5CFF);

class CourseFinalQuizPage extends StatefulWidget {
  final int courseId;
  final String courseName;
  final int userId;
  final String recoveryToken;

  const CourseFinalQuizPage({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.userId,
    required this.recoveryToken,
  });

  @override
  State<CourseFinalQuizPage> createState() => _CourseFinalQuizPageState();
}

class _CourseFinalQuizPageState extends State<CourseFinalQuizPage> {
  bool _loading = true;
  bool _submitting = false;
  List<CourseFinalQuizDto> _quizzes = [];
  String? _loadError;
  final Map<int, String> _answers = {};
  final TextEditingController _nameCtrl = TextEditingController();
  int _step = 0;
  String _deviceHash = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _deviceHash = await DeviceService.getDeviceHash();
    try {
      final list = await ApiService.getCourseFinalQuizQuestions(
        widget.courseId,
        userId: widget.userId,
        recoveryToken: widget.recoveryToken,
        deviceHash: _deviceHash,
      );
      if (!mounted) return;
      setState(() {
        _quizzes = list;
        _loading = false;
        _loadError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = "Tarmoq xatosi. Qayta urinib ko'ring.";
      });
    }
  }

  Future<void> _submit() async {
    if (_answers.length < _quizzes.length) {
      _snack("Hamma savollarga javob bering", _roseDeep);
      return;
    }
    setState(() => _submitting = true);
    final answers = _answers.entries
        .map((e) => QuizAnswerItem(quizId: e.key, selectedOption: e.value))
        .toList();
    final result = await ApiService.submitCourseFinalQuizAttempt(
      widget.courseId,
      answers,
      userId: widget.userId,
      recoveryToken: widget.recoveryToken,
      deviceHash: _deviceHash,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result.data == null) {
      _snack(result.error ?? "Xatolik. Qayta urining.", _roseDeep);
      return;
    }
    _showResult(result.data!);
  }

  void _showResult(FinalQuizAttemptResult r) {
    final passed = r.base.passed;
    final score = r.base.scorePct;
    final correctCount = r.base.correctCount;
    final totalCount = r.base.totalCount;
    final passThreshold = r.base.passThreshold;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
        child: Padding(
          padding: EdgeInsets.all(22.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72.w,
                height: 72.h,
                decoration: BoxDecoration(
                  color: passed ? _mint : _rose,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  passed
                      ? Icons.emoji_events_rounded
                      : Icons.sentiment_dissatisfied_rounded,
                  color: passed ? _mintDeep : _roseDeep,
                  size: 38.sp,
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                passed ? "Tabriklaymiz!" : "Bu safar o'tmadi",
                style: TextStyle(
                  color: _ink,
                  fontSize: 19.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                "Natija: $score% ($correctCount/$totalCount)",
                style: TextStyle(color: _inkMuted, fontSize: 13.5.sp),
              ),
              SizedBox(height: 4.h),
              Text(
                "O'tish chegarasi: $passThreshold%",
                style: TextStyle(color: _inkMuted, fontSize: 12.sp),
              ),
              SizedBox(height: 18.h),
              if (passed && !r.certificateClaimable) ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.r),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7DEFF),
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.workspace_premium_rounded,
                          color: _lavenderDeep, size: 20.sp),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          "Sertifikatingizni olish uchun bosh sahifadagi «O'zlashtirish» bo'limiga o'ting.",
                          style: TextStyle(
                            color: _lavenderDeep,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
              ],
              if (r.certificateClaimable) ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.r),
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.workspace_premium_rounded,
                          color: _mintDeep, size: 20.sp),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          "Sertifikatingizni olish uchun bosh sahifadagi «O'zlashtirish» bo'limiga o'ting.",
                          style: TextStyle(
                            color: _mintDeep,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
              ],
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: _lavenderDeep,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                  child: Text("Yopish",
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14.sp)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String t, Color c) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t),
        backgroundColor: c,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          "Yakuniy test",
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 18.sp,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: _ink),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_bg, _bgAccent],
          ),
        ),
        child: _loading
            ? Center(child: CircularProgressIndicator(color: _lavenderDeep))
            : _loadError != null
                ? _errorView(_loadError!)
                : _quizzes.isEmpty
                    ? _empty()
                    : _body(),
      ),
    );
  }

  Widget _empty() => Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Text(
            "Bu kurs uchun yakuniy test hali qo'shilmagan.",
            textAlign: TextAlign.center,
            style: TextStyle(color: _inkMuted, fontSize: 14.sp),
          ),
        ),
      );

  Widget _errorView(String message) => Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline_rounded, color: _roseDeep, size: 40.sp),
              SizedBox(height: 12.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: _inkMuted, fontSize: 14.sp),
              ),
              SizedBox(height: 16.h),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _lavenderDeep,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r)),
                  elevation: 0,
                ),
                onPressed: () {
                  setState(() {
                    _loading = true;
                    _loadError = null;
                  });
                  _load();
                },
                child: Text("Qayta urinish",
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      );

  Widget _body() {
    final q = _quizzes[_step];
    final total = _quizzes.length;
    final answered = _answers.length;
    final progress = answered / total;
    final isLast = _step == total - 1;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 14.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(progress, answered, total),
            SizedBox(height: 16.h),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${_step + 1}. ${q.questionUz}",
                      style: TextStyle(
                        color: _ink,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                    SizedBox(height: 14.h),
                    ..._optionTile(q, 'A'),
                    ..._optionTile(q, 'B'),
                    ..._optionTile(q, 'C'),
                    ..._optionTile(q, 'D'),
                    if (isLast) ...[
                      SizedBox(height: 16.h),
                      Text(
                        "Sertifikatga yoziladigan to'liq ism (ixtiyoriy)",
                        style: TextStyle(
                          color: _inkMuted,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      TextField(
                        controller: _nameCtrl,
                        style: TextStyle(
                          color: _ink,
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          hintText: "Masalan: Asilbek Nuriddinov",
                          hintStyle: TextStyle(
                              color: _inkMuted, fontSize: 13.sp),
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 14.w, vertical: 12.h),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.r),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _ink,
                        side: BorderSide(color: _inkMuted.withOpacity(0.3)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r)),
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                      ),
                      onPressed: () => setState(() => _step--),
                      child: Text("Oldingi",
                          style: TextStyle(
                              fontSize: 14.sp, fontWeight: FontWeight.w700)),
                    ),
                  ),
                if (_step > 0) SizedBox(width: 10.w),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _lavenderDeep,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r)),
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      elevation: 0,
                    ),
                    onPressed: _submitting
                        ? null
                        : () {
                            if (isLast) {
                              _submit();
                            } else {
                              setState(() => _step++);
                            }
                          },
                    child: _submitting
                        ? SizedBox(
                            height: 18.h,
                            width: 18.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            isLast ? "Yakunlash" : "Keyingi",
                            style: TextStyle(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(double progress, int answered, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.courseName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _ink,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding:
                  EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Text(
                "$answered/$total",
                style: TextStyle(
                  color: _lavenderDeep,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(20.r),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.white,
            valueColor: const AlwaysStoppedAnimation<Color>(_lavenderDeep),
            minHeight: 7,
          ),
        ),
      ],
    );
  }

  List<Widget> _optionTile(CourseFinalQuizDto q, String letter) {
    final selected = _answers[q.id] == letter;
    return [
      GestureDetector(
        onTap: () => setState(() => _answers[q.id] = letter),
        child: Container(
          margin: EdgeInsets.only(bottom: 10.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: selected ? _lavenderDeep : Colors.white,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: selected ? _lavenderDeep : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: _ink.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 32.w,
                height: 32.h,
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white
                      : _lavenderDeep.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      color: selected ? Colors.white : _lavenderDeep,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.sp,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  q.optionText(letter),
                  style: TextStyle(
                    color: selected ? Colors.white : _ink,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
