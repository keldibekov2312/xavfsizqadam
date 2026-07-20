import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CyberCenter extends StatelessWidget {
  final VoidCallback onContact;
  final VoidCallback onReport;

  const CyberCenter({
    super.key,
    required this.onContact,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 18.h),
      padding: EdgeInsets.all(22.r),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.r),
        gradient: const LinearGradient(
          colors: [
            Color(0xff0F172A),
            Color(0xff1E293B),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            children: [

              Container(
                width: 55.w,
                height: 55.w,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.12),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Icon(
                  Icons.support_agent,
                  color: Colors.white,
                  size: 30.sp,
                ),
              ),

              SizedBox(width: 15.w),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      "Cyber Center",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20.sp,
                      ),
                    ),

                    SizedBox(height: 4.h),

                    Text(
                      "24/7 Cyber Security Support",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13.sp,
                      ),
                    ),

                  ],
                ),
              )

            ],
          ),

          SizedBox(height: 22.h),

          Text(
            "Agar qurilmangiz zararli ilova yoki fishing hujumiga uchragan bo'lsa, Cyber Center mutaxassislari bilan bog'laning.",
            style: TextStyle(
              color: Colors.white70,
              height: 1.6,
              fontSize: 14.sp,
            ),
          ),

          SizedBox(height: 25.h),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onContact,
              icon: const Icon(Icons.call),
              label: const Text("Cyber Center bilan bog'lanish"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, 52.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15.r),
                ),
              ),
            ),
          ),

          SizedBox(height: 12.h),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onReport,
              icon: const Icon(Icons.report),
              label: const Text("Kiber hodisa haqida xabar berish"),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
                minimumSize: Size(double.infinity, 52.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15.r),
                ),
              ),
            ),
          ),

        ],
      ),
    );
  }
}