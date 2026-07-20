import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/header_widget.dart';
import '../../widgets/status_card.dart';
import '../../widgets/threat_card.dart';
import '../../widgets/security_score_card.dart';
import '../../widgets/ai_card.dart';
import '../../widgets/action_card.dart';
import '../../widgets/cyber_center.dart';
import '../../widgets/bottom_action_bar.dart';

class SOSPage extends StatefulWidget {
  const SOSPage({super.key});

  @override
  State<SOSPage> createState() => _SOSPageState();
}

class _SOSPageState extends State<SOSPage> {
  double _progress = 0;

  bool _scanCompleted = false;

  String _currentStep = "Initializing Scan...";

  final List<String> _steps = [
    "Checking installed applications...",
    "Scanning downloaded APK files...",
    "Checking Accessibility Service...",
    "Checking Overlay Permission...",
    "Analyzing Security...",
    "Generating AI Report...",
  ];

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  Future<void> _startScan() async {
    setState(() {
      _progress = 0;
      _scanCompleted = false;
    });

    for (int i = 0; i < _steps.length; i++) {
      setState(() {
        _currentStep = _steps[i];
        _progress = (i + 1) / _steps.length;
      });

      await Future.delayed(
        const Duration(milliseconds: 900),
      );
    }

    setState(() {
      _scanCompleted = true;
    });
  }

  Future<void> _openAccessibilitySettings() async {
    const intent = AndroidIntent(
      action: 'android.settings.ACCESSIBILITY_SETTINGS',
    );
    await intent.launch();
  }

  Future<void> _openSecuritySettings() async {
    const intent = AndroidIntent(
      action: 'android.settings.SECURITY_SETTINGS',
    );
    await intent.launch();
  }

  Future<void> _openAppSettings() async {
    const intent = AndroidIntent(
      action: 'android.settings.APPLICATION_SETTINGS',
    );
    await intent.launch();
  }

  Future<void> _callCyberCenter() async {
    final uri = Uri.parse("tel:1155");

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FB),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.r),
          child: Column(
            children: [
              HeaderWidget(
                onBack: () {
                  Navigator.pop(context);
                },
              ),
              SizedBox(height: 20.h),
              StatusCard(
                progress: _progress,
                currentStep: _currentStep,
              ),
              SizedBox(height: 20.h),
              if (_scanCompleted) ...[
                ThreatCard(
                  icon: Icons.android,
                  color: Colors.red,
                  title: "Unknown APK",
                  description:
                      "Telegram orqali yuklangan noma'lum APK aniqlandi.",
                  risk: "High Risk",
                  actionText: "View",
                  onPressed: () {},
                ),
                ThreatCard(
                  icon: Icons.settings_accessibility,
                  color: Colors.orange,
                  title: "Accessibility Enabled",
                  description: "Accessibility xizmati yoqilgan.",
                  risk: "Medium Risk",
                  actionText: "Settings",
                  onPressed: _openAccessibilitySettings,
                ),
                ActionCard(
                  icon: Icons.folder,
                  color: Colors.blue,
                  title: "Downloads Folder",
                  subtitle: "Download papkasini ochish.",
                  buttonText: "Open",
                  onPressed: _openAppSettings,
                ),
                ActionCard(
                  icon: Icons.shield,
                  color: Colors.green,
                  title: "Play Protect",
                  subtitle: "Play Protect holatini tekshirish.",
                  buttonText: "Check",
                  onPressed: _openSecuritySettings,
                ),
                SizedBox(height: 20.h),
                CyberCenter(
                  onContact: _callCyberCenter,
                  onReport: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Kiber hodisa haqida xabar yuborildi.",
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: 20.h),
                BottomActionBar(
                  onRescan: _startScan,
                  onSettings: _openSecuritySettings,
                  onCyberCenter: _callCyberCenter,
                  onProtect: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Protection Mode yoqildi.",
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
