import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import '../../common/constants/app_constants.dart';
import '../../core/data/local/hive/models/folder_model.dart' show FolderModel;
import '../File/presentation/components/search/search_page.dart';
import '../File/presentation/file_page.dart';
import '../common/presentation/common_page.dart';
import '../downloads/presentation/download_page.dart';
import '../home/presentation/home_page.dart';
import '../login/presentation/login_page.dart';
import '../login/presentation/register_page.dart';
import '../setting/presentation/setting_page.dart';
import '../scheduled_downloads/presentation/scheduled_download_page.dart';
import 'splash_page.dart';

part 'app_router.gr.dart';

@singleton
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends _$AppRouter {
  @override
  List<AutoRoute> get routes => [
        AutoRoute(page: SplashRoute.page, path: '/'),
        AutoRoute(page: LoginRoute.page, path: '/login'),
        AutoRoute(page: RegisterRoute.page, path: '/register'),
        AutoRoute(
          page: CommonRoute.page,
          path: '/common',
          children: [
            AutoRoute(
              page: HomeRoute.page,
              path: AppConstants.kHomeRoute,
              initial: true,
            ),
            AutoRoute(
              page: DownloadRoute.page,
              path: AppConstants.kDownloadRoute,
            ),
            AutoRoute(
              page: FileRoute.page,
              path: AppConstants.kFileRoute,
            ),
            AutoRoute(
              page: SettingRoute.page,
              path: AppConstants.kSettingRoute,
            ),
            AutoRoute(
              page: ScheduledDownloadRoute.page,
              path: 'scheduleddownload',
            ),
          ],
        ),
      ];
}
