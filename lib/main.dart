import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'pages/home_page.dart';
import 'services/device_service.dart';
import 'services/api_service.dart';
import 'services/permission_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  await PermissionService.requestAll();

  final deviceHash = await DeviceService.getDeviceHash();
  ApiService.registerDevice(deviceHash, '1.0.0');

  final userId = await DeviceService.getUserId();
  final recoveryCode = await DeviceService.getRecoveryCode();
  if (userId != null && recoveryCode != null) {
    final sync = await ApiService.syncUser(recoveryCode, deviceHash);
    if (sync.invalidCredentials) {
      await DeviceService.clearUserCredentials();
    }
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Kiber Qalqon',
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF0A0E21),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF00E676),
            secondary: Color(0xFF00BCD4),
            surface: Color(0xFF1A1F3A),
          ),
          fontFamily: 'Roboto',
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
          ),
        ),
        home: const HomePage(),
      ),
    );
  }
}
