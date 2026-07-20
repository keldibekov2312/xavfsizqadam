import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ProgressWidget extends StatelessWidget {
  final double progress;
  final String currentStep;
  final bool completed;

  const ProgressWidget({
    super.key,
    required this.progress,
    required this.currentStep,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: double.infinity,
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [

          Icon(
            completed
                ? Icons.verified_rounded
                : Icons.shield_outlined,
            color: completed
                ? Colors.green
                : Colors.blue,
            size: 42.sp,
          ),

          SizedBox(height: 16.h),

          Text(
            completed
                ? "Scan Completed"
                : "Cyber Security Scan",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20.sp,
            ),
          ),

          SizedBox(height: 8.h),

          Text(
            completed
                ? "Your device has been analyzed."
                : currentStep,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14.sp,
            ),
          ),

          SizedBox(height: 22.h),

          ClipRRect(
            borderRadius: BorderRadius.circular(20.r),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10.h,
            ),
          ),

          SizedBox(height: 16.h),

          Text(
            "${(progress * 100).toInt()} %",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 24.sp,
            ),
          ),

        ],
      ),
    );
  }
}