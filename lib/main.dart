import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/clocky_app.dart';
import 'data/repositories/clocky_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'services/notification_service.dart';
import 'services/supporter_service.dart';
import 'services/widget_sync_service.dart';
import 'state/clocky_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  final controller = ClockyController(
    repository: SqliteClockyRepository(),
    settingsRepository: SharedPrefsSettingsRepository(),
    notificationService: LocalClockyNotificationService(),
    widgetSyncService: HomeWidgetSyncService(),
    billingService: StoreClockyBillingService(),
  );
  await controller.load();

  runApp(ClockyApp(controller: controller));
}
