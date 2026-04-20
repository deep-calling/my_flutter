import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../pages/_placeholder.dart';
import '../pages/alarm/indicators_pages.dart';
import '../pages/alarm/personnel_pages.dart';
import '../pages/camera/camera_detail_page.dart';
import '../pages/camera/camera_page.dart';
import '../pages/emergency/material_pages.dart';
import '../pages/emergency/plan_pages.dart';
import '../pages/emergency/team_pages.dart';
import '../pages/home/home_page.dart';
import '../pages/inspection/content_page.dart';
import '../pages/inspection/task_detail_page.dart';
import '../pages/inspection/tasks_page.dart';
import '../pages/login/login_page.dart';
import '../pages/login_set/login_set_page.dart';
import '../pages/message/message_page.dart';
import '../pages/my/aboutus_page.dart';
import '../pages/my/change_password_page.dart';
import '../pages/my/my_page.dart';
import '../pages/record/car_page.dart';
import '../pages/record/people_page.dart';
import '../pages/security/card_pages.dart';
import '../pages/security/list_pages.dart';
import '../pages/security/method_pages.dart';
import '../pages/security/read_pages.dart';
import '../pages/security/risk_account_pages.dart';
import '../pages/ticket/ticket_add_page.dart';
import '../pages/ticket/ticket_apply_page.dart';
import '../pages/ticket/ticket_detail_page.dart';
import '../pages/ticket/ticket_list_page.dart';
import '../pages/ticket/ticket_sign_page.dart';
import '../pages/train/brush_page.dart';
import '../pages/train/exam_page.dart';
import '../pages/train/file_viewer_page.dart';
import '../pages/train/materials_pages.dart';
import '../pages/train/offline_pages.dart';
import '../pages/train/online_pages.dart';
import '../pages/train/results_pages.dart';
import '../pages/train/task_page.dart';
import '../pages/train/test_page.dart';
import '../pages/trouble/handle_pages.dart';
import '../pages/trouble/rectificat_add_page.dart';
import '../pages/trouble/rectificat_deal_pages.dart';
import '../pages/trouble/rectificat_detail_page.dart';
import '../pages/trouble/rectificat_list_page.dart';
import '../pages/trouble/record_page.dart';
import '../pages/trouble/risk_pages.dart';
import '../pages/trouble/task_check_finish_page.dart';
import '../pages/trouble/task_detail_page.dart';
import '../pages/trouble/task_entry_list_page.dart';
import '../pages/trouble/task_report_page.dart';
import '../pages/trouble/tasks_page.dart';
import '../pages/workbench/workbench_page.dart';
import 'api_client_provider.dart';
import 'app_state.dart';

