import 'package:dead_hand/core/home.dart';
import 'package:dead_hand/features/camera/views/ar_studio_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'core/bindings/app_bindings.dart';
import 'core/constants/app_strings.dart';
import 'core/services/api_services.dart';
import 'core/util/app_navigation.dart';
void main() {
  Get.put(ApiServices(baseUrl: AppStrings.instance.baseUrl));

  AppBindings.init();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const MyApp());
}
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return
      GetMaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: AppNavigation.navigatorKey,
        theme: ThemeData(
          appBarTheme: const AppBarTheme(
            systemOverlayStyle: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
            ),
          ),
        ),
        home:  ArStudioPage(),
        // home: const HomePage(),
      );
  }

}