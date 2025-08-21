import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';
import '../../common/constants/app_constants.dart';
import '../File/presentation/file_page.dart';
import '../common/presentation/common_page.dart';
import '../downloads/presentation/download_page.dart';
import '../home/presentation/home_page.dart';
import '../setting/presentation/setting_page.dart';
import 'splash_page.dart';

part 'app_router.gr.dart';

@singleton
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends _$AppRouter {
  @override
  List<AutoRoute> get routes => [
        AutoRoute(page: SplashRoute.page, path: '/'),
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
          ],
        ),
      ];
}