/// 阶段 4 起实现的模块路由,在通用 PlaceholderPage 前面拦截。
/// 值为 (GoRouterState) → Widget,可以从 state 取 query 参数。
final Map<String, Widget Function(GoRouterState state)> _implementedRoutes = {
  '/message': (_) => const MessagePage(),
  '/my/change_password': (_) => const ChangePasswordPage(),
  '/my/about': (_) => const AboutUsPage(),
  // 双重预防 — trouble
  '/trouble/tasks': (_) => const TasksPage(moduleType: 'trouble'),
  '/trouble/tasks/detail': (s) => TaskDetailPage(
        moduleType: 'trouble',
        recordId: s.uri.queryParameters['recordId'] ?? '',
      ),
  '/trouble/tasks/check_finish': (s) => TaskCheckFinishPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/trouble/tasks/report': (s) => TaskReportPage(
        moduleType: 'trouble',
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/trouble/tasks/list': (s) => TaskEntryListPage(
        moduleType: 'trouble',
        recordId: s.uri.queryParameters['recordId'] ?? '',
      ),
  '/trouble/record': (_) => const RecordPage(moduleType: 'trouble'),
  '/trouble/rectificat': (_) =>
      const RectificatListPage(moduleType: 'trouble'),
  '/trouble/rectificat/detail': (s) => RectificatDetailPage(
        moduleType: 'trouble',
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/trouble/rectificat/add': (_) =>
      const RectificatAddPage(moduleType: 'trouble'),
  '/trouble/rectificat/deal_zg': (s) => RectZgDealPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/trouble/rectificat/deal_ys': (s) => RectYsDealPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/trouble/handle': (_) => const HandleListPage(moduleType: 'trouble'),
  '/trouble/handle/detail': (s) => HandleDetailPage(
        moduleType: 'trouble',
        id: s.uri.queryParameters['id'] ?? '',
      ),
  // 双重预防 — 包保 (bbzrz) — 复用同一组 widget,moduleType 切换
  '/troublebbzrz/tasks': (_) => const TasksPage(moduleType: 'bbzrz'),
  '/troublebbzrz/tasks/detail': (s) => TaskDetailPage(
        moduleType: 'bbzrz',
        recordId: s.uri.queryParameters['recordId'] ?? '',
      ),
  '/troublebbzrz/tasks/check_finish': (s) => TaskCheckFinishPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/troublebbzrz/tasks/report': (s) => TaskReportPage(
        moduleType: 'bbzrz',
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/troublebbzrz/tasks/list': (s) => TaskEntryListPage(
        moduleType: 'bbzrz',
        recordId: s.uri.queryParameters['recordId'] ?? '',
      ),
  '/troublebbzrz/record': (_) => const RecordPage(moduleType: 'bbzrz'),
  '/troublebbzrz/rectificat': (_) =>
      const RectificatListPage(moduleType: 'bbzrz'),
  '/troublebbzrz/rectificat/detail': (s) => RectificatDetailPage(
        moduleType: 'bbzrz',
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/troublebbzrz/rectificat/add': (_) =>
      const RectificatAddPage(moduleType: 'bbzrz'),
  '/troublebbzrz/rectificat/deal_zg': (s) => RectZgDealPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/troublebbzrz/rectificat/deal_ys': (s) => RectYsDealPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/troublebbzrz/handle': (_) => const HandleListPage(moduleType: 'bbzrz'),
  '/troublebbzrz/handle/detail': (s) => HandleDetailPage(
        moduleType: 'bbzrz',
        id: s.uri.queryParameters['id'] ?? '',
      ),
  // 安全风险分区分级 — 风险研判
  '/security/read': (_) => const SecurityReadListPage(),
  '/security/read/add': (s) => SecurityReadAddPage(
        ypdw: s.uri.queryParameters['ypdw'] ?? '1',
      ),
  '/security/read/detail': (s) => SecurityReadDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
        disabled: s.uri.queryParameters['disabled'] == '1',
      ),
  '/security/read/deal': (s) => SecurityReadDealPage(
        taskId: s.uri.queryParameters['taskId'] ?? '',
        transitions: _decodeTransitions(s.uri.queryParameters['transitions']),
      ),
  // 卡片类
  '/security/emergency': (_) => const EmergencyCardListPage(),
  '/security/emergency/detail': (s) => EmergencyCardDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/security/know': (_) => const KnowCardListPage(),
  '/security/know/detail': (s) => KnowCardDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/security/commitment': (_) => const CommitmentCardListPage(),
  '/security/commitment/detail': (s) => CommitmentCardDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  // 管控/辨识清单
  '/security/controls': (_) => const ControlsListPage(),
  '/security/controls/detail': (s) => ControlsDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/security/identify': (_) => const IdentifyListPage(),
  '/security/identify/detail': (s) => IdentifyDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  // 安全管控方法
  '/security/method': (s) => SecurityMethodPage(
        id: s.uri.queryParameters['id'] ?? '',
        method: s.uri.queryParameters['method'] ?? 'hazop',
        from: s.uri.queryParameters['from'] ?? '1',
      ),
  '/security/method/detail': (s) => SecurityMethodDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
        method: s.uri.queryParameters['method'] ?? 'hazop',
      ),
  // 风险点 / 风险分区台账
  '/security/risk_point': (_) => const RiskPointListPage(),
  '/security/risk_point/detail': (s) => RiskPointDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/security/risk_area': (_) => const RiskAreaListPage(),
  '/security/risk_area/detail': (s) => RiskAreaDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  // 电子巡检
  '/inspection/tasks': (_) => const InspectionTasksPage(),
  '/inspection/detail': (s) => InspectionDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/inspection/content': (s) => InspectionContentPage(
        itemEncoded: s.uri.queryParameters['item'] ?? '',
      ),
  // 作业票
  '/ticket/list': (_) => const TicketListPage(),
  '/ticket/apply': (_) => const TicketApplyPage(),
  '/ticket/add': (s) => TicketAddPage(
        typeValue: s.uri.queryParameters['type'] ?? '3',
        sqId: s.uri.queryParameters['sq'] ?? '',
      ),
  '/ticket/detail': (s) => TicketDetailPage(
        ticketId: s.uri.queryParameters['id'] ?? '',
        typeValue: s.uri.queryParameters['type'] ?? '3',
      ),
  '/ticket/sign': (s) => TicketSignPage(
        mode: s.uri.queryParameters['mode'] ?? 'confess',
        typeValue: s.uri.queryParameters['type'] ?? '3',
        infoEncoded: s.uri.queryParameters['info'] ?? '',
      ),
  // 培训考试
  '/train/offline': (_) => const TrainOfflinePage(),
  '/train/offline/detail': (s) => TrainOfflineDetailPage(
        trainingId: s.uri.queryParameters['id'] ?? '',
        sign: s.uri.queryParameters['sign'] ?? '',
      ),
  '/train/file_viewer': (s) => FileViewerPage(
        path: s.uri.queryParameters['path'] ?? '',
        title: s.uri.queryParameters['title'] ?? '资料预览',
        base: s.uri.queryParameters['base']?.isNotEmpty == true
            ? s.uri.queryParameters['base']!
            : '/preview/onlinePreview',
      ),
  '/train/materials': (_) => const TrainMaterialsPage(),
  '/train/learn/detail': (s) => TrainLearnDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/train/task': (_) => const TrainTaskPage(),
  '/train/online': (_) => const TrainOnlinePage(),
  '/train/learn_new/detail': (s) => TrainLearnNewDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/train/brush': (_) => const TrainBrushPage(),
  '/train/test': (_) => const TrainTestPage(),
  '/train/exam': (s) => TrainExamPage(
        testPaperId: s.uri.queryParameters['id'] ?? '',
        answerMethod: s.uri.queryParameters['answerMethod'] ?? '1',
        examId: s.uri.queryParameters['examId'] ?? '',
        examType: s.uri.queryParameters['type'] ?? '2',
      ),
  '/train/results': (s) => TrainResultsPage(
        examId: s.uri.queryParameters['examId'] ?? '',
        examType: s.uri.queryParameters['type'] ?? '2',
        resultId: s.uri.queryParameters['resultId'] ?? '',
      ),
  '/train/details': (s) => TrainDetailsPage(
        examId: s.uri.queryParameters['examId'] ?? '',
        examType: s.uri.queryParameters['type'] ?? '2',
        resultId: s.uri.queryParameters['resultId'] ?? '',
      ),
  '/train/info': (s) => TrainInfoPage(
        examId: s.uri.queryParameters['examId'] ?? '',
        resultId: s.uri.queryParameters['resultId'] ?? '',
      ),
  // 应急演练
  '/emergency/plan': (_) => const EmergencyPlanPage(),
  '/emergency/plan_detail': (s) => EmergencyPlanDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/emergency/team': (_) => const EmergencyTeamPage(),
  '/emergency/team_detail': (s) => EmergencyTeamDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/emergency/material': (_) => const EmergencyMaterialPage(),
  '/emergency/material_detail': (s) => EmergencyMaterialDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  // 二道门进出记录
  '/record/people': (_) => const RecordPeoplePage(),
  '/record/car': (_) => const RecordCarPage(),
  // 报警处理
  '/alarm/personnel': (_) => const AlarmPersonnelPage(),
  '/alarm/personnel_detail': (s) => AlarmPersonnelDetailPage(
        alarmId: s.uri.queryParameters['alarmId'] ?? '',
      ),
  '/alarm/indicators': (s) => AlarmIndicatorsPage(
        today: s.uri.queryParameters['today'] ?? '',
      ),
  '/alarm/indicators_detail': (s) => AlarmIndicatorsDetailPage(
        alarmId: s.uri.queryParameters['alarmId'] ?? '',
      ),
  // 视频监控(阶段 12 占位)
  '/camera': (_) => const CameraPage(),
  '/camera/detail': (s) => CameraDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  // 风险分析(只存在于 trouble 侧)
  '/trouble/risk_analysis_object': (_) => const RiskObjectPage(),
  '/trouble/risk_analysis_object/detail': (s) => RiskObjectDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/trouble/risk_analysis_unit': (_) => const RiskUnitPage(),
  '/trouble/risk_analysis_unit/detail': (s) => RiskUnitDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
  '/trouble/risk_analysis_event': (_) => const RiskEventPage(),
  '/trouble/risk_manage_measure': (_) => const RiskMeasurePage(),
  '/trouble/risk_manage_measure/detail': (s) => RiskMeasureDetailPage(
        id: s.uri.queryParameters['id'] ?? '',
      ),
};

