import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../services/api_service.dart';
import '../services/device_service.dart';
import '../services/progress_notifier.dart';
import 'SOS/SOS_page.dart';
import 'kiber_maktab/kiber_maktab_page.dart';
import 'progress/progress_page.dart';
import 'scanner/scanner_page.dart';
import 'tutorials/tutorials_page.dart';
import '../pages/SOS/SOS_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Fresh Modern palette (Duolingo/Figma feel)
  static const _bg = Color(0xFFFFFFFF);
  static const _bgAccent = Color(0xFFF7F5FF);
  static const _ink = Color(0xFF141428);
  static const _inkMuted = Color(0xFF6B6B85);

  static const _lavender = Color(0xFFC9B8FF);
  static const _lavenderDeep = Color(0xFF5B3FFF);
  static const _peach = Color(0xFFFFB893);
  static const _peachDeep = Color(0xFFFF5A1F);
  static const _mint = Color(0xFF9EEDC4);
  static const _mintDeep = Color(0xFF00B87A);
  static const _sky = Color(0xFFB3D4FF);
  static const _skyDeep = Color(0xFF2563EB);
  static const _rose = Color(0xFFFFAFC7);
  static const _roseDeep = Color(0xFFE8336B);

  double? _overallProgress;

  @override
  void initState() {
    super.initState();
    _loadOverallProgress();
    ProgressNotifier.instance.addListener(_onProgressEvent);
  }

  @override
  void dispose() {
    ProgressNotifier.instance.removeListener(_onProgressEvent);
    super.dispose();
  }

  void _onProgressEvent() => _loadOverallProgress();

  Future<void> _loadOverallProgress() async {
    final hash = await DeviceService.getDeviceHash();
    final res = await ApiService.getOverallProgress(hash);
    if (!mounted) return;
    setState(() => _overallProgress = res?.overallProgress);
  }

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
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                SizedBox(height: 20.h),
                Expanded(
                  flex: 6,
                  child: _buildBentoGrid(),
                ),
                SizedBox(height: 14.h),
                Expanded(
                  flex: 2,
                  child: _buildTutorialsWide(),
                ),
                SizedBox(height: 14.h),
                _buildFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── HEADER ──────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 44.r,
          height: 44.r,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            boxShadow: [
              BoxShadow(
                color: _lavenderDeep.withOpacity(0.15),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(Icons.shield_rounded, color: _lavenderDeep, size: 22.sp),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Kiber Qalqon',
                style: TextStyle(
                  color: _ink,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                'IIV akademiyasi tomonidan yaratildi',
                style: TextStyle(
                  color: _inkMuted,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),

        // SOS Tugmasi
        _sosButton(),
      ],
    );
  }

  Widget _sosButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14.r),
        onTap: _activateSOSMode,
        child: Container(
          width: 100.r,
          height: 44.r,
          decoration: BoxDecoration(
            color: const Color(0xFFFF3B5C),
            borderRadius: BorderRadius.circular(14.r),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF3B5C).withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: 6.w),
              Text(
                'SOS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _activateSOSMode() async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SOSPage(),
      ),
    );
  }
  // ── BENTO GRID ──────────────────────────────────────────────────────────────
  Widget _buildBentoGrid() {
    return SizedBox.expand(
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: _bentoTile(
              bg: _peach,
              accent: _peachDeep,
              icon: Icons.radar_rounded,
              title: 'Scan-Uz AI',
              subtitle: 'AI skaner',
              description: 'Viruslar, fishing va xavfli\nilovalarni aniqlang',
              tall: true,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ScannerPage()),
              ),
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            flex: 5,
            child: Column(
              children: [
                Expanded(
                  flex: 3,
                  child: _bentoTile(
                    bg: _lavender,
                    accent: _lavenderDeep,
                    icon: Icons.school_rounded,
                    title: 'Kiber Maktab',
                    subtitle: 'Darslar',
                    description: 'Video darslar va testlar',
                    tall: true,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const KiberMaktabPage()),
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                Expanded(
                  flex: 2,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22.r),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProgressPage()),
                        );
                        _loadOverallProgress();
                      },
                      child: _smallStatTile(
                        bg: _rose,
                        accent: _roseDeep,
                        icon: Icons.trending_up_rounded,
                        value: _overallProgress == null
                            ? '—'
                            : '${_overallProgress!.toStringAsFixed(0)}%',
                        label: 'O\'zlashtirish',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bentoTile({
    required Color bg,
    required Color accent,
    required IconData icon,
    required String title,
    String? subtitle,
    String? description,
    bool tall = false,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26.r),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(18.r),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(26.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46.r,
                height: 46.r,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(icon, color: accent, size: 24.sp),
              ),
              const Spacer(),
              if (subtitle != null)
                Text(
                  subtitle.toUpperCase(),
                  style: TextStyle(
                    color: accent,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
              SizedBox(height: 6.h),
              Text(
                title,
                style: TextStyle(
                  color: _ink,
                  fontSize: 23.sp,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  letterSpacing: -0.4,
                ),
              ),
              if (tall && description != null) ...[
                SizedBox(height: 8.h),
                Flexible(
                  child: Text(
                    description,
                    style: TextStyle(
                      color: _inkMuted,
                      fontSize: 13.5.sp,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 10.h),
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Ochish',
                          style: TextStyle(
                            color: accent,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Icon(Icons.arrow_forward_rounded, color: accent, size: 15.sp),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _smallStatTile({
    required Color bg,
    required Color accent,
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Row(
        children: [
          Container(
            width: 40.r,
            height: 40.r,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(icon, color: accent, size: 20.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  label,
                  style: TextStyle(
                    color: _inkMuted,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── TUTORIALS WIDE ──────────────────────────────────────────────────────────
  Widget _buildTutorialsWide() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26.r),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TutorialsPage()),
        ),
        child: Container(
          padding: EdgeInsets.all(18.r),
          decoration: BoxDecoration(
            color: _mint,
            borderRadius: BorderRadius.circular(26.r),
          ),
          child: Row(
            children: [
              Container(
                width: 54.r,
                height: 54.r,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Icon(Icons.menu_book_rounded, color: _mintDeep, size: 26.sp),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DARSLIKLAR',
                      style: TextStyle(
                        color: _mintDeep,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '100+ yozma manba',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Kiber xavfsizlik bo\'yicha\nbatafsil maqolalar',
                      style: TextStyle(
                        color: _inkMuted,
                        fontSize: 13.5.sp,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 36.r,
                height: 36.r,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(Icons.arrow_forward_rounded, color: _mintDeep, size: 18.sp),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Center(
      child: Text(
        'Xavfsiz qadam — ishonchli kelajak',
        style: TextStyle(
          color: _inkMuted.withOpacity(0.7),
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}