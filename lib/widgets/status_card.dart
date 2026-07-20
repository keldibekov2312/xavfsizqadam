import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class StatusCard extends StatelessWidget {
  final double progress;
  final String currentStep;

  const StatusCard({
    super.key,
    required this.progress,
    required this.currentStep,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30.r),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xff2563EB),
            Color(0xff1D4ED8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(.25),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),

      child: Column(
        children: [

          Container(
            width: 90.w,
            height: 90.w,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.security_rounded,
              color: Colors.white,
              size: 48.sp,
            ),
          ),

          SizedBox(height: 20.h),

          Text(
            "Device Protection",
            style: TextStyle(
              color: Colors.white70,
              fontSize: 15.sp,
            ),
          ),

          SizedBox(height: 8.h),

          Text(
            "SCANNING...",
            style: TextStyle(
              color: Colors.white,
              fontSize: 28.sp,
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 20.h),

          ClipRRect(
            borderRadius: BorderRadius.circular(20.r),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10.h,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(
                Colors.white,
              ),
            ),
          ),

          SizedBox(height: 18.h),

          Text(
            "${(progress * 100).toInt()} %",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 32.sp,
            ),
          ),

          SizedBox(height: 10.h),

          Text(
            currentStep,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14.sp,
            ),
          ),
        ],
      ),
    );
  }
}