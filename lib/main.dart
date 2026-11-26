import 'app/my_app.dart';
import 'package:bloc/bloc.dart';
import 'core/config/bloc_observer.dart';
import 'core/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'core/errors/mappers/error_handler.dart';
import 'core/config/initialization_controller.dart';
import 'core/presentation/widgets/build_snack_bar.dart';
import 'package:test_app/core/di/service%20_locator.dart';
import 'core/services/domain/i_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);
  Bloc.observer = MyBlocObserver();
  setupServiceLocator();
  final initializationController = InitializationController();
  final messengerKey = GlobalKey<ScaffoldMessengerState>();

  try {
    await initializationController.init();
    runApp(const MyApp());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await sl<INotificationService>().handleInitialMessage();
    });
  }
  catch (e, stackTrace) {
    final errorHandler = ErrorHandler(
      error: e,
      stackTrace: stackTrace,
    );
    final exception = errorHandler.handleException();
    runApp(
        MaterialApp(
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: messengerKey,
            home: Builder(
              builder: (context) =>
                  Scaffold(
                    body: exception.buildErrorWidget(
                      onRetry: () async {
                        try {
                          await initializationController.retryInit();
                          runApp(const MyApp());
                        } catch (e) {
                          if (!context.mounted) return;
                          BuildSnackBar.show(
                              context: context,
                              message: 'Initialization failed',
                              backgroundColor: AppColors.errorRed
                          );
                        }
                      },
                    ),
                  ),
            )
        )
    );
  }
}















