import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class BottomActionBar extends StatelessWidget {
  final VoidCallback onRescan;
  final VoidCallback onSettings;
  final VoidCallback onCyberCenter;
  final VoidCallback onProtect;

  const BottomActionBar({
    super.key,
    required this.onRescan,
    required this.onSettings,
    required this.onCyberCenter,
    required this.onProtect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: 20.h, bottom: 30.h),
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25.r),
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

          SizedBox(
            width: double.infinity,
            height: 55.h,
            child: ElevatedButton.icon(
              onPressed: onRescan,
              icon: const Icon(Icons.refresh),
              label: const Text("Qayta Scan qilish"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r),
                ),
              ),
            ),
          ),

          SizedBox(height: 15.h),

          Row(
            children: [

              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onSettings,
                  icon: const Icon(Icons.settings),
                  label: const Text("Settings"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade200,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15.r),
                    ),
                  ),
                ),
              ),

              SizedBox(width: 12.w),

              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onCyberCenter,
                  icon: const Icon(Icons.support_agent),
                  label: const Text("Center"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15.r),
                    ),
                  ),
                ),
              ),

            ],
          ),

          SizedBox(height: 15.h),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onProtect,
              icon: const Icon(Icons.shield),
              label: const Text("Protection Mode"),
              style: OutlinedButton.styleFrom(
                minimumSize: Size(double.infinity, 52.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15.r),
                ),
              ),
            ),
          )

        ],
      ),
    );
  }
}