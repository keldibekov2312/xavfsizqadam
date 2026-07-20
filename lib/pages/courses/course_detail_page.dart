import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/device_service.dart';
import '../../services/progress_notifier.dart';
import '../kiber_maktab/category_quiz_page.dart';
import '../kiber_maktab/section_detail_page.dart';
import 'course_final_quiz_page.dart';

const _bg = Color(0xFFF6F4FF);
const _bgAccent = Color(0xFFFFF3EC);
const _ink = Color(0xFF1C1B33);
const _inkMuted = Color(0xFF6B6A85);
const _lavender = Color(0xFFE7DEFF);
const _lavenderDeep = Color(0xFF7C5CFF);
const _peach = Color(0xFFFFD9C2);
const _peachDeep = Color(0xFFFF7A45);
const _mint = Color(0xFFCFF4E0);
const _mintDeep = Color(0xFF14B37C);
const _sky = Color(0xFFD5EAFF);
const _skyDeep = Color(0xFF2E7BFF);
const _rose = Color(0xFFFFD6E4);
const _roseDeep = Color(0xFFE24A7A);
const _amber = Color(0xFFFFEFC2);
const _amberDeep = Color(0xFFE59400);

class CourseDetailPage extends StatefulWidget {
  final CoursePublicDto course;
  final int? userId;
  final String? recoveryToken;

  const CourseDetailPage({
    super.key,
    required this.course,
    this.userId,
    this.recoveryToken,
  });

  @override
  State<CourseDetailPage> createState() => _CourseDetailPageState();
}

class _CourseDetailPageState extends State<CourseDetailPage> {
  static const _palette = [
    [_lavender, _lavenderDeep],
    [_peach, _peachDeep],
    [_mint, _mintDeep],
    [_sky, _skyDeep],
    [_rose, _roseDeep],
    [_amber, _amberDeep],
  ];

  List<CategoryDto> _categories = [];
  final Map<int, List<SectionListItemDto>> _sections = {};
  final Map<int, CategoryProgressDto> _catProgress = {};
  final Map<int, CategoryProgressSnapshotDto> _snapshotCatMap = {};
  CourseProgressSnapshotDto? _snapshot;
  bool _snapshotLoadFailed = false;
  final Set<int> _expanded = {};
  bool _isLoading = true;
  String _deviceHash = '';

  @override
  void initState() {
    super.initState();
    _loadData();
    ProgressNotifier.instance.addListener(_onProgressEvent);
  }

  @override
  void dispose() {
    ProgressNotifier.instance.removeListener(_onProgressEvent);
    super.dispose();
  }

  void _onProgressEvent() {
    if (_deviceHash.isNotEmpty) _silentRefresh();
  }

  Future<void> _loadData() async {
    _deviceHash = await DeviceService.getDeviceHash();

    final categories =
        await ApiService.getCourseCategories(widget.course.id, _deviceHash);

    final Map<int, List<SectionListItemDto>> sectionMap = {};
    for (final cat in categories) {
      sectionMap[cat.id] = await ApiService.getSections(cat.id, _deviceHash);
    }
    final results = await Future.wait([
      ApiService.getOverallProgress(
        _deviceHash,
        userId: widget.userId,
        recoveryToken: widget.recoveryToken,
      ),
      ApiService.getCourseProgressSnapshot(
        widget.course.id,
        userId: widget.userId,
        recoveryToken: widget.recoveryToken,
        deviceHash: _deviceHash,
      ),
    ]);
    final overall = results[0] as OverallProgressResponse?;
    final snapshot = results[1] as CourseProgressSnapshotDto?;

    if (mounted) {
      setState(() {
        _categories = categories;
        _sections.addAll(sectionMap);
        _applyOverall(overall);
        _applySnapshot(snapshot);
        _snapshotLoadFailed = snapshot == null;
        _isLoading = false;
      });
    }
  }

