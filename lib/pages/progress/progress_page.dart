import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/device_service.dart';
import '../../services/progress_notifier.dart';
import '../certificates/certificates_page.dart';
import '../certificates/certificate_detail_page.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  // ── Ranglar ──────────────────────────────────────────────────────────────────
  static const _bg = Color(0xFFF6F4FF);
  static const _bgAccent = Color(0xFFFFF3EC);
  static const _ink = Color(0xFF1C1B33);
  static const _inkMuted = Color(0xFF6B6A85);

  static const _lavender = Color(0xFFE7DEFF);
  static const _lavenderDeep = Color(0xFF7C5CFF);
  static const _peach = Color(0xFFFFD9C2);
  static const _peachDeep = Color(0xFFFF7A45);
  static const _mint = Color(0xFFCFF4E0);
  static const _mintDeep = Color(0xFF14B37C);
  static const _rose = Color(0xFFFFD6E4);
  static const _roseDeep = Color(0xFFE24A7A);
  static const _amber = Color(0xFFFFEFC2);
  static const _amberDeep = Color(0xFFE59400);

  static const _palette = [
    [_lavender, _lavenderDeep],
    [_peach, _peachDeep],
    [_mint, _mintDeep],
    [_rose, _roseDeep],
  ];

  // ── Holat ─────────────────────────────────────────────────────────────────────
  OverallProgressResponse? _data;
  bool _loading = true;
  String? _error;

  int? _userId;
  String? _recoveryToken;
  String _deviceHash = '';
  List<CoursePublicDto> _completedCourses = [];
  final Set<int> _claimingCourseIds = {};

  @override
  void initState() {
    super.initState();
    _load();
    ProgressNotifier.instance.addListener(_onProgressEvent);
  }

  @override
  void dispose() {
    ProgressNotifier.instance.removeListener(_onProgressEvent);
    super.dispose();
  }

  void _onProgressEvent() => _load(silent: true);

  // ── Ma'lumot yuklash ─────────────────────────────────────────────────────────
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    _userId = await DeviceService.getUserId();
    _recoveryToken = await DeviceService.getRecoveryCode();
    final hash = await DeviceService.getDeviceHash();
    _deviceHash = hash;

    List<CoursePublicDto> courses;
    if (_userId != null && _recoveryToken != null) {
      courses = await ApiService.getUserCourses(_userId!, _recoveryToken!);
      if (courses.isEmpty) courses = await ApiService.getDeviceCourses(hash);
    } else {
      courses = await ApiService.getDeviceCourses(hash);
    }

    final res = await ApiService.getOverallProgress(
      hash,
      userId: _userId,
      recoveryToken: _recoveryToken,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _data = res;
      _completedCourses = courses.where((c) => c.isCompleted).toList();
      if (res == null && !silent) _error = 'Ma\'lumotni yuklab bo\'lmadi';
    });
  }

  // ── Sertifikat oqimi ─────────────────────────────────────────────────────────

  /// Sertifikat olish jarayonini boshlaydi.
  /// Profil yo'q bo'lsa — alohida sahifaga o'tish o'rniga bottom sheet ochadi.
  Future<void> _claimFlow(CoursePublicDto c) async {
    setState(() => _claimingCourseIds.add(c.id));
    final snapshot = await ApiService.getCourseProgressSnapshot(
      c.id,
      userId: _userId,
      recoveryToken: _recoveryToken,
      deviceHash: _deviceHash,
    );
    if (!mounted) return;
    setState(() => _claimingCourseIds.remove(c.id));

    if (snapshot == null) {
      _snack("Kurs ma'lumotlarini yuklab bo'lmadi", _roseDeep);
      return;
    }
    if (snapshot.hasCertificate) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CertificatesPage()),
      );
      return;
    }
    if (!snapshot.hasProfile) {
      // Alohida sahifaga o'tish o'rniga bottom sheet ochiladi
      final ok = await _showProfileBottomSheet();
      if (ok != true || !mounted) return;
      _doClaim(c);
    } else if (snapshot.certificateClaimable) {
      _doClaim(c);
    } else {
      _snack("Sertifikat olish uchun yakuniy testdan o'ting (70%+)", _amberDeep);
    }
  }

  /// Profil to'ldirish uchun bottom sheet ko'rsatadi.
  /// Foydalanuvchi muvaffaqiyatli yuborsa `true` qaytaradi.
  Future<bool?> _showProfileBottomSheet() {
    return CertificateProfileBottomSheet.show(
      context,
      userId: _userId,
      recoveryToken: _recoveryToken,
    );
  }

  Future<void> _doClaim(CoursePublicDto c) async {
    setState(() => _claimingCourseIds.add(c.id));
    final uid = _userId ?? await DeviceService.getUserId();
    final token = _recoveryToken ?? await DeviceService.getRecoveryCode();
    if (uid == null || token == null) {
      if (mounted) setState(() => _claimingCourseIds.remove(c.id));
      return;
    }
    final resp =
        await ApiService.claimCertificate(uid, c.id, token, deviceHash: _deviceHash);
    if (!mounted) return;
    setState(() => _claimingCourseIds.remove(c.id));
    if (resp.data != null) {
      _load(silent: true);
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => CertificateDetailPage(certificate: resp.data!)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_bg, _bgAccent],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            color: _lavenderDeep,
            onRefresh: _load,
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: _lavenderDeep));
    }
    if (_error != null || _data == null) {
      return ListView(
        children: [
          SizedBox(height: 120.h),
          Center(
            child: Text(
              _error ?? 'Xatolik',
              style: TextStyle(color: _inkMuted, fontSize: 14.sp),
            ),
          ),
        ],
      );
    }
    final data = _data!;
    return ListView(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
      children: [
        _buildHeader(),
        SizedBox(height: 18.h),
        _buildOverallCard(data.overallProgress),
        if (_completedCourses.isNotEmpty) ...[
          SizedBox(height: 18.h),
          _buildCertSection(),
        ],
        SizedBox(height: 18.h),
        Padding(
          padding: EdgeInsets.only(left: 4.w, bottom: 10.h),
          child: Text(
            'Kategoriyalar',
            style: TextStyle(
              color: _ink,
              fontSize: 17.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        for (int i = 0; i < data.categories.length; i++) ...[
          _buildCategoryCard(data.categories[i], i),
          SizedBox(height: 12.h),
        ],
        if (data.categories.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 40.h),
            child: Center(
              child: Text(
                'Hali kategoriyalar yo\'q',
                style: TextStyle(color: _inkMuted),
              ),
            ),
          ),
      ],
    );
  }

  // ── Sertifikat bo'limi ────────────────────────────────────────────────────────
  Widget _buildCertSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 4.w, bottom: 10.h),
          child: Text(
            'Sertifikatlar',
            style: TextStyle(
              color: _ink,
              fontSize: 17.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        for (final c in _completedCourses) _buildCertCard(c),
      ],
    );
  }

  Widget _buildCertCard(CoursePublicDto c) {
    final claiming = _claimingCourseIds.contains(c.id);
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: _mint,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Row(
        children: [
          Container(
            width: 44.w,
            height: 44.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(Icons.workspace_premium_rounded,
                color: _mintDeep, size: 22.sp),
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
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  '${c.finalScore}% — yakuniy test',
                  style: TextStyle(
                      color: _mintDeep,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          c.hasCertificate
              ? OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _mintDeep,
                    side: const BorderSide(color: _mintDeep),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CertificatesPage()),
                  ),
                  child: Text("Ko'rish",
                      style: TextStyle(
                          fontSize: 12.sp, fontWeight: FontWeight.w800)),
                )
              : ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _mintDeep,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                    elevation: 0,
                  ),
                  onPressed: claiming ? null : () => _claimFlow(c),
                  child: claiming
                      ? SizedBox(
                          width: 14.w,
                          height: 14.h,
                          child: const CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text("Olish",
                          style: TextStyle(
                              fontSize: 12.sp, fontWeight: FontWeight.w800)),
                ),
        ],
      ),
    );
  }

  // ── Sarlavha ──────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Row(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14.r),
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 44.w,
              height: 44.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Icon(Icons.arrow_back_rounded, color: _ink, size: 22.sp),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Text(
            'O\'zlashtirish',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _ink,
              fontSize: 20.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
      ],
    );
  }

  // ── Umumiy karta ──────────────────────────────────────────────────────────────
  Widget _buildOverallCard(double overall) {
    return Container(
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: _lavender,
        borderRadius: BorderRadius.circular(26.r),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 76.w,
            height: 76.h,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 76.w,
                  height: 76.h,
                  child: CircularProgressIndicator(
                    value: (overall / 100).clamp(0.0, 1.0),
                    strokeWidth: 8,
                    backgroundColor: Colors.white,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(_lavenderDeep),
                  ),
                ),
                Text(
                  '${overall.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'UMUMIY',
                  style: TextStyle(
                    color: _lavenderDeep,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  'Barcha darslar va testlar',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Kategoriya va testlar bo\'yicha',
                  style: TextStyle(
                    color: _inkMuted,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Kategoriya kartasi ────────────────────────────────────────────────────────
  Widget _buildCategoryCard(CategoryProgressDto c, int index) {
    final colors = _palette[index % _palette.length];
    final bg = colors[0];
    final accent = colors[1];
    final sectionColor = c.sectionProgress >= 70 ? _mintDeep : _roseDeep;
    final testColor = c.categoryTestProgress >= 70 ? _mintDeep : _roseDeep;
    final overallColor = c.overallProgress >= 70 ? _mintDeep : _roseDeep;
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42.w,
                height: 42.h,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child:
                    Icon(Icons.folder_rounded, color: accent, size: 22.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  c.categoryName,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Text(
                '${c.overallProgress.toStringAsFixed(0)}%',
                style: TextStyle(
                  color: overallColor,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          _progressRow('Darslar', c.sectionProgress, sectionColor),
          SizedBox(height: 8.h),
          _progressRow('Test', c.categoryTestProgress, testColor),
          SizedBox(height: 10.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(8.r),
            child: LinearProgressIndicator(
              value: (c.overallProgress / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation<Color>(overallColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressRow(String label, double value, Color accent) {
    return Row(
      children: [
        SizedBox(
          width: 70.w,
          child: Text(
            label,
            style: TextStyle(
              color: _inkMuted,
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6.r),
            child: LinearProgressIndicator(
              value: (value / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ),
        SizedBox(width: 10.w),
        SizedBox(
          width: 40.w,
          child: Text(
            '${value.toStringAsFixed(0)}%',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: accent,
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
