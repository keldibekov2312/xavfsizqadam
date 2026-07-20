import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class EmergencyService {
  static const _key = 'emergency_number';

  static Future<String> getEmergencyNumber() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key) ?? '102';
  }

  static Future<void> saveEmergencyNumber(String number) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, number);
  }

  static Future<void> callEmergency() async {
    final number = await getEmergencyNumber();
    final Uri uri = Uri.parse('tel:$number');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}