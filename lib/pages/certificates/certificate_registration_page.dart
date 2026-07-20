import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/device_service.dart';

const _bg = Color(0xFFF6F4FF);
const _ink = Color(0xFF1C1B33);
const _inkMuted = Color(0xFF6B6A85);
const _lavender = Color(0xFFE7DEFF);
const _lavenderDeep = Color(0xFF7C5CFF);
const _rose = Color(0xFFFFD6E4);
const _roseDeep = Color(0xFFE24A7A);
const _mintDeep = Color(0xFF14B37C);

class CertificateRegistrationPage extends StatefulWidget {
  final int? userId;
  final String? recoveryToken;

  const CertificateRegistrationPage({
    super.key,
    required this.userId,
    required this.recoveryToken,
  });

  @override
  State<CertificateRegistrationPage> createState() =>
      _CertificateRegistrationPageState();
}

class _CertificateRegistrationPageState
    extends State<CertificateRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _pinflCtrl = TextEditingController();
  final _idNumberCtrl = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _pinflCtrl.dispose();
    _idNumberCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final req = UserProfileRequest(
      firstName: _firstNameCtrl.text.trim(),
      lastName: _lastNameCtrl.text.trim(),
      pinfl: _pinflCtrl.text.trim(),
      idNumber: _idNumberCtrl.text.trim().toUpperCase(),
    );

    final modelError = req.validate();
    if (modelError != null) {
      setState(() => _error = modelError);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    String? err;
    if (widget.userId != null && widget.recoveryToken != null) {
      final result = await ApiService.submitUserProfile(
          widget.userId!, widget.recoveryToken!, req);
      err = result.error;
    } else {
      final deviceHash = await DeviceService.getDeviceHash();
      final result = await ApiService.submitDeviceProfile(deviceHash, req);
      err = result.error;
    }

    if (!mounted) return;
    setState(() => _loading = false);

    if (err != null) {
      setState(() => _error = err);
      return;
    }

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _ink),
          onPressed: () => Navigator.pop(context, false),
        ),
        title: Text(
          "Ma'lumotlarni kiriting",
          style: TextStyle(
            color: _ink,
            fontSize: 16.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Sertifikat uchun ro'yxatdan o'tish",
                style: TextStyle(
                  color: _ink,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                "Sertifikatda ko'rsatiladigan ma'lumotlarni kiriting. Passport yoki ID karta ma'lumotlari bilan bir xil bo'lishi kerak.",
                style: TextStyle(color: _inkMuted, fontSize: 13.sp, height: 1.5),
              ),
              SizedBox(height: 24.h),
              _buildField(
                controller: _firstNameCtrl,
                label: "Ism",
                hint: "Islom",
                validator: (v) =>
                    v == null || v.trim().isEmpty ? "Ism kiritilmagan" : null,
              ),
              SizedBox(height: 14.h),
              _buildField(
                controller: _lastNameCtrl,
                label: "Familiya",
                hint: "Karimov",
                validator: (v) =>
                    v == null || v.trim().isEmpty ? "Familiya kiritilmagan" : null,
              ),
              SizedBox(height: 14.h),
              _buildField(
                controller: _pinflCtrl,
                label: "JSHSHR (PINFL)",
                hint: "12345678901234",
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(14),
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return "JSHSHR kiritilmagan";
                  if (!UserProfileRequest.pinflRegex.hasMatch(v.trim())) {
                    return "JSHSHR 14 ta raqamdan iborat bo'lishi kerak";
                  }
                  return null;
                },
              ),
              SizedBox(height: 14.h),
              _buildField(
                controller: _idNumberCtrl,
                label: "Pasport/ID raqami",
                hint: "AD1234567",
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(9),
                  _UpperCaseFormatter(),
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return "ID raqam kiritilmagan";
                  if (!UserProfileRequest.idNumberRegex
                      .hasMatch(v.trim().toUpperCase())) {
                    return "Format: AD1234567 (2 harf + 7 raqam)";
                  }
                  return null;
                },
              ),
              if (_error != null) ...[
                SizedBox(height: 16.h),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: _rose,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded,
                          color: _roseDeep, size: 18.sp),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(color: _roseDeep, fontSize: 13.sp),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 28.h),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: _lavenderDeep,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                  ),
                  child: _loading
                      ? SizedBox(
                          width: 20.w,
                          height: 20.w,
                          child: const CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          "Saqlash",
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              SizedBox(height: 16.h),
              Center(
                child: Text(
                  "Ma'lumotlar faqat sertifikat uchun ishlatiladi",
                  style: TextStyle(color: _inkMuted, fontSize: 11.sp),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.words,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _ink,
            fontSize: 13.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 6.h),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          validator: validator,
          style: TextStyle(color: _ink, fontSize: 14.sp),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: _inkMuted, fontSize: 14.sp),
            filled: true,
            fillColor: _lavender,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: const BorderSide(color: _lavenderDeep, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: const BorderSide(color: _roseDeep, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: const BorderSide(color: _roseDeep, width: 1.5),
            ),
            contentPadding:
                EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          ),
        ),
      ],
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
