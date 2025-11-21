import 'package:auto_route/auto_route.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_floating_bottom_bar/flutter_floating_bottom_bar.dart';
import '../../home/presentation/home_page.dart';
import '../../downloads/presentation/download_page.dart';
import '../../File/presentation/file_page.dart';
import '../../setting/presentation/setting_page.dart';
import '../../scheduled_downloads/presentation/scheduled_download_page.dart';

@RoutePage()
class CommonPage extends StatefulWidget {
  const CommonPage({super.key});

  @override
  State<CommonPage> createState() => _CommonPageState();
}

class _CommonPageState extends State<CommonPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isEditMode = false;

  final iconList = [
    FontAwesomeIcons.globe,
    FontAwesomeIcons.download,
    FontAwesomeIcons.clock,
    FontAwesomeIcons.folderOpen,
    FontAwesomeIcons.gear,
  ];

  final List<String> labelList = [
    'Browse',
    'Download',
    'Schedule',
    'Files',
    'Settings',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: iconList.length, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onEditModeChanged(bool isEditMode) {
    setState(() {
      _isEditMode = isEditMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BottomBar(
      fit: StackFit.expand,
      borderRadius: BorderRadius.circular(25),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      showIcon: true,
      width: MediaQuery.of(context).size.width * 0.95,
      barColor: Colors.white,
      start: 2,
      end: 0,
      offset: 0,
      barAlignment: Alignment.bottomCenter,
      iconHeight: 45,
      iconWidth: 45,
      reverse: false,
      hideOnScroll: true,
      scrollOpposite: false,
      onBottomBarHidden: () {},
      onBottomBarShown: () {},
      child: _isEditMode
          ? SizedBox.shrink()
          : Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                tabs: List.generate(
                  iconList.length,
                  (index) => Tab(
                    icon: Icon(
                      iconList[index],
                      size: 20,
                    ),
                    text: labelList[index],
                    iconMargin: const EdgeInsets.only(bottom: 5),
                  ),
                ),
                indicatorColor: const Color(0xFF667eea),
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: const Color(0xFF667eea),
                unselectedLabelColor: Colors.grey.shade500,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                dividerColor: Colors.transparent,
                splashFactory: NoSplash.splashFactory,
                overlayColor: WidgetStateProperty.all(Colors.transparent),
              ),
            ),
      body: (context, controller) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8F9FA),
              Color(0xFFE3F2FD),
            ],
          ),
        ),
        child: TabBarView(
          controller: _tabController,
          dragStartBehavior: DragStartBehavior.down,
          physics: const BouncingScrollPhysics(),
          children: [
            const HomePage(),
            const DownloadPage(),
            const ScheduledDownloadPage(),
            FilePage(onEditModeChanged: _onEditModeChanged),
            const SettingPage(),
          ],
        ),
      ),
    );
  }
}
