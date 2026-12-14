import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'features/students/data/models/student_model.dart';
import 'app/app.dart';

export 'app/router.dart' show navigatorKey;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // INITIALIZE HIVE

  await Hive.initFlutter();

  // REGISTER STUDENT MODEL ADAPTER

  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(StudentModelAdapter());
  }

  // INITIALIZE RIVERPOD

  runApp(const ProviderScope(child: CampusConnectApp()));
}
