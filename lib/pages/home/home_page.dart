import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/config.dart';
import '../../services/home_service.dart';

/// uniapp `url` → dart 路由映射。未实现的入口保留占位路由。
const Map<String, String> _uniRouteMap = {
  '/pages/trouble/risk/riskanalysisobject': '/trouble/risk_analysis_object',
  '/pages/trouble/risk/riskanalysisunit': '/trouble/risk_analysis_unit',
  '/pages/trouble/risk/riskanalysisevent': '/trouble/risk_analysis_event',
  '/pages/trouble/risk/riskmanagemeasure': '/trouble/risk_manage_measure',
  '/pages/trouble/tasks/tasks': '/trouble/tasks',
  '/pages/trouble/record/record': '/trouble/record',
  '/pages/trouble/rectificat/rectificat': '/trouble/rectificat',
  '/pages/trouble/handle/handle': '/trouble/handle',
  '/pages/troublebbzrz/tasks/tasks': '/troublebbzrz/tasks',
  '/pages/troublebbzrz/record/record': '/troublebbzrz/record',
  '/pages/troublebbzrz/rectificat/rectificat': '/troublebbzrz/rectificat',
  '/pages/troublebbzrz/handle/handle': '/troublebbzrz/handle',
  '/pages/security/read/read': '/security/read',
  '/pages/security/emergency/emergency': '/security/emergency',
  '/pages/security/know/know': '/security/know',
  '/pages/security/commitment/commitment': '/security/commitment',
  '/pages/security/controls/controls': '/security/controls',
  '/pages/security/identify/identify': '/security/identify',
  '/pages/security/riskPoint/riskPoint': '/security/risk_point',
  '/pages/security/riskArea/riskArea': '/security/risk_area',
  '/pages/inspection/tasks/tasks': '/inspection/tasks',
  '/pages/jobTicketSq/zysq': '/ticket/apply',
  '/pages/jobTicket/jobTicket': '/ticket/list',
  '/pages/train/offlineTrain/offlineTrain': '/train/offline',
  '/pages/train/onlineLearn/trainingTask': '/train/task',
  '/pages/train/onlineLearn/onlineLearn': '/train/materials',
  '/pages/train/onlineLearnNew/onlineLearnNew': '/train/online',
  '/pages/train/brush/brush': '/train/brush',
  '/pages/train/test/test': '/train/test',
  '/pages/emergency/plan/plan': '/emergency/plan',
  '/pages/emergency/team/team': '/emergency/team',
  '/pages/emergency/material/material': '/emergency/material',
  '/pages/inOutRecord/peopleRecord': '/record/people',
  '/pages/inOutRecord/carRecord': '/record/car',
  '/pages/camera/camera': '/camera',
  '/pages/alarm/personnel/personnel': '/alarm/personnel',
  '/pages/alarm/indicators/indicators': '/alarm/indicators',
  '/pages/message/message': '/message',
};

class _MenuItem {
  const _MenuItem(this.name, this.icon, this.uniUrl);
  final String name;
  final IconData icon;
  final String uniUrl;
}

class _MenuGroup {
  const _MenuGroup(this.title, this.items);
  final String title;
  final List<_MenuItem> items;
}

