import '../../models/threat_model.dart';

class CyberScanService {
  Future<List<ThreatModel>> emergencyScan() async {
    await Future.delayed(const Duration(seconds: 3));

    return const [
      ThreatModel(
        title: "Unknown APK",
        description: "Telegram orqali yuklangan APK topildi.",
        risk: 95,
        fixed: false,
        action: "Open File",
      ),
      ThreatModel(
        title: "Accessibility",
        description: "Accessibility xizmati yoqilgan.",
        risk: 85,
        fixed: false,
        action: "Open Settings",
      ),
      ThreatModel(
        title: "Overlay Permission",
        description: "Overlay ruxsati faol.",
        risk: 60,
        fixed: false,
        action: "Disable",
      ),
    ];
  }
}