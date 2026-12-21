import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.init();
  runApp(
    ChangeNotifierProvider<AppController>.value(
      value: controller,
      child: const ZutClassApp(),
    ),
  );
}