  Future<void> _silentRefresh() async {
    final cats =
        await ApiService.getCourseCategories(widget.course.id, _deviceHash);
    if (!mounted) return;
    final Map<int, List<SectionListItemDto>> sectionMap = {};
    for (final cat in cats) {
      sectionMap[cat.id] = await ApiService.getSections(cat.id, _deviceHash);
    }
    final results = await Future.wait([
      ApiService.getOverallProgress(
        _deviceHash,
        userId: widget.userId,
        recoveryToken: widget.recoveryToken,
      ),
      ApiService.getCourseProgressSnapshot(
        widget.course.id,
        userId: widget.userId,
        recoveryToken: widget.recoveryToken,
        deviceHash: _deviceHash,
      ),
    ]);
    if (!mounted) return;
    final overall = results[0] as OverallProgressResponse?;
    final snapshot = results[1] as CourseProgressSnapshotDto?;
    setState(() {
      _categories = cats;
      _sections
        ..clear()
        ..addAll(sectionMap);
      _applyOverall(overall);
      _applySnapshot(snapshot);
      _snapshotLoadFailed = snapshot == null;
    });
  }

  void _applyOverall(OverallProgressResponse? overall) {
    _catProgress.clear();
    if (overall == null) return;
    for (final cp in overall.categories) {
      _catProgress[cp.categoryId] = cp;
    }
  }

  void _applySnapshot(CourseProgressSnapshotDto? snapshot) {
    _snapshotCatMap.clear();
    _snapshot = snapshot;
    if (snapshot == null) return;
    for (final c in snapshot.categories) {
      _snapshotCatMap[c.categoryId] = c;
    }
  }

  Future<void> _refreshSections() async {
    for (final cat in _categories) {
      final updated = await ApiService.getSections(cat.id, _deviceHash);
      if (mounted) setState(() => _sections[cat.id] = updated);
    }
    final results = await Future.wait([
      ApiService.getOverallProgress(_deviceHash),
      ApiService.getCourseProgressSnapshot(
        widget.course.id,
        userId: widget.userId,
        recoveryToken: widget.recoveryToken,
        deviceHash: _deviceHash,
      ),
    ]);
    if (mounted) {
      setState(() {
        _applyOverall(results[0] as OverallProgressResponse?);
        _applySnapshot(results[1] as CourseProgressSnapshotDto?);
      });
    }
  }

