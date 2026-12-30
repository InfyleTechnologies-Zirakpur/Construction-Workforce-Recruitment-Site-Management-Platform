import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'core/api/api_client.dart';
import 'core/constants/app_colors.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'features/bloc/worker_blocs.dart';
import 'features/company_portal/accounts/accounts_controller.dart';
import 'features/company_portal/accounts/accounts_view.dart';
import 'features/company_portal/auth/company_portal_auth_controller.dart';
import 'features/company_portal/auth/company_portal_login_view.dart';
import 'features/company_portal/chat/chat_controller.dart';
import 'features/company_portal/hiring/hiring_controller.dart';
import 'features/company_portal/hiring/hiring_view.dart';
import 'features/company_portal/projects/projects_controller.dart';
import 'features/company_portal/projects/projects_view.dart';
import 'features/company_portal/settings/settings_controller.dart';
import 'features/company_portal/settings/settings_view.dart';
import 'features/company_portal/tenders/tender_controller.dart';
import 'features/repositories/worker_repository.dart';
import 'screens/splash/splash_screen.dart';

// for Device preview

import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await NotificationService.instance.initialize();
  } catch (e) {
    debugPrint('Startup service init warning: $e');
  }

  final companyAuthCtrl = Get.put(
    CompanyPortalAuthController(),
    permanent: true,
  );
  ApiClient.onCompanyUnauthorized = () async {
    companyAuthCtrl.editLoginPhone();
    Get.offAll(() => const CompanyPortalLoginView());
  };

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(
    DevicePreview(
      // enabled: !kReleaseMode, // off in release builds
      enabled: false,
      builder: (context) => const FlowhireApp(),
    ),
  );
}

void _ensureCompanyCoreControllers() {
  if (!Get.isRegistered<TenderController>()) Get.put(TenderController());
  if (!Get.isRegistered<ChatController>()) Get.put(ChatController());
  if (!Get.isRegistered<ProjectsController>()) Get.put(ProjectsController());
}

class _CompanyModuleRoutePage extends StatelessWidget {
  final String title;
  final Widget child;

  const _CompanyModuleRoutePage({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.companyTheme(context),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
        ),
        body: child,
      ),
    );
  }
}

/// Root App
class FlowhireApp extends StatelessWidget {
  const FlowhireApp({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = WorkerRepository();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit(repository)),
        BlocProvider(create: (_) => ProfileCubit(repository)),
        BlocProvider(create: (_) => JobsCubit(repository)),
        BlocProvider(create: (_) => FeedCubit()),
        BlocProvider(create: (_) => DashboardCubit(repository)),
        BlocProvider(create: (_) => MessagesCubit(repository)),
        BlocProvider(create: (_) => NotificationsCubit(repository)),
        BlocProvider(create: (_) => DocumentsCubit(repository)),
      ],
      child: GetMaterialApp(
        navigatorKey: navigatorKey,
        title: 'Flowhire',
        debugShowCheckedModeBanner: false,
        useInheritedMediaQuery: true,
        locale: DevicePreview.locale(context),
        builder: DevicePreview.appBuilder,
        theme: AppTheme.build(context),
        color: AppColors.primary,
        home: const SplashScreen(),
        getPages: [
          GetPage(
            name: '/hiring',
            binding: BindingsBuilder(() {
              _ensureCompanyCoreControllers();
              if (!Get.isRegistered<HiringController>()) {
                Get.put(HiringController());
              }
            }),
            page: () => const _CompanyModuleRoutePage(
              title: 'Hiring',
              child: HiringView(),
            ),
          ),
          GetPage(
            name: '/projects',
            binding: BindingsBuilder(_ensureCompanyCoreControllers),
            page: () => const _CompanyModuleRoutePage(
              title: 'Projects',
              child: ProjectsView(),
            ),
          ),
          GetPage(
            name: '/accounts',
            binding: BindingsBuilder(() {
              _ensureCompanyCoreControllers();
              if (!Get.isRegistered<AccountsController>()) {
                Get.put(AccountsController());
              }
            }),
            page: () => const _CompanyModuleRoutePage(
              title: 'Accounts',
              child: AccountsView(),
            ),
          ),
          GetPage(
            name: '/settings',
            binding: BindingsBuilder(() {
              _ensureCompanyCoreControllers();
              if (!Get.isRegistered<SettingsController>()) {
                Get.put(SettingsController());
              }
            }),
            page: () => _CompanyModuleRoutePage(
              title: 'Settings',
              child: SettingsView(
                onNavigateToHiring: () => Get.toNamed('/hiring'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
