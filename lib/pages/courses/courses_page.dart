import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/device_service.dart';
import '../../services/progress_notifier.dart';
import 'course_detail_page.dart';

// ── Pastel palette (Kiber Maktab bilan bir xil) ──────────────────────────────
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

class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  List<CoursePublicDto> _courses = [];
  bool _isLoading = true;
  int? _userId;
  String? _recoveryToken;

  static const _palette = [
    [_lavender, _lavenderDeep],
    [_peach, _peachDeep],
    [_mint, _mintDeep],
    [_sky, _skyDeep],
    [_rose, _roseDeep],
    [_amber, _amberDeep],
  ];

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

  void _onProgressEvent() => _loadData();

  Future<void> _loadData() async {
    _userId = await DeviceService.getUserId();
    _recoveryToken = await DeviceService.getRecoveryCode();

    final deviceHash = await DeviceService.getDeviceHash();
    List<CoursePublicDto> list;
    if (_userId != null && _recoveryToken != null) {
      list = await ApiService.getUserCourses(_userId!, _recoveryToken!);
      if (list.isEmpty) {
        list = await ApiService.getDeviceCourses(deviceHash);
      }
    } else {
      list = await ApiService.getDeviceCourses(deviceHash);
    }

    if (!mounted) return;
    setState(() {
      _courses = list;
      _isLoading = false;
    });
  }

  void _openCourse(CoursePublicDto c) {
    if (!c.isUnlocked) {
      _snack(
        "Bu kurs hali ochilmagan. Avvalgi kurs yakuniy testidan 70%+ oling.",
        _amberDeep,
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailPage(
          course: c,
          userId: _userId,
          recoveryToken: _recoveryToken,
        ),
      ),
    ).then((_) => _loadData());
  }

  void _snack(String text, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: color,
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
          'Kurslar',
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 20.sp,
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
            ? Center(
                child: CircularProgressIndicator(color: _lavenderDeep),
              )
            : _courses.isEmpty
                ? _empty()
                : RefreshIndicator(
                    onRefresh: _loadData,
                    color: _lavenderDeep,
                    child: ListView.builder(
                      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                      itemCount: _courses.length,
                      itemBuilder: (_, i) => _courseCard(_courses[i], i),
                    ),
                  ),
      ),
    );
  }

  Widget _empty() => Center(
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
              child:
                  Icon(Icons.menu_book_rounded, color: _lavenderDeep, size: 38.sp),
            ),
            SizedBox(height: 14.h),
            Text("Kurslar hali qo'shilmagan",
                style: TextStyle(color: _inkMuted, fontSize: 15.sp)),
          ],
        ),
      );

  Widget _courseCard(CoursePublicDto c, int i) {
    final palette = _palette[i % _palette.length];
    final bgColor = palette[0];
    final accent = palette[1];
    final locked = !c.isUnlocked;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Opacity(
        opacity: locked ? 0.72 : 1.0,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24.r),
            onTap: () => _openCourse(c),
            child: Container(
              padding: EdgeInsets.all(18.r),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(24.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48.w,
                        height: 48.h,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Center(
                          child: Icon(
                            locked
                                ? Icons.lock_rounded
                                : c.isCompleted
                                    ? Icons.verified_rounded
                                    : Icons.play_circle_filled_rounded,
                            color: accent,
                            size: 24.sp,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.nameUz,
                              style: TextStyle(
                                color: _ink,
                                fontSize: 16.5.sp,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            _chip('${c.durationHours} soat', accent),
                          ],
                        ),
                      ),
                      if (c.hasCertificate)
                        Icon(Icons.workspace_premium_rounded,
                            color: accent, size: 22.sp),
                    ],
                  ),
                  if (c.descriptionUz != null &&
                      c.descriptionUz!.isNotEmpty) ...[
                    SizedBox(height: 12.h),
                    Text(
                      c.descriptionUz!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _inkMuted,
                        fontSize: 13.sp,
                        height: 1.35,
                      ),
                    ),
                  ],
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 10.w, vertical: 5.h),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        child: Text(
                          '${c.totalCategories} kategoriya',
                          style: TextStyle(
                            color: accent,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (c.isCompleted)
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 5.h),
                          decoration: BoxDecoration(
                            color: _mint,
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          child: Text(
                            '${c.finalScore}%',
                            style: TextStyle(
                              color: _mintDeep,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      else
                        Text(
                          locked ? 'Yopiq' : 'Yakuniy test',
                          style: TextStyle(
                            color: accent,
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      SizedBox(width: 6.w),
                      Icon(Icons.arrow_forward_ios_rounded,
                          color: accent, size: 13.sp),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String text, Color accent) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: accent,
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