  void _openSection(SectionListItemDto section) async {
    if (section.isBlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Bu dars hali bloklangan. Avvalgi testdan o'ting."),
          backgroundColor: _amberDeep,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SectionDetailPage(
          sectionId: section.id,
          deviceHash: _deviceHash,
          userId: widget.userId,
          recoveryToken: widget.recoveryToken,
        ),
      ),
    );
    _refreshSections();
  }

  Future<bool> _showAttemptsWarning(String title, int attemptsLeft) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.r)),
            title: Text(title,
                style: TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 17.sp)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sizda bugun $attemptsLeft ta urinish qoldi.',
                  style: TextStyle(color: _ink, fontSize: 14.sp, height: 1.4),
                ),
                SizedBox(height: 6.h),
                Text(
                  'Urinishlar har kuni yangilanadi.',
                  style: TextStyle(color: _inkMuted, fontSize: 12.5.sp),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text('Bekor qilish',
                    style: TextStyle(color: _inkMuted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _lavenderDeep,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                  elevation: 0,
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text('Boshlash',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _openFinalQuiz() {
    final uid = widget.userId;
    final token = widget.recoveryToken;
    if (uid == null || token == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CourseFinalQuizPage(
          courseId: widget.course.id,
          courseName: widget.course.nameUz,
          userId: uid,
          recoveryToken: token,
        ),
      ),
    ).then((_) => _silentRefresh());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          widget.course.nameUz,
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 18.sp,
            letterSpacing: -0.3,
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
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: _lavenderDeep))
            : _categories.isEmpty
                ? _emptyState()
                : RefreshIndicator(
                    onRefresh: _loadData,
                    color: _lavenderDeep,
                    child: ListView.builder(
                      padding:
                          EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                      itemCount: _categories.length + 1,
                      itemBuilder: (_, i) => i < _categories.length
                          ? _buildCategory(_categories[i], i)
                          : _buildFinalQuizTile(),
                    ),
                  ),
      ),
    );
  }

  Widget _emptyState() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80.w,
              height: 80.h,
              decoration: BoxDecoration(
                color: _lavender,
                borderRadius: BorderRadius.circular(24.r),
              ),
              child: Icon(Icons.school_outlined,
                  color: _lavenderDeep, size: 38.sp),
            ),
            SizedBox(height: 14.h),
            Text(
              "Bu kursda kategoriyalar yo'q",
              style: TextStyle(color: _inkMuted, fontSize: 15.sp),
            ),
          ],
        ),
      );

  Widget _buildCategory(CategoryDto cat, int index) {
    final sections = _sections[cat.id] ?? [];
    final snapCat = _snapshotCatMap[cat.id];

    // Progress hisob: faqat testli darslar hisobga olinadi.
    // Snapshot mavjud bo'lsa — snapshot ma'lumotlaridan to'liq foydalanamiz.
    final int completed;
    final int totalForProgress;
    if (snapCat != null) {
      final quizSections = snapCat.sections.where((s) => s.hasQuiz).toList();
      completed = quizSections.where((s) => s.passed).length;
      totalForProgress = quizSections.length;
    } else {
      completed = sections.where((s) => s.isCompleted).length;
      totalForProgress = sections.length;
    }
    final palette = _palette[index % _palette.length];
    final bgColor = palette[0];
    final accent = palette[1];
    final progress = totalForProgress == 0 ? 0.0 : completed / totalForProgress;
    final isExpanded = _expanded.contains(cat.id);
    final isLocked = !cat.isUnlocked;
    final progressColor = progress >= 0.7 ? _mintDeep : _roseDeep;

    return Opacity(
      opacity: isLocked ? 0.6 : 1.0,
      child: Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24.r),
              onTap: isLocked
                  ? () => ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text(
                              "Avvalgi kategoriyani to'liq bajaring"),
                          backgroundColor: _amberDeep,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r)),
                        ),
                      )
                  : () => setState(() {
                        if (isExpanded) {
                          _expanded.remove(cat.id);
                        } else {
                          _expanded.add(cat.id);
                        }
                      }),
              child: Container(
                padding: EdgeInsets.all(18.r),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(24.r),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44.w,
                          height: 44.h,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child: Center(
                            child: isLocked
                                ? Icon(Icons.lock_rounded,
                                    color: accent, size: 20.sp)
                                : Text(
                                    '${index + 1}',
                                    style: TextStyle(
                                      color: accent,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 17.sp,
                                    ),
                                  ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Text(
                            cat.nameUz,
                            style: TextStyle(
                              color: _ink,
                              fontSize: 16.5.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 5.h),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          child: Text(
                            '$completed/$totalForProgress',
                            style: TextStyle(
                              color: progressColor,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        if (!isLocked)
                          AnimatedRotation(
                            turns: isExpanded ? 0.5 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: Icon(Icons.expand_more_rounded,
                                color: accent, size: 22.sp),
                          ),
                      ],
                    ),
                    if (sections.isNotEmpty) ...[
                      SizedBox(height: 14.h),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20.r),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: Colors.white,
                          valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                          minHeight: 7,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            child: isExpanded && !isLocked
                ? Padding(
                    padding: EdgeInsets.only(top: 10.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...sections.asMap().entries.map(
                            (e) => _buildSectionItem(e.value, accent)),
                        _buildCategoryQuizTile(cat, accent),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          SizedBox(height: 10.h),
        ],
      ),
    ));
  }

  Widget _buildFinalQuizTile() {
    // Agar snapshot yuklanmagan bo'lsa (tarmoq xatosi) — quiz borligini bilmaymiz.
    // _snapshotLoadFailed flag orqali "Tez kunda" dan ajratamiz.
    if (_snapshotLoadFailed) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Opacity(
          opacity: 0.5,
          child: GestureDetector(
            onTap: () => _silentRefresh(),
            child: Container(
              padding: EdgeInsets.all(18.r),
              decoration: BoxDecoration(
                color: _lavender,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(
                  color: _lavenderDeep.withOpacity(0.2),
                  width: 1.5.w,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44.w,
                    height: 44.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Center(
                      child: Icon(Icons.refresh_rounded,
                          color: _inkMuted, size: 22.sp),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Yakuniy test',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 16.5.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          "Ma'lumot yuklanmadi. Yangilash uchun bosing.",
                          style: TextStyle(color: _inkMuted, fontSize: 12.sp),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.refresh_rounded, color: _inkMuted, size: 16.sp),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // hasQuiz = false bo'lsa ham tile ko'rsatiladi — lekin "Tez kunda" holati bilan.
    final hasQuiz = _snapshot?.finalQuiz.hasQuiz ?? false;

    // Snapshot mavjud bo'lsa backend mantig'ini ishlatamiz (QuizAttemptsTable),
    // aks holda eski overall progress orqali fallback.
    final allPassed = _snapshot != null
        ? _snapshot!.finalQuiz.unlocked
        : (_categories.isNotEmpty &&
            _categories.every(
              (cat) =>
                  (_catProgress[cat.id]?.categoryTestProgress ?? 0.0) >= 70,
            ));

    final finalAttemptsLeft = _snapshot?.finalQuiz.attemptsLeft ?? 3;
    final finalPassed = _snapshot?.finalQuiz.passed ?? false;

    // Foydalanuvchi ro'yxatdan o'tmagan (guest) — test topshirish uchun ro'yxatdan o'tish kerak
    final needsRegistration = widget.userId == null || widget.recoveryToken == null;

    // Tile bosilganda nima bo'lishi
    void onTap() {
      if (!hasQuiz) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Yakuniy test savollari hali qo'shilmagan"),
            backgroundColor: _inkMuted,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
          ),
        );
        return;
      }
      if (!allPassed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Barcha kategoriya testlarini 70%+ bajaring"),
            backgroundColor: _amberDeep,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
          ),
        );
        return;
      }
      if (needsRegistration) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Yakuniy testni topshirish uchun ro'yxatdan o'ting"),
            backgroundColor: _lavenderDeep,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
          ),
        );
        return;
      }
      if (finalAttemptsLeft == 0 && !finalPassed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Bugungi urinishlar tugadi. Ertaga qayta urinib ko'ring."),
            backgroundColor: _roseDeep,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
          ),
        );
        return;
      }
      _showAttemptsWarning('Yakuniy test', finalAttemptsLeft).then((confirmed) {
        if (confirmed) _openFinalQuiz();
      });
    }

    // Holat: savol yo'q → greyed out; bor lekin yopiq → lock; ochiq → normal
    final bool tileActive = hasQuiz && allPassed && !needsRegistration;
    final double opacity = hasQuiz ? (allPassed ? 1.0 : 0.55) : 0.45;

    String subtitle;
    IconData trailingIcon;
    if (!hasQuiz) {
      subtitle = "Tez kunda qo'shiladi";
      trailingIcon = Icons.hourglass_empty_rounded;
    } else if (!allPassed) {
      subtitle = "Barcha kategoriyalarni 70%+ bajaring";
      trailingIcon = Icons.lock_outline_rounded;
    } else if (needsRegistration) {
      subtitle = "Topshirish uchun ro'yxatdan o'ting";
      trailingIcon = Icons.person_add_alt_1_rounded;
    } else {
      subtitle = "Testni boshlash uchun bosing";
      trailingIcon = Icons.arrow_forward_ios_rounded;
    }

    IconData leadingIcon;
    Color leadingColor;
    if (finalPassed) {
      leadingIcon = Icons.verified_rounded;
      leadingColor = _mintDeep;
    } else if (tileActive) {
      leadingIcon = Icons.assignment_turned_in_rounded;
      leadingColor = _lavenderDeep;
    } else {
      leadingIcon = Icons.lock_rounded;
      leadingColor = _inkMuted;
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Opacity(
        opacity: opacity,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.all(18.r),
            decoration: BoxDecoration(
              color: _lavender,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: _lavenderDeep.withOpacity(tileActive ? 0.45 : 0.2),
                width: 1.5.w,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44.w,
                  height: 44.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Center(
                    child: Icon(leadingIcon, color: leadingColor, size: 22.sp),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Yakuniy test',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 16.5.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        subtitle,
                        style: TextStyle(color: _inkMuted, fontSize: 12.sp),
                      ),
                    ],
                  ),
                ),
                Icon(
                  trailingIcon,
                  color: tileActive ? _lavenderDeep : _inkMuted,
                  size: 16.sp,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryQuizTile(CategoryDto cat, Color accent) {
    // Snapshot mavjud bo'lsa QuizAttemptsTable dan kelgan eng yaxshi ball,
    // aks holda eski CategoryQuizResultsTable dan kelgan foiz (fallback).
    final testPct = _snapshotCatMap[cat.id]?.categoryQuiz.aggregateScore.toDouble()
        ?? _catProgress[cat.id]?.categoryTestProgress
        ?? 0.0;
    final quizColor = testPct >= 70 ? _mintDeep : _roseDeep;
    final catAttemptsLeft = _snapshotCatMap[cat.id]?.categoryQuiz.attemptsLeft ?? 3;
    final catPassed = (_snapshotCatMap[cat.id]?.categoryQuiz.aggregateScore ?? 0) >= 70;

    return GestureDetector(
      onTap: () async {
        if (catAttemptsLeft == 0 && !catPassed) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("Bugungi urinishlar tugadi. Ertaga qayta urinib ko'ring."),
              backgroundColor: _roseDeep,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r)),
            ),
          );
          return;
        }
        final confirmed = await _showAttemptsWarning(cat.nameUz, catAttemptsLeft);
        if (!confirmed) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CategoryQuizPage(
              categoryId: cat.id,
              categoryName: cat.nameUz,
              deviceHash: _deviceHash,
              accent: accent,
              userId: widget.userId,
              recoveryToken: widget.recoveryToken,
            ),
          ),
        );
        _refreshSections();
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 8.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: accent.withOpacity(0.3), width: 1.3.w),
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
              width: 40.w,
              height: 40.h,
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(Icons.quiz_rounded, color: accent, size: 20.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                'Kategoriya testi',
                style: TextStyle(
                  fontSize: 14.5.sp,
                  color: _ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: quizColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Text(
                '${testPct.toStringAsFixed(0)}%',
                style: TextStyle(
                  color: quizColor,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Icon(Icons.arrow_forward_ios_rounded, color: accent, size: 14.sp),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionItem(SectionListItemDto section, Color accent) {
    final isLocked = section.isBlocked;
    SectionQuizStatusDto? snapSec;
    for (final snapCat in _snapshotCatMap.values) {
      for (final s in snapCat.sections) {
        if (s.sectionId == section.id) { snapSec = s; break; }
      }
      if (snapSec != null) break;
    }
    final isDone = section.isCompleted || (snapSec?.passed ?? false);

    final Color iconBg;
    final Color iconColor;
    final IconData statusIcon;
    final double opacity;

    if (isDone) {
      iconBg = _mint;
      iconColor = _mintDeep;
      statusIcon = Icons.check_circle_rounded;
      opacity = 1.0;
    } else if (!isLocked) {
      iconBg = accent.withOpacity(0.12);
      iconColor = accent;
      statusIcon = Icons.play_circle_filled_rounded;
      opacity = 1.0;
    } else {
      iconBg = _bg;
      iconColor = _inkMuted;
      statusIcon = Icons.lock_rounded;
      opacity = 0.6;
    }

    return GestureDetector(
      onTap: () => _openSection(section),
      child: Opacity(
        opacity: opacity,
        child: Container(
          margin: EdgeInsets.only(bottom: 8.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.r),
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
                width: 40.w,
                height: 40.h,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(statusIcon, color: iconColor, size: 20.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  section.titleUz,
                  style: TextStyle(
                    fontSize: 14.5.sp,
                    color: isDone ? _inkMuted : _ink,
                    fontWeight:
                        !isLocked && !isDone ? FontWeight.w700 : FontWeight.w600,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    decorationColor: _inkMuted,
                  ),
                ),
              ),
              if (!isLocked && !isDone)
                Icon(Icons.arrow_forward_ios_rounded,
                    color: accent, size: 14.sp),
            ],
          ),
        ),
      ),
    );
  }
}