/// 所有模块路由清单,按 my_flet_app/main.py 1:1 覆盖。
/// 未实现的路由指向 PlaceholderPage;阶段 4+ 逐步替换实现。
const List<(String path, String title)> _moduleRoutes = [
  // 双重预防 — 隐患
  ('/trouble/tasks', '隐患任务'),
  ('/trouble/tasks/detail', '任务详情'),
  ('/trouble/tasks/check_finish', '检查结论'),
  ('/trouble/tasks/report', '任务中隐患上报'),
  ('/trouble/tasks/list', '检查条目列表'),
  ('/trouble/record', '排查记录'),
  ('/trouble/rectificat', '隐患整改列表'),
  ('/trouble/rectificat/detail', '整改详情'),
  ('/trouble/rectificat/add', '新增整改'),
  ('/trouble/rectificat/deal_zg', '整改处理'),
  ('/trouble/rectificat/deal_ys', '验收处理'),
  ('/trouble/handle', '隐患上报'),
  ('/trouble/handle/detail', '上报详情'),
  ('/trouble/risk_analysis_object', '风险分析对象'),
  ('/trouble/risk_analysis_object/detail', '风险对象详情'),
  ('/trouble/risk_analysis_unit', '风险分析单元'),
  ('/trouble/risk_analysis_unit/detail', '风险单元详情'),
  ('/trouble/risk_analysis_event', '风险分析事件'),
  ('/trouble/risk_manage_measure', '风险管控措施'),
  ('/trouble/risk_manage_measure/detail', '管控措施详情'),
  // 双重预防 — 包保(与 trouble 共用 UI,仅前缀不同)
  ('/troublebbzrz/tasks', '包保任务'),
  ('/troublebbzrz/tasks/detail', '包保任务详情'),
  ('/troublebbzrz/tasks/check_finish', '包保检查结论'),
  ('/troublebbzrz/tasks/report', '包保任务中隐患上报'),
  ('/troublebbzrz/tasks/list', '包保检查条目列表'),
  ('/troublebbzrz/record', '包保排查记录'),
  ('/troublebbzrz/rectificat', '包保整改列表'),
  ('/troublebbzrz/rectificat/detail', '包保整改详情'),
  ('/troublebbzrz/rectificat/add', '包保新增整改'),
  ('/troublebbzrz/rectificat/deal_zg', '包保整改处理'),
  ('/troublebbzrz/rectificat/deal_ys', '包保验收处理'),
  ('/troublebbzrz/handle', '包保隐患上报'),
  ('/troublebbzrz/handle/detail', '包保上报详情'),
  // 安全风险分区分级
  ('/security/read', '风险研判'),
  ('/security/read/add', '新增研判'),
  ('/security/read/detail', '研判详情'),
  ('/security/read/deal', '研判处理'),
  ('/security/emergency', '应急卡'),
  ('/security/emergency/detail', '应急卡详情'),
  ('/security/know', '应知卡'),
  ('/security/know/detail', '应知卡详情'),
  ('/security/commitment', '承诺卡'),
  ('/security/commitment/detail', '承诺卡详情'),
  ('/security/controls', '管控清单'),
  ('/security/controls/detail', '管控清单详情'),
  ('/security/identify', '辨识清单'),
  ('/security/identify/detail', '辨识清单详情'),
  ('/security/method', '安全管控方法'),
  ('/security/method/detail', '管控方法详情'),
  ('/security/risk_point', '风险点台账'),
  ('/security/risk_point/detail', '风险点详情'),
  ('/security/risk_area', '风险分区台账'),
  ('/security/risk_area/detail', '风险分区详情'),
  // 电子巡检
  ('/inspection/tasks', '巡检任务'),
  ('/inspection/detail', '巡检任务详情'),
  ('/inspection/content', '巡检检查内容'),
  // 作业票
  ('/ticket/list', '作业票列表'),
  ('/ticket/add', '新增作业票'),
  ('/ticket/detail', '作业票详情'),
  ('/ticket/sign', '作业票签名'),
  ('/ticket/apply', '作业申请'),
  // 培训考试
  ('/train/offline', '线下培训'),
  ('/train/offline/detail', '线下培训详情'),
  ('/train/file_viewer', '资料预览'),
  ('/train/materials', '学习资料'),
  ('/train/learn/detail', '学习详情'),
  ('/train/task', '线上培训任务'),
  ('/train/online', '线上培训'),
  ('/train/learn_new/detail', '新版学习详情'),
  ('/train/brush', '在线刷题'),
  ('/train/test', '在线考试'),
  ('/train/exam', '答题'),
  ('/train/results', '考试结果'),
  ('/train/details', '考试详情'),
  ('/train/info', '试卷解析'),
  // 应急演练
  ('/emergency/plan', '演练计划'),
  ('/emergency/plan_detail', '演练计划详情'),
  ('/emergency/team', '应急队伍'),
  ('/emergency/team_detail', '应急队伍详情'),
  ('/emergency/material', '应急物资'),
  ('/emergency/material_detail', '应急物资详情'),
  // 进出记录
  ('/record/people', '人员进出'),
  ('/record/car', '车辆进出'),
  // 报警处理
  ('/alarm/personnel', '人员定位报警'),
  ('/alarm/personnel_detail', '人员定位报警处理'),
  ('/alarm/indicators', '监测报警'),
  ('/alarm/indicators_detail', '监测报警处理'),
  // 视频监控(阶段 12 占位)
  ('/camera', '摄像头列表'),
  ('/camera/detail', '视频播放'),
  // 消息
  ('/message', '消息'),
  // 我的子页
  ('/my/change_password', '修改密码'),
  ('/my/about', '关于我们'),
];

