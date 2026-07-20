import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class OvalButton extends StatefulWidget {
  final String text;
  final VoidCallback onPressed;

  const OvalButton({
    super.key,
    required this.text,
    required this.onPressed,
  });

  @override
  State<OvalButton> createState() => _OvalButtonState();
}

class _OvalButtonState extends State<OvalButton> {
  bool _isPressed = false;   // buttonni bosildi/bosilmadi saqlaydi

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),   // barmoq tekkanda yuqoriga kotrilish ni sezish u-n
      onTapUp: (_) {
        setState(() => _isPressed = false);   // barmoq uzilgandan esa effekt pastga tushadi
        widget.onPressed();   // qaysi sahifaga o'tishi uchun
      },
      onTapCancel: () => setState(() => _isPressed = false),  //  barmoq containerdan tashqariga siljisa animatsiya bekor qiladi
      child: AnimatedContainer(
        duration: Duration(milliseconds: 100),   // oval buttonni animatsiasini vaqti
        transform: Matrix4.translationValues(0, _isPressed ? -9 : 2, 2),  // ko'tarilish darajasi
        curve: Curves.easeOut,
        margin: EdgeInsets.symmetric(vertical: 10.h),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 20.w),  // button ichidagi yozuv bilan bordir orasidagi masofa
          decoration: BoxDecoration(
            color: Colors.transparent, // shaffof holatiga keltirish u-n
            borderRadius: BorderRadius.circular(30.r),  // ovallik darajasi
            border: Border.all(
              color: Colors.white.withOpacity(0.3)   // oval shakilga bordir darajasi
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),  //  oval shkilni ozroq ichki tarafini qoraytirish uchun
                offset: Offset(0, 6), // tashqarida yengil shadow
                blurRadius: 5,
              ),
            ],
          ),
          alignment: Alignment.center,    // text markazda
          child: Text(
            widget.text,
            style: TextStyle(
              fontSize: 20.sp,
              color: Colors.white,
              fontWeight: FontWeight.w700,   // matin qalinligi
              shadows: [
                Shadow(
                  color: Colors.black54,
                  offset: Offset(0, 3),    // soya pastga qaragan
                  blurRadius: 5,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
