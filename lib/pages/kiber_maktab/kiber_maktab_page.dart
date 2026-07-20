import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/device_service.dart';
import '../../services/progress_notifier.dart';
import '../certificates/certificate_detail_page.dart';
import '../certificates/certificate_registration_page.dart';
import '../certificates/certificates_page.dart';
import '../courses/course_detail_page.dart';
import '../courses/course_final_quiz_page.dart';

// ── Pastel palette ────────────────────────────────────────────────────────────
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

class KiberMaktabPage extends StatefulWidget {
  const KiberMaktabPage({super.key});

  @override
  State<KiberMaktabPage> createState() => _KiberMaktabPageState();
}

class _KiberMaktabPageState extends State<KiberMaktabPage>
    with WidgetsBindingObserver {
  static const _palette = [
    [_lavender, _lavenderDeep],
    [_peach, _peachDeep],
    [_mint, _mintDeep],
    [_sky, _skyDeep],
    [_rose, _roseDeep],
    [_amber, _amberDeep],
  ];

  List<CoursePublicDto> _courses = [];
  bool _isLoading = true;
  String _deviceHash = '';
  int? _userId;
  String? _recoveryToken;
  Timer? _refreshTimer;
  final Set<int> _claimingCourseIds = {};

  static const _refreshInterval = Duration(seconds: 45);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ProgressNotifier.instance.addListener(_onProgressEvent);
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ProgressNotifier.instance.removeListener(_onProgressEvent);
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _onProgressEvent() {
    if (_deviceHash.isNotEmpty) _silentRefresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startTimer();
    } else if (state == AppLifecycleState.paused) {
      _refreshTimer?.cancel();
    }
  }

  void _startTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) => _silentRefresh());
  }

  Future<void> _silentRefresh() async {
    final courses = await _fetchCourses();
    if (!mounted) return;
    setState(() => _courses = courses);
  }

  Future<List<CoursePublicDto>> _fetchCourses() async {
    if (_userId != null && _recoveryToken != null) {
      final list = await ApiService.getUserCourses(_userId!, _recoveryToken!);
      if (list.isNotEmpty) return list;
    }
    return ApiService.getDeviceCourses(_deviceHash);
  }

  Future<void> _loadData() async {
    _deviceHash = await DeviceService.getDeviceHash();
    _userId = await DeviceService.getUserId();
    _recoveryToken = await DeviceService.getRecoveryCode();

    if (_userId == null) {
      await _autoRegister();
    }

    final courses = await _fetchCourses();

    if (mounted) {
      setState(() {
        _courses = courses;
        _isLoading = false;
      });
      _startTimer();
    }
  }

  Future<void> _autoRegister() async {
    final response = await ApiService.registerUser(_deviceHash);
    if (response != null && mounted) {
      _userId = await DeviceService.getUserId();
      _recoveryToken = await DeviceService.getRecoveryCode();
      _showRecoveryCodeDialog(response.recoveryCode);
    }
  }

  void _showRecoveryCodeDialog(String recoveryCode) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
        title: Text(
          'Tiklash kodi',
          style: TextStyle(
              color: _ink, fontWeight: FontWeight.w800, fontSize: 20.sp),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Bu kodni yozib qo\'ying!\nBoshqa qurilmada progressni tiklash uchun kerak bo\'ladi.',
              style: TextStyle(color: _inkMuted, fontSize: 13.5.sp, height: 1.4.h),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 18.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 12.w),
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: SelectableText(
                recoveryCode,
                style: TextStyle(
                  color: _mintDeep,
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: 10.h),
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: recoveryCode));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Kod nusxalandi!'),
                    backgroundColor: _mintDeep,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              icon: Icon(Icons.copy_rounded, color: _inkMuted, size: 17.sp),
              label: Text('Nusxalash',
                  style: TextStyle(color: _inkMuted)),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _lavenderDeep,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r)),
                padding: EdgeInsets.symmetric(vertical: 14.h),
                elevation: 0,
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Yozib oldim',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 15.sp)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          'Kiber Maktab',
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
        actions: [
          IconButton(
            tooltip: 'Sertifikatlarim',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CertificatesPage()),
            ),
            icon: Icon(Icons.workspace_premium_rounded,
                color: _lavenderDeep, size: 22.sp),
          ),
        ],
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
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: _lavenderDeep),
                    SizedBox(height: 14.h),
                    Text('Yuklanmoqda...',
                        style:
                            TextStyle(color: _inkMuted, fontSize: 13.sp)),
                  ],
                ),
              )
            : _courses.isEmpty
                ? _emptyState()
                : RefreshIndicator(
                    onRefresh: _loadData,
                    color: _lavenderDeep,
                    child: GridView.builder(
                      padding:
                          EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12.w,
                        mainAxisSpacing: 12.h,
                        childAspectRatio: 1.05,
                      ),
                      itemCount: _courses.length,
                      itemBuilder: (_, i) => _buildCourseCard(_courses[i], i),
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
            Text("Kurslar hali qo'shilmagan",
                style: TextStyle(color: _inkMuted, fontSize: 15.sp)),
          ],
        ),
      );

  Widget _buildCourseCard(CoursePublicDto c, int i) {
    final palette = _palette[i % _palette.length];
    final bgColor = palette[0];
    final accent = palette[1];

    return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22.r),
          onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CourseDetailPage(
                        course: c,
                        userId: _userId,
                        recoveryToken: _recoveryToken,
                      ),
                    ),
                  ).then((_) => _silentRefresh()),
          child: Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(22.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44.r,
                  height: 44.r,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Center(
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 18.sp,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  c.nameUz,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    height: 1.2,
                  ),
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Text(
                      '${c.totalCategories} kategoriya',
                      style: TextStyle(
                        color: accent,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (c.isCompleted) ...[
                      const Spacer(),
                      Icon(Icons.verified_rounded,
                          color: _mintDeep, size: 14.sp),
                    ],
                  ],
                ),
                if (c.isCompleted) ...[
                  SizedBox(height: 8.h),
                  _certButton(c, accent),
                ],
              ],
            ),
          ),
        ),
    );
  }

  Widget _certButton(CoursePublicDto c, Color accent) {
    final claiming = _claimingCourseIds.contains(c.id);
    if (c.hasCertificate) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: _mintDeep,
            side: const BorderSide(color: _mintDeep),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
            padding: EdgeInsets.symmetric(vertical: 8.h),
          ),
          icon: Icon(Icons.workspace_premium_rounded, size: 15.sp),
          label: Text("Ko'rish", style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800)),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CertificatesPage()),
          ),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
          padding: EdgeInsets.symmetric(vertical: 8.h),
          elevation: 0,
        ),
        icon: claiming
            ? SizedBox(
                width: 14.w,
                height: 14.h,
                child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Icon(Icons.workspace_premium_rounded, size: 15.sp),
        label: Text(
          claiming ? "..." : "Sertifikat",
          style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800),
        ),
        onPressed: claiming ? null : () => _claimFlow(c),
      ),
    );
  }

  Future<void> _claimFlow(CoursePublicDto c) async {
    setState(() => _claimingCourseIds.add(c.id));
    final deviceHash = _userId == null ? await DeviceService.getDeviceHash() : null;
    final snapshot = await ApiService.getCourseProgressSnapshot(
      c.id,
      userId: _userId,
      recoveryToken: _recoveryToken,
      deviceHash: deviceHash,
    );
    if (!mounted) return;
    setState(() => _claimingCourseIds.remove(c.id));

    if (snapshot == null) {
      _snack("Kurs ma'lumotlarini yuklab bo'lmadi", _roseDeep);
      return;
    }
    if (snapshot.hasCertificate) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const CertificatesPage()));
      return;
    }
    if (!snapshot.hasProfile) {
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => CertificateRegistrationPage(
            userId: _userId,
            recoveryToken: _recoveryToken,
          ),
        ),
      );
      if (ok != true || !mounted) return;
      _doClaim(c);
    } else if (snapshot.certificateClaimable) {
      _doClaim(c);
    } else {
      _snack("Sertifikat olish uchun yakuniy testdan o'ting (70%+)", _amberDeep);
    }
  }

  Future<void> _doClaim(CoursePublicDto c) async {
    setState(() => _claimingCourseIds.add(c.id));
    final uid = _userId ?? await DeviceService.getUserId();
    final token = _recoveryToken ?? await DeviceService.getRecoveryCode();
    if (uid == null || token == null) {
      if (mounted) setState(() => _claimingCourseIds.remove(c.id));
      return;
    }
    final resp = await ApiService.claimCertificate(uid, c.id, token);
    if (!mounted) return;
    setState(() => _claimingCourseIds.remove(c.id));
    if (resp.data != null) {
      _silentRefresh();
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CertificateDetailPage(certificate: resp.data!)),
      );
    } else {
      _snack(resp.error ?? "Sertifikat olishda xatolik", _roseDeep);
    }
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
}
