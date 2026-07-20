import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class SecurityScoreCard extends StatelessWidget {
  final int score;

  const SecurityScoreCard({
    super.key,
    required this.score,
  });

  Color get scoreColor {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  String get status {
    if (score >= 80) return "Excellent";
    if (score >= 60) return "Warning";
    return "Danger";
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 18.h),
      padding: EdgeInsets.all(22.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [

          Row(
            children: [

              Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: scoreColor.withOpacity(.12),
                  borderRadius: BorderRadius.circular(18.r),
                ),
                child: Icon(
                  Icons.shield,
                  color: scoreColor,
                  size: 30.sp,
                ),
              ),

              SizedBox(width: 15.w),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      "Security Score",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18.sp,
                      ),
                    ),

                    SizedBox(height: 5.h),

                    Text(
                      "Overall device protection",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13.sp,
                      ),
                    ),

                  ],
                ),
              ),

              Text(
                "$score%",
                style: TextStyle(
                  color: scoreColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 30.sp,
                ),
              )

            ],
          ),

          SizedBox(height: 20.h),

          ClipRRect(
            borderRadius: BorderRadius.circular(30.r),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 10.h,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation(scoreColor),
            ),
          ),

          SizedBox(height: 18.h),

          Row(
            children: [

              Icon(
                Icons.verified_user,
                color: scoreColor,
              ),

              SizedBox(width: 10.w),

              Text(
                status,
                style: TextStyle(
                  color: scoreColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16.sp,
                ),
              ),

              const Spacer(),

              Text(
                "Today",
                style: TextStyle(
                  color: Colors.grey,
                ),
              )

            ],
          )

        ],
      ),
    );
  }
}