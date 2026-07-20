import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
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
const _amberDeep = Color(0xFFE59400);
const _lavender = Color(0xFFE7DEFF);
const _lavenderDeep = Color(0xFF7C5CFF);

class CertificateDetailPage extends StatelessWidget {
  final CertificateDto certificate;

  const CertificateDetailPage({super.key, required this.certificate});

  String _absUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    final base = ApiService.baseUrl;
    return path.startsWith('/') ? '$base$path' : '$base/$path';
  }

  String _formatDate(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      const months = [
        'Yanvar', 'Fevral', 'Mart', 'Aprel', 'May', 'Iyun',
        'Iyul', 'Avgust', 'Sentabr', 'Oktabr', 'Noyabr', 'Dekabr'
      ];
      return "${d.day} ${months[d.month - 1]}, ${d.year}";
    } catch (_) {
      return iso;
    }
  }

  void _copy(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label nusxalandi'),
        backgroundColor: _mintDeep,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pngUrl = _absUrl(certificate.filePngUrl);
    final pdfUrl = _absUrl(certificate.filePdfUrl);
    final verifyUrl = _absUrl(certificate.verifyUrl);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          'Sertifikat',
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
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
            children: [
              _preview(pngUrl),
              SizedBox(height: 16.h),
              _infoCard(),
              SizedBox(height: 14.h),
              if (pdfUrl.isNotEmpty)
                _actionTile(
                  icon: Icons.picture_as_pdf_rounded,
                  title: "PDF havolasi",
                  subtitle: pdfUrl,
                  color: _roseDeep,
                  bg: _rose,
                  onTap: () => _copy(context, pdfUrl, "PDF havolasi"),
                ),
              if (pngUrl.isNotEmpty)
                _actionTile(
                  icon: Icons.image_rounded,
                  title: "PNG havolasi",
                  subtitle: pngUrl,
                  color: _lavenderDeep,
                  bg: _lavender,
                  onTap: () => _copy(context, pngUrl, "PNG havolasi"),
                ),
              if (verifyUrl.isNotEmpty)
                _actionTile(
                  icon: Icons.qr_code_2_rounded,
                  title: "Tekshirish havolasi",
                  subtitle: verifyUrl,
                  color: _amberDeep,
                  bg: const Color(0xFFFFEFC2),
                  onTap: () => _copy(context, verifyUrl, "Verify havolasi"),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preview(String pngUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22.r),
      child: AspectRatio(
        aspectRatio: 2000 / 1414,
        child: pngUrl.isEmpty
            ? Container(
                color: Colors.white,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.workspace_premium_rounded,
                          color: _lavenderDeep, size: 44.sp),
                      SizedBox(height: 8.h),
                      Text(
                        "Sertifikat tayyorlanmoqda...",
                        style: TextStyle(color: _inkMuted, fontSize: 13.sp),
                      ),
                    ],
                  ),
                ),
              )
            : Image.network(
                pngUrl,
                fit: BoxFit.cover,
                loadingBuilder: (ctx, child, p) {
                  if (p == null) return child;
                  return Container(
                    color: Colors.white,
                    child: Center(
                        child: CircularProgressIndicator(
                            color: _lavenderDeep, strokeWidth: 2)),
                  );
                },
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.white,
                  child: Center(
                    child: Icon(Icons.broken_image_rounded,
                        color: _inkMuted, size: 40.sp),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: _ink.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            certificate.courseName,
            style: TextStyle(
              color: _ink,
              fontSize: 17.sp,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          SizedBox(height: 12.h),
          _row("Raqam", certificate.certificateNumber),
          _row("Ism", certificate.holderName ?? '—'),
          _row("Berilgan sana", _formatDate(certificate.issuedAt)),
          if (certificate.registeredAt != null)
            _row("Ro'yxatdan o'tgan", _formatDate(certificate.registeredAt!)),
          SizedBox(height: 6.h),
          Row(
            children: [
              Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Text(
                  "Ball: ${certificate.score}%",
                  style: TextStyle(
                    color: _mintDeep,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 68.w,
            child: Text(k,
                style: TextStyle(
                    color: _inkMuted,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: Text(
              v,
              style: TextStyle(
                color: _ink,
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(18.r),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            child: Row(
              children: [
                Container(
                  width: 40.w,
                  height: 40.h,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Icon(icon, color: color, size: 20.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              color: _ink,
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w800)),
                      SizedBox(height: 2.h),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _inkMuted,
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.copy_rounded, color: _inkMuted, size: 16.sp),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// CertificateProfileBottomSheet — sertifikat uchun profil to'ldirish
// Har qanday sahifadan showModalBottomSheet orqali chaqirish mumkin.
// Muvaffaqiyatli yuborilsa Navigator.pop(context, true) qaytaradi.
// ══════════════════════════════════════════════════════════════════════════════

class CertificateProfileBottomSheet extends StatefulWidget {
  final int? userId;
  final String? recoveryToken;

  const CertificateProfileBottomSheet({
    super.key,
    this.userId,
    this.recoveryToken,
  });

  /// Qulay helper: showModalBottomSheet ni to'g'ri parametrlar bilan ochadi.
  static Future<bool?> show(
    BuildContext context, {
    required int? userId,
    required String? recoveryToken,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CertificateProfileBottomSheet(
        userId: userId,
        recoveryToken: recoveryToken,
      ),
    );
  }

  @override
  State<CertificateProfileBottomSheet> createState() =>
      _CertificateProfileBottomSheetState();
}

class _CertificateProfileBottomSheetState
    extends State<CertificateProfileBottomSheet> {
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _pinflCtrl = TextEditingController();
  final _idNumberCtrl = TextEditingController();

  bool _loading = false;
  String? _errorText;

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _pinflCtrl.dispose();
    _idNumberCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final req = UserProfileRequest(
      firstName: _firstNameCtrl.text.trim(),
      lastName: _lastNameCtrl.text.trim(),
      pinfl: _pinflCtrl.text.trim(),
      idNumber: _idNumberCtrl.text.trim().toUpperCase(),
    );

    final validationError = req.validate();
    if (validationError != null) {
      setState(() => _errorText = validationError);
      return;
    }

    setState(() {
      _loading = true;
      _errorText = null;
    });

    try {
      final String? error;
      if (widget.userId != null && widget.recoveryToken != null) {
        final result = await ApiService.submitUserProfile(
          widget.userId!,
          widget.recoveryToken!,
          req,
        );
        error = result.error;
      } else {
        final deviceHash = await DeviceService.getDeviceHash();
        final result = await ApiService.submitDeviceProfile(deviceHash, req);
        error = result.error;
      }

      if (!mounted) return;

      if (error != null) {
        setState(() {
          _loading = false;
          _errorText = error;
        });
      } else {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorText = "Xatolik yuz berdi. Qayta urinib ko'ring.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF6F4FF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                margin: EdgeInsets.only(bottom: 18.h),
                decoration: BoxDecoration(
                  color: _inkMuted.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
            ),

            // Sarlavha kartasi
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: _lavender,
                borderRadius: BorderRadius.circular(20.r),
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
                    child: Icon(Icons.workspace_premium_rounded,
                        color: _lavenderDeep, size: 24.sp),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      "Sertifikat olish uchun shaxsiy ma'lumotlaringizni kiriting",
                      style: TextStyle(
                        color: _ink,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 18.h),

            // Form maydonlari
            _buildField(
              controller: _firstNameCtrl,
              label: 'Ism',
              hint: 'Masalan: Alibek',
              icon: Icons.person_outline_rounded,
              accentColor: _lavenderDeep,
              accentBg: _lavender,
              inputType: TextInputType.name,
            ),
            SizedBox(height: 12.h),
            _buildField(
              controller: _lastNameCtrl,
              label: 'Familiya',
              hint: 'Masalan: Yusupov',
              icon: Icons.badge_outlined,
              accentColor: _mintDeep,
              accentBg: const Color(0xFFCFF4E0),
              inputType: TextInputType.name,
            ),
            SizedBox(height: 12.h),
            _buildField(
              controller: _pinflCtrl,
              label: 'JSHSHR',
              hint: '14 ta raqam',
              icon: Icons.numbers_rounded,
              accentColor: _roseDeep,
              accentBg: _rose,
              inputType: TextInputType.number,
              maxLength: 14,
              formatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            SizedBox(height: 12.h),
            _buildField(
              controller: _idNumberCtrl,
              label: 'ID raqam',
              hint: 'Masalan: AB1234567',
              icon: Icons.credit_card_rounded,
              accentColor: _amberDeep,
              accentBg: const Color(0xFFFFEFC2),
              inputType: TextInputType.text,
              maxLength: 9,
              textCapitalization: TextCapitalization.characters,
            ),

            // Xato matni
            if (_errorText != null) ...[
              SizedBox(height: 14.h),
              Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: _rose,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded,
                        color: _roseDeep, size: 18.sp),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        _errorText!,
                        style: TextStyle(
                          color: _roseDeep,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            SizedBox(height: 22.h),

            // Yuborish tugmasi
            SizedBox(
              width: double.infinity,
              height: 52.h,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _lavenderDeep,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _lavenderDeep.withOpacity(0.5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                ),
                child: _loading
                    ? SizedBox(
                        width: 22.w,
                        height: 22.h,
                        child: const CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(
                        "Yuborish",
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required Color accentColor,
    required Color accentBg,
    TextInputType inputType = TextInputType.text,
    int? maxLength,
    List<TextInputFormatter>? formatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Container(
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
      child: TextField(
        controller: controller,
        keyboardType: inputType,
        maxLength: maxLength,
        inputFormatters: formatters,
        textCapitalization: textCapitalization,
        style: TextStyle(
          color: _ink,
          fontSize: 15.sp,
          fontWeight: FontWeight.w700,
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: TextStyle(
            color: _inkMuted,
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
          ),
          hintStyle: TextStyle(
            color: _inkMuted.withOpacity(0.6),
            fontSize: 14.sp,
          ),
          prefixIcon: Container(
            margin: EdgeInsets.all(10.r),
            width: 36.w,
            height: 36.h,
            decoration: BoxDecoration(
              color: accentBg,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, color: accentColor, size: 18.sp),
          ),
          counterText: '',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18.r),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18.r),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18.r),
            borderSide:
                BorderSide(color: accentColor.withOpacity(0.5), width: 1.5.w),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        ),
      ),
    );
  }
}
