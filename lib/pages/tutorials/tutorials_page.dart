import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/device_service.dart';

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

class TutorialsPage extends StatefulWidget {
  const TutorialsPage({super.key});

  @override
  State<TutorialsPage> createState() => _TutorialsPageState();
}

class _TutorialsPageState extends State<TutorialsPage> {
  TutorialsResponse? _data;
  bool _isLoading = true;
  String _deviceHash = '';

  static const _categoryPalette = [
    [_lavender, _lavenderDeep],
    [_peach, _peachDeep],
    [_mint, _mintDeep],
    [_sky, _skyDeep],
    [_rose, _roseDeep],
    [_amber, _amberDeep],
  ];

  static const _categoryIcons = [
    Icons.shield_rounded,
    Icons.lock_rounded,
    Icons.wifi_tethering_rounded,
    Icons.phone_android_rounded,
    Icons.cloud_rounded,
    Icons.code_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    _deviceHash = await DeviceService.getDeviceHash();
    final data = await ApiService.getTutorials(_deviceHash);
    if (mounted) {
      setState(() {
        _data = data;
        _isLoading = false;
      });
    }
  }

  void _openSection(TutorialSectionDto section) {
    if (section.isBlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Bu dars hali bloklangan. Avvalgi testdan o'ting."),
          backgroundColor: _amberDeep,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        ),
      );
      return;
    }

    final text = section.contentText;
    if (text == null || text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Bu darsda maruza matni yo'q"),
          backgroundColor: _ink,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        ),
      );
      return;
    }

    _showContentSheet(section.titleUz, text);
  }

  void _showContentSheet(String title, String content) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (ctx, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
          ),
          child: Column(
            children: [
              SizedBox(height: 10.h),
              Container(
                width: 42.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: _inkMuted.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: Row(
                  children: [
                    Container(
                      width: 38.w,
                      height: 38.h,
                      decoration: BoxDecoration(
                        color: _lavender,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(Icons.article_rounded,
                          color: _lavenderDeep, size: 20.sp),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: _ink,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: _inkMuted),
                      onPressed: () => Navigator.pop(ctx),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(),
                    ),
                  ],
                ),
              ),
              Container(height: 1.h, color: _bg),
              Expanded(
                child: Markdown(
                  controller: scrollCtrl,
                  data: content,
                  styleSheet: MarkdownStyleSheet(
                    p: TextStyle(
                        color: _ink, fontSize: 14.5.sp, height: 1.7.h),
                    h1: TextStyle(
                        color: _ink,
                        fontSize: 22.sp,
                        fontWeight: FontWeight.w800),
                    h2: TextStyle(
                        color: _ink,
                        fontSize: 19.sp,
                        fontWeight: FontWeight.w800),
                    h3: TextStyle(
                        color: _ink,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700),
                    strong: TextStyle(
                        color: _ink, fontWeight: FontWeight.w800),
                    em: TextStyle(
                        color: _inkMuted, fontStyle: FontStyle.italic),
                    listBullet: TextStyle(
                        color: _ink, fontSize: 14.5.sp),
                    blockquoteDecoration: BoxDecoration(
                      color: _lavender,
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border(
                        left: BorderSide(color: _lavenderDeep, width: 3.w),
                      ),
                    ),
                    blockquote: TextStyle(
                        color: _ink, fontSize: 14.sp),
                    code: TextStyle(
                        color: _mintDeep,
                        backgroundColor: Colors.transparent,
                        fontSize: 13.sp),
                    codeblockDecoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  padding: EdgeInsets.all(20.r),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          'Darsliklar',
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
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: _lavenderDeep),
                    SizedBox(height: 14.h),
                    Text('Darsliklar yuklanmoqda...',
                        style: TextStyle(color: _inkMuted, fontSize: 13.sp)),
                  ],
                ),
              )
            : _data == null
                ? _errorState()
                : RefreshIndicator(
                    onRefresh: _loadData,
                    color: _lavenderDeep,
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: _buildHeader()),
                        SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (_, i) => _buildCategoryCard(
                                  _data!.categories[i], i),
                              childCount: _data!.categories.length,
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                            child: SizedBox(height: 24.h)),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildHeader() {
    final totalCompleted = _data!.categories
        .expand((c) => c.sections)
        .where((s) => s.isCompleted)
        .length;
    final total = _data!.totalSections;
    final progress = total > 0 ? totalCompleted / total : 0.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 12.h),
      child: Container(
        padding: EdgeInsets.all(18.r),
        decoration: BoxDecoration(
          color: _lavender,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Column(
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
                  child: Icon(Icons.menu_book_rounded,
                      color: _lavenderDeep, size: 24.sp),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Umumiy progress',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 15.5.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        '${_data!.totalCategories} bo\'lim, ${_data!.totalSections} dars',
                        style: TextStyle(
                            color: _inkMuted, fontSize: 12.5.sp),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: 12.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Text(
                    '$totalCompleted/$total',
                    style: TextStyle(
                      color: _mintDeep,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.sp,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(20.r),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.white,
                valueColor:
                    AlwaysStoppedAnimation<Color>(_mintDeep),
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(TutorialCategoryDto category, int index) {
    final palette = _categoryPalette[index % _categoryPalette.length];
    final bgColor = palette[0];
    final accent = palette[1];
    final icon = _categoryIcons[index % _categoryIcons.length];
    final completed =
        category.sections.where((s) => s.isCompleted).length;
    final total = category.sections.length;
    final progress = total > 0 ? completed / total : 0.0;

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding:
              EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
          childrenPadding: EdgeInsets.fromLTRB(12.w, 0.h, 12.w, 14.h),
          leading: Container(
            width: 44.w,
            height: 44.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Icon(icon, color: accent, size: 22.sp),
          ),
          title: Text(
            category.nameUz,
            style: TextStyle(
              color: _ink,
              fontSize: 15.5.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          subtitle: Padding(
            padding: EdgeInsets.only(top: 6.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '$completed/$total dars',
                      style: TextStyle(
                        color: accent,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (completed == total && total > 0) ...[
                      SizedBox(width: 6.w),
                      Icon(Icons.check_circle_rounded,
                          color: _mintDeep, size: 14.sp),
                    ],
                  ],
                ),
                SizedBox(height: 6.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20.r),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.white,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                    minHeight: 5,
                  ),
                ),
              ],
            ),
          ),
          iconColor: accent,
          collapsedIconColor: accent,
          children: category.sections
              .map((s) => _buildSectionTile(s, accent))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildSectionTile(TutorialSectionDto section, Color accent) {
    final isDone = section.isCompleted;
    final isLocked = section.isBlocked;

    Color iconBg;
    Color iconColor;
    IconData statusIcon;
    double opacity;

    if (isDone) {
      iconBg = _mint;
      iconColor = _mintDeep;
      statusIcon = Icons.check_circle_rounded;
      opacity = 1.0;
    } else if (!isLocked) {
      iconBg = accent.withOpacity(0.15);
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
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Row(
            children: [
              Container(
                width: 34.w,
                height: 34.h,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(statusIcon, color: iconColor, size: 18.sp),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  section.titleUz,
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    color: isDone ? _inkMuted : _ink,
                    fontWeight: !isLocked && !isDone
                        ? FontWeight.w700
                        : FontWeight.w600,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    decorationColor: _inkMuted,
                  ),
                ),
              ),
              if (section.hasVideo)
                Padding(
                  padding: EdgeInsets.only(left: 5.w),
                  child: Icon(Icons.videocam_rounded,
                      color: _inkMuted, size: 15.sp),
                ),
              if (section.hasQuiz)
                Padding(
                  padding: EdgeInsets.only(left: 4.w),
                  child: Icon(Icons.quiz_rounded,
                      color: _inkMuted, size: 15.sp),
                ),
              if (!isLocked && !isDone)
                Padding(
                  padding: EdgeInsets.only(left: 6.w),
                  child: Icon(Icons.arrow_forward_ios_rounded,
                      color: accent, size: 12.sp),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80.w,
            height: 80.h,
            decoration: BoxDecoration(
              color: _rose,
              borderRadius: BorderRadius.circular(24.r),
            ),
            child: Icon(Icons.wifi_off_rounded,
                color: _roseDeep, size: 38.sp),
          ),
          SizedBox(height: 14.h),
          Text(
            "Ma'lumotlar yuklanmadi",
            style: TextStyle(color: _inkMuted, fontSize: 15.sp),
          ),
          SizedBox(height: 12.h),
          ElevatedButton.icon(
            onPressed: () {
              setState(() => _isLoading = true);
              _loadData();
            },
            icon: Icon(Icons.refresh_rounded, size: 18.sp),
            label: Text('Qayta urinish'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _lavenderDeep,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r)),
              elevation: 0,
              padding:
                  EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
            ),
          ),
        ],
      ),
    );
  }
}
