import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AICard extends StatelessWidget {
  final String title;
  final String message;
  final List<String> recommendations;

  const AICard({
    super.key,
    required this.title,
    required this.message,
    required this.recommendations,
  });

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            children: [

              Container(
                width: 55.w,
                height: 55.w,
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Icon(
                  Icons.smart_toy_rounded,
                  color: Colors.blue,
                  size: 30.sp,
                ),
              ),

              SizedBox(width: 14.w),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 19.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    SizedBox(height: 4.h),

                    Text(
                      "Artificial Intelligence Analysis",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13.sp,
                      ),
                    ),

                  ],
                ),
              ),

            ],
          ),

          SizedBox(height: 20.h),

          Text(
            message,
            style: TextStyle(
              fontSize: 15.sp,
              height: 1.5,
              color: Colors.black87,
            ),
          ),

          SizedBox(height: 20.h),

          Text(
            "Recommendations",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16.sp,
            ),
          ),

          SizedBox(height: 12.h),

          ...recommendations.map(
                (item) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 20.sp,
                  ),

                  SizedBox(width: 10.w),

                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: 14.sp,
                        height: 1.5,
                      ),
                    ),
                  ),

                ],
              ),
            ),
          ),

        ],
      ),
    );
  }
}