const List<_MenuGroup> _menuData = [
  _MenuGroup('双重预防', [
    _MenuItem('风险分析对象', Icons.warning_amber_rounded,
        '/pages/trouble/risk/riskanalysisobject'),
    _MenuItem('风险分析单元', Icons.warning_amber_rounded,
        '/pages/trouble/risk/riskanalysisunit'),
    _MenuItem('风险分析事件', Icons.warning_amber_rounded,
        '/pages/trouble/risk/riskanalysisevent'),
    _MenuItem('风险管控措施', Icons.warning_amber_rounded,
        '/pages/trouble/risk/riskmanagemeasure'),
    _MenuItem('隐患任务', Icons.assignment, '/pages/trouble/tasks/tasks'),
    _MenuItem('隐患排查记录', Icons.fact_check, '/pages/trouble/record/record'),
    _MenuItem('隐患整改', Icons.build_circle,
        '/pages/trouble/rectificat/rectificat'),
    _MenuItem('隐患上报', Icons.report, '/pages/trouble/handle/handle'),
    _MenuItem('包保责任制任务', Icons.assignment,
        '/pages/troublebbzrz/tasks/tasks'),
    _MenuItem('包保排查记录', Icons.fact_check,
        '/pages/troublebbzrz/record/record'),
    _MenuItem('包保责任制整改', Icons.build_circle,
        '/pages/troublebbzrz/rectificat/rectificat'),
    _MenuItem('包保责任制上报', Icons.report,
        '/pages/troublebbzrz/handle/handle'),
  ]),
  _MenuGroup('安全风险分区分级', [
    _MenuItem('风险研判', Icons.analytics, '/pages/security/read/read'),
    _MenuItem('应急卡', Icons.emergency, '/pages/security/emergency/emergency'),
    _MenuItem('应知卡', Icons.info, '/pages/security/know/know'),
    _MenuItem('承诺卡', Icons.handshake, '/pages/security/commitment/commitment'),
    _MenuItem('管控清单', Icons.checklist, '/pages/security/controls/controls'),
    _MenuItem('辨识清单', Icons.search, '/pages/security/identify/identify'),
    _MenuItem('风险点台账', Icons.location_on,
        '/pages/security/riskPoint/riskPoint'),
    _MenuItem('风险分区台账', Icons.map, '/pages/security/riskArea/riskArea'),
  ]),
  _MenuGroup('电子巡检', [
    _MenuItem('巡检任务', Icons.checklist_rtl, '/pages/inspection/tasks/tasks'),
  ]),
  _MenuGroup('作业票', [
    _MenuItem('作业申请', Icons.assignment, '/pages/jobTicketSq/zysq'),
    _MenuItem('作业票', Icons.receipt_long, '/pages/jobTicket/jobTicket'),
  ]),
  _MenuGroup('培训考试管理', [
    _MenuItem('线下培训', Icons.school, '/pages/train/offlineTrain/offlineTrain'),
    _MenuItem('线上培训', Icons.laptop,
        '/pages/train/onlineLearnNew/onlineLearnNew'),
    _MenuItem('学习资料', Icons.menu_book,
        '/pages/train/onlineLearn/onlineLearn'),
    _MenuItem('在线刷题', Icons.quiz, '/pages/train/brush/brush'),
    _MenuItem('在线考试', Icons.edit_note, '/pages/train/test/test'),
  ]),
  _MenuGroup('应急演练', [
    _MenuItem('演练计划', Icons.event_note, '/pages/emergency/plan/plan'),
    _MenuItem('应急队伍', Icons.groups, '/pages/emergency/team/team'),
    _MenuItem('应急物资', Icons.inventory, '/pages/emergency/material/material'),
  ]),
  _MenuGroup('二道门记录', [
    _MenuItem('人员进出', Icons.person_pin, '/pages/inOutRecord/peopleRecord'),
    _MenuItem('车辆进出', Icons.directions_car, '/pages/inOutRecord/carRecord'),
  ]),
  _MenuGroup('视频监控', [
    _MenuItem('视频监控', Icons.videocam, '/pages/camera/camera'),
  ]),
  _MenuGroup('报警处理', [
    _MenuItem('人员定位', Icons.person_pin_circle,
        '/pages/alarm/personnel/personnel'),
    _MenuItem('监测报警', Icons.notification_important,
        '/pages/alarm/indicators/indicators'),
  ]),
];

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  List<String> _swipers = const [];
  int _unreadCount = 0;
  Map<String, String> _menuConfig = const {};
  Timer? _pollTimer;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _refreshUnread(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    await Future.wait([_loadBanner(), _refreshUnread(), _loadMenuConfig()]);
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _loadBanner() async {
    try {
      final list = await ref.read(homeServiceProvider).slideshow();
      if (!mounted) return;
      setState(() => _swipers = list);
    } catch (_) {}
  }

  Future<void> _refreshUnread() async {
    try {
      final body = await ref.read(homeServiceProvider).announcementPage(
            pageNo: 1,
            pageSize: 15,
            readFlag: 0,
          );
      final records = (body['records'] as List?) ?? const [];
      if (!mounted) return;
      setState(() => _unreadCount = records.length);
    } catch (_) {}
  }

  Future<void> _loadMenuConfig() async {
    try {
      final list = await ref.read(homeServiceProvider).appMenuConfig();
      final map = <String, String>{};
      for (final item in list) {
        final text = item['text']?.toString() ?? '';
        final value = item['value']?.toString() ?? '';
        if (text.isNotEmpty) map[text] = value;
      }
      if (!mounted) return;
      setState(() => _menuConfig = map);
    } catch (_) {}
  }

  bool _isMenuVisible(String name) {
    if (!_loaded) return true;
    final value = _menuConfig[name];
    if (value == null) return true;
    return value.contains('_1');
  }

  void _jump(String uniUrl) {
    final dartRoute = _uniRouteMap[uniUrl];
    if (dartRoute == null) return;
    context.push(dartRoute);
  }

  String _bannerUrl(String relative) {
    final host = ref.read(hostProvider);
    final base = host.isEmpty ? AppConfig.host : host;
    if (base.isEmpty) return '';
    return '$base/jeecg-boot//sys/common/static/$relative';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(
        title: const Text('安全生产信息化管理平台'),
        centerTitle: true,
        leading: IconButton(
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.mail_outline),
              if (_unreadCount > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          onPressed: () => context.push('/message'),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            _BannerCarousel(urls: _swipers.map(_bannerUrl).toList()),
            const SizedBox(height: 12),
            for (final group in _menuData)
              _GroupCard(
                group: group,
                visibleFilter: _isMenuVisible,
                onTap: _jump,
                primary: theme.colorScheme.primary,
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel({required this.urls});
  final List<String> urls;

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final PageController _pc = PageController();
  Timer? _t;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _BannerCarousel old) {
    super.didUpdateWidget(old);
    if (old.urls.length != widget.urls.length) {
      _index = 0;
      if (_pc.hasClients) _pc.jumpToPage(0);
      _startTimer();
    }
  }

  void _startTimer() {
    _t?.cancel();
    if (widget.urls.length <= 1) return;
    _t = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pc.hasClients) return;
      _index = (_index + 1) % widget.urls.length;
      _pc.animateToPage(
        _index,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.urls.isEmpty) {
      return Container(
        height: 160,
        color: Colors.white,
        alignment: Alignment.center,
        child: const Icon(Icons.image_outlined, size: 56, color: Colors.grey),
      );
    }
    return SizedBox(
      height: 160,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 15),
        child: Stack(
          children: [
            PageView.builder(
              controller: _pc,
              itemCount: widget.urls.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (ctx, i) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    widget.urls[i],
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, stack) => Container(
                      color: Colors.grey.shade200,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image_outlined,
                          color: Colors.grey),
                    ),
                  ),
                );
              },
            ),
            Positioned(
              bottom: 4,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i = 0; i < widget.urls.length; i++)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _index
                            ? Theme.of(context).colorScheme.primary
                            : Colors.white54,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.visibleFilter,
    required this.onTap,
    required this.primary,
  });

  final _MenuGroup group;
  final bool Function(String) visibleFilter;
  final void Function(String uniUrl) onTap;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final items =
        group.items.where((i) => visibleFilter(i.name)).toList(growable: false);
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFD8D8D8), width: 0.5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  group.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF333333),
                  ),
                ),
              ],
            ),
          ),
          GridView.count(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            crossAxisCount: 4,
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
            childAspectRatio: 0.85,
            children: [
              for (final it in items)
                InkWell(
                  onTap: () => onTap(it.uniUrl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(it.icon, size: 32, color: primary),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          it.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF666666),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
