import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/device_service.dart';
import 'certificate_detail_page.dart';

const _bg = Color(0xFFF6F4FF);
const _bgAccent = Color(0xFFFFF3EC);
const _ink = Color(0xFF1C1B33);
const _inkMuted = Color(0xFF6B6A85);
const _lavender = Color(0xFFE7DEFF);
const _lavenderDeep = Color(0xFF7C5CFF);
const _mint = Color(0xFFCFF4E0);
const _mintDeep = Color(0xFF14B37C);
const _amber = Color(0xFFFFEFC2);
const _amberDeep = Color(0xFFE59400);

class CertificatesPage extends StatefulWidget {
  const CertificatesPage({super.key});

  @override
  State<CertificatesPage> createState() => _CertificatesPageState();
}

class _CertificatesPageState extends State<CertificatesPage> {
  bool _loading = true;
  List<CertificateDto> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = await DeviceService.getUserId();
    final token = await DeviceService.getRecoveryCode();
    if (userId == null || token == null) {
      if (!mounted) return;
      setState(() {
        _items = [];
        _loading = false;
      });
      return;
    }
    final list = await ApiService.getUserCertificates(userId, token);
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          'Sertifikatlarim',
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 19.sp,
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
            : _items.isEmpty
                ? _empty()
                : RefreshIndicator(
                    onRefresh: _load,
                    color: _lavenderDeep,
                    child: ListView.builder(
                      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                      itemCount: _items.length,
                      itemBuilder: (_, i) => _card(_items[i]),
                    ),
                  ),
      ),
    );
  }

  Widget _empty() => Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80.w,
                height: 80.h,
                decoration: BoxDecoration(
                  color: _lavender,
                  borderRadius: BorderRadius.circular(24.r),
                ),
                child: Icon(Icons.workspace_premium_rounded,
                    color: _lavenderDeep, size: 38.sp),
              ),
              SizedBox(height: 14.h),
              Text("Hali sertifikat yo'q",
                  style: TextStyle(
                      color: _ink,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w800)),
              SizedBox(height: 6.h),
              Text(
                "Kurs yakuniy testidan 70%+ to'plab birinchi sertifikatingizni oling.",
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: _inkMuted, fontSize: 13.sp, height: 1.35),
              ),
            ],
          ),
        ),
      );

  Widget _card(CertificateDto c) {
    final date = _formatDate(c.issuedAt);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24.r),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => CertificateDetailPage(certificate: c)),
          ),
          child: Container(
            padding: EdgeInsets.all(18.r),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF1ECFF), Color(0xFFFFF3EC)],
              ),
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                  color: _lavenderDeep.withOpacity(0.15), width: 1.2),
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
                      child: Icon(Icons.workspace_premium_rounded,
                          color: _amberDeep, size: 26.sp),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.courseName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _ink,
                              fontSize: 15.5.sp,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            c.certificateNumber,
                            style: TextStyle(
                              color: _inkMuted,
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 10.w, vertical: 5.h),
                      decoration: BoxDecoration(
                        color: _mint,
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Text(
                        '${c.score}%',
                        style: TextStyle(
                          color: _mintDeep,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.h),
                Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 13.sp, color: _inkMuted),
                    SizedBox(width: 6.w),
                    Text(date,
                        style: TextStyle(
                            color: _inkMuted,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text("Ko'rish",
                        style: TextStyle(
                            color: _lavenderDeep,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w800)),
                    SizedBox(width: 4.w),
                    Icon(Icons.arrow_forward_ios_rounded,
                        color: _lavenderDeep, size: 13.sp),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      const months = [
        'Yanvar',
        'Fevral',
        'Mart',
        'Aprel',
        'May',
        'Iyun',
        'Iyul',
        'Avgust',
        'Sentabr',
        'Oktabr',
        'Noyabr',
        'Dekabr'
      ];
      return "${d.day} ${months[d.month - 1]}, ${d.year}";
    } catch (_) {
      return iso;
    }
  }
}
