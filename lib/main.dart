import 'dart:async';
import 'dart:isolate';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:oktoast/oktoast.dart';
import 'package:sizer/sizer.dart';
import 'package:talker_bloc_logger/talker_bloc_logger_observer.dart';
import 'package:talker_flutter/talker_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'src/common/utils/app_environment.dart';
import 'src/common/utils/getit_utils.dart';
import 'src/common/widgets/only_one_point_widget.dart';
import 'src/core/data/local/storage.dart';
import 'src/modules/File/domain/file_repository.dart';
import 'src/modules/File/domain/folder_repository.dart';
import 'src/modules/File/presentation/application/file_cubit/file_cubit.dart';
import 'src/modules/File/presentation/application/folder_cubit/folder_cubit.dart';
import 'src/modules/app/app_widget.dart';
import 'src/core/data/local/hive/hivebox/hive_boxes.dart';
import 'src/modules/scheduled_downloads/data/services/scheduled_download_service.dart';

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    Firebase.initializeApp();

    // Initialize WebView platform for Android only
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        AndroidWebViewPlatform.registerWith();
      } catch (e) {
        print('WebView platform registration failed: $e');
      }
    }

    await HiveBoxes.init();
    await AppEnvironment.setup();
    await Storage.setup();
    await GetItUtils.setup();

    ScheduledDownloadService.instance.start();

    final talker = getIt<Talker>();
    _setupErrorHooks(talker);

    Bloc.observer = TalkerBlocObserver(talker: talker);

    runApp(
      MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => FileCubit(FileRepositoryImpl()),
          ),
          BlocProvider(
            create: (context) => FolderCubit(FolderRepositoryImpl()),
          ),
        ],
        child: OKToast(
          child: const OnlyOnePointerRecognizerWidget(
            child: AppWidget(),
          ),
        ),
      ),
    );
    configLoading();
  }, (error, stack) {
    getIt<Talker>().handle(error, stack);
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return OKToast(
      child: Sizer(builder: (context, orientation, deviceType) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: EasyLoading.init(),
        );
      }),
    );
  }
}

void configLoading() {
  EasyLoading.instance
    ..displayDuration = const Duration(milliseconds: 2500)
    ..indicatorType = EasyLoadingIndicatorType.fadingCircle
    ..loadingStyle = EasyLoadingStyle.custom
    ..indicatorSize = 45.0
    ..radius = 10.0
    ..progressColor = Colors.white
    ..backgroundColor = Colors.black
    ..indicatorColor = Colors.white
    ..textColor = Colors.white
    ..userInteractions = false
    ..maskType = EasyLoadingMaskType.black
    ..dismissOnTap = true;
}

Future _setupErrorHooks(Talker talker, {bool catchFlutterErrors = true}) async {
  if (catchFlutterErrors) {
    FlutterError.onError = (FlutterErrorDetails details) async {
      _reportError(details.exception, details.stack, talker);
    };
  }
  PlatformDispatcher.instance.onError = (error, stack) {
    _reportError(error, stack, talker);
    return true;
  };

  /// Web doesn't have Isolate error listener support
  if (!kIsWeb) {
    Isolate.current.addErrorListener(RawReceivePort((dynamic pair) async {
      final isolateError = pair as List<dynamic>;
      _reportError(
        isolateError.first.toString(),
        isolateError.last.toString(),
        talker,
      );
    }).sendPort);
  }
}

void _reportError(dynamic error, dynamic stackTrace, Talker talker) async {
  talker.error('Unhandled Exception', error, stackTrace);
}
