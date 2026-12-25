import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/audio/audio_services.dart';
import 'data/content/content_repository.dart';
import 'data/db/app_database.dart';
import 'data/db/progress_repository.dart';
import 'presentation/navigation/app_router.dart';
import 'presentation/state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await AppDatabase.open();
  final controller = AppController(
    contentRepository: ContentRepository(),
    progressRepository: ProgressRepository(database),
    ttsService: NativeTtsService(),
    sttService: NativeSttService(),
  );
  await controller.initialize();

  runApp(LinguaQuestApp(controller: controller));
}

class LinguaQuestApp extends StatefulWidget {
  const LinguaQuestApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<LinguaQuestApp> createState() => _LinguaQuestAppState();
}

class _LinguaQuestAppState extends State<LinguaQuestApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildAppRouter(widget.controller);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppController>.value(
      value: widget.controller,
      child: MaterialApp.router(
        title: 'LinguaQuest Martí',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme(),
        routerConfig: _router,
      ),
    );
  }
}