int get moduleRouteCount => _moduleRoutes.length;

List<Map<String, dynamic>> _decodeTransitions(String? encoded) {
  if (encoded == null || encoded.isEmpty) return const [];
  try {
    final raw = jsonDecode(Uri.decodeComponent(encoded));
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
  } catch (_) {}
  return const [];
}

const _authRoutes = {'/login', '/login_set'};

GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

class _TokenListenable extends ChangeNotifier {
  _TokenListenable(this._ref) {
    _sub = _ref.listen<String>(
      tokenProvider,
      (prev, next) => notifyListeners(),
      fireImmediately: false,
    );
  }

  final Ref _ref;
  late final ProviderSubscription<String> _sub;

  @override
  void dispose() {
    _sub.close();
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final listenable = _TokenListenable(ref);
  ref.onDispose(listenable.dispose);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',
    refreshListenable: listenable,
    redirect: (context, state) {
      final token = ref.read(tokenProvider);
      final loc = state.matchedLocation;
      final isAuth = _authRoutes.contains(loc);
      if (token.isEmpty && !isAuth) return '/login';
      if (token.isNotEmpty && loc == '/login') return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (ctx, st) => const LoginPage()),
      GoRoute(path: '/login_set', builder: (ctx, st) => const LoginSetPage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (ctx, st) => const HomePage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/workbench',
                builder: (ctx, st) => const WorkbenchPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/my', builder: (ctx, st) => const MyPage()),
            ],
          ),
        ],
      ),
      for (final entry in _moduleRoutes)
        GoRoute(
          path: entry.$1,
          builder: (context, state) {
            final real = _implementedRoutes[entry.$1];
            if (real != null) return real(state);
            return PlaceholderPage(path: entry.$1, title: entry.$2);
          },
        ),
    ],
  );

  ref.read(apiClientProvider).onTokenExpired = () {
    router.go('/login');
  };

  return router;
});

class _MainShell extends StatelessWidget {
  const _MainShell({required this.shell});

  final StatefulNavigationShell shell;

  void _onTap(int i) {
    shell.goBranch(i, initialLocation: i == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _onTap,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: '工作台',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '我的',
          ),
        ],
      ),
    );
  }
}
