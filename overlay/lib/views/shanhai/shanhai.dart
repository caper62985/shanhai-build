import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/services/shanhai_account.dart';
import 'package:fl_clash/views/shanhai.dart' as account_view;
import 'package:fl_clash/views/about.dart';
import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/shanhai_node_tree.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _bg = Color(0xFF1C1E1C), _card = Color(0xFF232523), _ink = Color(0xFFE9E7DD);
const _sub = Color(0xFF9A9C94), _green = Color(0xFFA8C5A0), _amber = Color(0xFFD9B566);

TextStyle _t(double size, [Color color = _ink, bool bold = false]) => TextStyle(
    fontSize: size, color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400);

Widget _box(Widget child, {bool active = false, VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: active ? _green : Colors.white10),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(18), child: child),
        ),
      ),
    );

/// Upstream runs PrismApp without Material localizations, so Material
/// widgets (TextField/FilledButton/...) throw and render as a grey box.
/// Provide them (plus a dark Theme) for every Shanhai page/dialog.
Widget _material(Widget child) => Localizations(
      locale: const Locale('zh'),
      delegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      child: Theme(
        data: ThemeData.dark(useMaterial3: true).copyWith(
          scaffoldBackgroundColor: _bg,
          colorScheme: const ColorScheme.dark(primary: _green, surface: _card),
        ),
        child: child,
      ),
    );

Widget _page(List<Widget> children) => _material(Material(
      color: _bg,
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.all(18), children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/shanhai_logo.webp',
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('山海', style: _t(19, _ink, true)),
              Text('世界在指尖', style: _t(12, _sub)),
            ]),
          ]),
          const SizedBox(height: 20),
          ...children,
        ]),
      ),
    ));

/// The first visible selector group is the one the user picks nodes in.
Group? _mainGroup(List<Group> groups) {
  for (final g in groups) {
    if (g.type == GroupType.Selector && g.hidden != true && g.name != 'GLOBAL') return g;
  }
  return null;
}

class ShanhaiHome extends ConsumerWidget {
  const ShanhaiHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(isStartProvider);
    final mode = ref.watch(patchClashConfigProvider.select((s) => s.mode));
    final group = _mainGroup(ref.watch(groupsProvider));
    final node = group == null ? null : ref.watch(selectedProxyNameProvider(group.name));
    final delay = node == null
        ? null
        : ref.watch(delayProvider(proxyName: node, testUrl: group!.testUrl));
    final info = ref.watch(currentProfileProvider)?.subscriptionInfo;

    Widget modeButton(String label, Mode value) => Expanded(
          child: TextButton(
            style: TextButton.styleFrom(backgroundColor: mode == value ? _ink : null),
            onPressed: () => ref.read(setupActionProvider.notifier).changeMode(value),
            child: Text(label, style: _t(15, mode == value ? _bg : _sub, true)),
          ),
        );

    return _page([
      Center(
        child: GestureDetector(
          onTap: () => ref.read(commonActionProvider.notifier).toggleRunning(),
          child: Container(
            width: 170,
            height: 170,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? _green : _card,
              border: Border.all(color: Colors.white10, width: 8),
            ),
            child: Text(on ? '已连接' : '未连接', style: _t(22, on ? _bg : _sub, true)),
          ),
        ),
      ),
      const SizedBox(height: 14),
      Center(child: Text(on ? '点大圆圈断开' : '点上面的大圆圈开始', style: _t(17, _ink, true))),
      const SizedBox(height: 18),
      _box(Column(children: [
        Row(children: [
          Text('当前节点', style: _t(13, _sub)),
          const Spacer(),
          Flexible(child: Text(node ?? '请先导入订阅', style: _t(15, _ink, true))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Text('速度', style: _t(13, _sub)),
          const Spacer(),
          Text(delay != null && delay > 0 ? '$delay ms · ${delay < 80 ? '很快' : delay < 200 ? '一般' : '较慢'}' : '未测速', style: _t(15, _green, true)),
        ]),
        const SizedBox(height: 12),
        Row(children: [modeButton('规则模式', Mode.rule), modeButton('全局模式', Mode.global)]),
      ])),
      if (info != null && info.total > 0) _traffic(info),
    ]);
  }

  Widget _traffic(SubscriptionInfo info) {
    const gb = 1024 * 1024 * 1024;
    final used = (info.upload + info.download) / gb;
    final total = info.total / gb;
    final expire = info.expire > 0
        ? DateTime.fromMillisecondsSinceEpoch(info.expire * 1000).toString().substring(0, 10)
        : '长期';
    return _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('已用流量 ${used.toStringAsFixed(0)} / ${total.toStringAsFixed(0)} GB',
          style: _t(16, _ink, true)),
      const SizedBox(height: 12),
      LinearProgressIndicator(
          value: (used / total).clamp(0.0, 1.0), color: _green, minHeight: 10),
      const SizedBox(height: 10),
      Text('还剩 ${(total - used).clamp(0, total).toStringAsFixed(0)} GB　到期：$expire', style: _t(12, _sub)),
    ]));
  }
}

const _regions = [
  ('🇯🇵', '日本', r'日本|🇯🇵|\bJP|Japan'),
  ('🇰🇷', '韩国', r'韩国|🇰🇷|\bKR|Korea'),
  ('🇺🇸', '美国', r'美国|🇺🇸|\bUS|United States'),
  ('🇸🇬', '新加坡', r'新加坡|狮城|🇸🇬|\bSG|Singapore'),
  ('🇭🇰', '中国香港', r'香港|🇭🇰|\bHK|Hong ?Kong'),
  ('🇨🇳', '中国台湾', r'台湾|🇹🇼|\bTW|Taiwan'),
];
bool _isResidentialNode(Proxy proxy) => RegExp(
  r'住宅|家宽|家庭宽带|residential|home[ _-]*broadband',
  caseSensitive: false,
).hasMatch(proxy.name);

bool _isPaidShanhaiAccount(ShanhaiAccount? account, Profile? profile) {
  if (account == null) return profile?.realLabel.contains('山海') ?? false;
  final plan = account.planName.trim().toLowerCase();
  if (plan.isEmpty || plan == '未提供套餐名称') {
    return profile?.realLabel.contains('山海') ?? false;
  }
  return !RegExp(r'免费|free|试用|trial').hasMatch(plan);
}


// Node page regression fixes: render interpolations and reserve bottom-nav scroll space.
class ShanhaiNodes extends ConsumerStatefulWidget {
  const ShanhaiNodes({super.key});
  @override
  ConsumerState<ShanhaiNodes> createState() => _ShanhaiNodesState();
}
class _ShanhaiNodesState extends ConsumerState<ShanhaiNodes> {
  String? _autoCountry;
  bool _testing = false;
  bool _refreshing = false;
  bool _autoEnabled = false;
  Timer? _autoTimer;
  Timer? _healthTimer;
  bool _paidAutoMode = false;
  Future<void> Function({bool force})? _autoTick;
  Future<void> Function()? _healthTick;

  void _setAutoEnabled(bool enabled) {
    if (_autoEnabled != enabled) setState(() => _autoEnabled = enabled);
    _autoTimer?.cancel();
    _healthTimer?.cancel();
    _autoTimer = null;
    _healthTimer = null;
    if (enabled) {
      _autoTimer = Timer.periodic(const Duration(minutes: 10), (_) {
        _autoTick?.call(force: false);
      });
      if (_paidAutoMode) {
        _healthTimer = Timer.periodic(const Duration(seconds: 15), (_) {
          _healthTick?.call();
        });
      }
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _healthTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshSubscription() async {
    if (!ref.read(shanhaiAccountProvider).hasStoredAuth) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先登录山海会员账号。')));
      return;
    }
    setState(() => _refreshing = true);
    await ref.read(shanhaiAccountProvider.notifier).refresh();
    if (!mounted) return;
    final state = ref.read(shanhaiAccountProvider);
    setState(() => _refreshing = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
      state.subscriptionImportStatus ?? state.error ?? (state.loading ? '正在刷新订阅…' : '订阅刷新完成。')
    )));
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(groupsProvider);
    final accountState = ref.watch(shanhaiAccountProvider);
    final group = _mainGroup(groups);
    if (group == null) return _page([
      Text('还没有可用节点，请先登录山海会员并同步订阅。', style: _t(15, _sub)),
      FilledButton.icon(onPressed: _refreshing ? null : _refreshSubscription,
        icon: const Icon(Icons.refresh), label: const Text('刷新订阅')),
    ]);

    final now = ref.watch(selectedProxyNameProvider(group.name)) ?? '';
    // Only Selector groups can be explicitly switched. URL-test groups stay
    // selectable as a whole; their internal nodes must not be targeted directly.
    final selectorNames = {
      for (final g in groups)
        if (g.type == GroupType.Selector) g.name,
    };
    final groupMembers = {for (final g in groups) g.name: [for (final p in g.all) p.name]};

    // Traverse only the active selector tree; do not collapse entries by
    // server address, domain, SNI, port or UUID. Keep original node names.
    final selectableNames = collectSelectableNodeNames(
      root: group.name,
      groupMembers: groupMembers,
      selectorGroups: selectorNames,
    );
    final proxyByName = <String, Proxy>{};
    for (final g in groups) {
      for (final p in g.all) {
        proxyByName.putIfAbsent(p.name, () => p);
      }
    }
    final nodes = <Proxy>[
      for (final name in selectableNames)
        if (proxyByName[name] != null) proxyByName[name]!,
    ];
    int? delayOf(Proxy p) {
      final d = ref.watch(delayProvider(proxyName: p.name, testUrl: group.testUrl));
      return d != null && d > 0 ? d : null;
    }

    Future<void> select(String name) async {
      final path = selectorPathForNode(root: group.name, node: name,
        groupMembers: groupMembers, selectorGroups: selectorNames);
      if (path == null || path.isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('节点 $name 当前不在可切换分组中。')));
        return;
      }
      final action = ref.read(proxiesActionProvider.notifier);
      for (var i = path.length - 1; i >= 0; i--) {
        final target = i == path.length - 1 ? name : path[i + 1];
        await action.changeProxy(groupName: path[i], proxyName: target);
      }
    }

    String? countryOf(String name) {
      for (final region in _regions) {
        if (RegExp(region.$3, caseSensitive: false).hasMatch(name)) return region.$2;
      }
      return null;
    }
    final residential = nodes.where(_isResidentialNode).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final ordinary = nodes.where((p) => !_isResidentialNode(p)).toList();

    Future<void> runSpeedTest() async {
      setState(() => _testing = true);
      await ref.read(proxiesActionProvider.notifier).delayTest(nodes, group.testUrl);
      if (!mounted) return;
      setState(() => _testing = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('节点测速完成。')));
    }

    final paidAuto = _isPaidShanhaiAccount(accountState.account, ref.watch(currentProfileProvider));
    _paidAutoMode = paidAuto;

    Future<void> runAutoSelection({bool force = false, bool quiet = false}) async {
      if (!_autoEnabled && !force) return;
      final country = paidAuto ? _autoCountry : null;
      final candidates = paidAuto
          ? nodes.where((p) => countryOf(p.name) == country).toList()
          : nodes;
      if (candidates.isEmpty) {
        if (!quiet && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(paidAuto ? (country == null ? '请先选择自动优选国家。' : '${country} 暂无可优选节点。') : '当前没有可优选节点。')));
        }
        return;
      }
      if (_testing) return;
      if (mounted) setState(() => _testing = true);
      try {
        await ref.read(proxiesActionProvider.notifier).delayTest(candidates, group.testUrl);
        if (!mounted) return;
        int latency(Proxy p) {
          final value = ref.read(delayProvider(proxyName: p.name, testUrl: group.testUrl));
          return value != null && value > 0 ? value : 1 << 30;
        }
        final ranked = [...candidates]..sort((a, b) => latency(a).compareTo(latency(b)));
        final best = ranked.first;
        final bestDelay = latency(best);
        if (bestDelay == 1 << 30) {
          if (!quiet) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(paidAuto ? '${country} 节点测速均未成功，请稍后重试。' : '节点测速均未成功，请稍后重试。')));
          }
          return;
        }
        final currentIsCandidate = candidates.any((p) => p.name == now);
        final currentDelay = currentIsCandidate && now.isNotEmpty
            ? ref.read(delayProvider(proxyName: now, testUrl: group.testUrl))
            : null;
        final shouldSwitch = shouldSwitchAutoNode(
          currentDelay: currentDelay,
          bestDelay: bestDelay,
          currentIsCandidate: currentIsCandidate,
          force: force,
        );
        if (shouldSwitch && best.name != now) {
          await select(best.name);
          if (!mounted) return;
          if (!quiet) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('已切换最快节点：${best.name}（${bestDelay} ms）')));
          }
        } else if (!quiet) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('当前节点已足够快，无需切换（当前 ${currentDelay ?? '--'} ms，最快 ${bestDelay} ms）')));
        }
      } finally {
        if (mounted) setState(() => _testing = false);
      }
    }

    _autoTick = ({bool force = false}) => runAutoSelection(force: force, quiet: true);
    _healthTick = () async {
      if (!_paidAutoMode || !_autoEnabled || _testing || now.isEmpty) return;
      final current = proxyByName[now];
      if (current == null) {
        final tick = _autoTick;
        if (tick != null) await tick(force: true);
        return;
      }
      var probeFailed = false;
      setState(() => _testing = true);
      try {
        await ref.read(proxiesActionProvider.notifier).delayTest([current], group.testUrl);
      } catch (_) {
        probeFailed = true;
      } finally {
        if (mounted) setState(() => _testing = false);
      }
      if (!mounted) return;
      final currentDelay = ref.read(delayProvider(proxyName: now, testUrl: group.testUrl));
      if (probeFailed || currentDelay == null || currentDelay <= 0) {
        final tick = _autoTick;
        if (tick != null) await tick(force: true);
      }
    };

    ref.listen<int?>(
      delayProvider(proxyName: now, testUrl: group.testUrl),
      (previous, next) {
        if (_autoEnabled && ((next != null && next <= 0) || (previous != null && next == null))) {
          _autoTick?.call(force: true);
        }
      },
    );

    Future<void> autoSelectOnce() async {
      if (!_autoEnabled) _setAutoEnabled(true);
      await runAutoSelection(force: true);
    }

    final unknownNodes = ordinary.where((p) => countryOf(p.name) == null).toList();
    final unknownLabels = <String, String>{
      for (var i = 0; i < unknownNodes.length; i++)
        unknownNodes[i].name: '节点 ${String.fromCharCode(65 + (i % 26))}${i >= 26 ? (i ~/ 26) : ''}',
    };

    Widget nodeCard(Proxy proxy) {
      final delay = delayOf(proxy);
      final country = countryOf(proxy.name);
      final shownName = country == null ? '${unknownLabels[proxy.name]} · ${proxy.name}' : proxy.name;
      return _box(Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(shownName, style: _t(14, proxy.name == now ? _green : _ink, true)),
          if (country != null) Text(country, style: _t(11, _sub)),
        ])),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (proxy.name == now)
              Text('当前使用', style: _t(11, _green, true)),
            Text(
              delay == null || delay <= 0 ? '--' : '$delay ms',
              style: _t(13, (delay ?? 0) > 100 ? _amber : _green, true),
            ),
          ],
        ),
      ]), active: proxy.name == now, onTap: () => select(proxy.name));
    }

    final countryChoices = <String>{
      for (final p in nodes) if (countryOf(p.name) != null) countryOf(p.name)!,
    }.toList()..sort();

    return _page([
      Text('选节点', style: _t(20, _ink, true)),
      Text('共 ${nodes.length} 个订阅节点 · 不按入口地址、端口或 SNI 合并', style: _t(12, _sub)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: _testing ? null : runSpeedTest,
          icon: const Icon(Icons.speed), label: Text(_testing ? '测速中…' : '测速全部节点'))),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton.icon(
          onPressed: _refreshing || accountState.loading ? null : _refreshSubscription,
          icon: const Icon(Icons.refresh), label: Text(_refreshing ? '刷新中…' : '刷新订阅'))),
      ]),
      _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('自动优选', style: _t(16, _ink, true)),
        const SizedBox(height: 8),
        if (!_isPaidShanhaiAccount(accountState.account, ref.watch(currentProfileProvider))) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('自动优选最快节点', style: _t(14, _ink, true)),
            subtitle: Text('在全部节点中测速并自动切换最快节点', style: _t(12, _sub)),
            value: _autoEnabled,
            onChanged: _testing ? null : (v) {
              _setAutoEnabled(v);
              if (v) runAutoSelection();
            },
          ),
        ] else ...[
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: countryChoices.isEmpty ? null : () async {
            final selected = await showModalBottomSheet<String>(
              context: context,
              backgroundColor: _card,
              showDragHandle: true,
              builder: (sheetContext) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('选择国家 / 地区', style: _t(17, _ink, true)),
                    ),
                    for (final country in countryChoices)
                      ListTile(
                        title: Text(country, style: _t(15, _ink)),
                        trailing: _autoCountry == country
                            ? const Icon(Icons.check, color: _green) : null,
                        onTap: () => Navigator.pop(sheetContext, country),
                      ),
                  ],
                ),
              ),
            );
            if (selected != null && mounted) {
              setState(() => _autoCountry = selected);
              _setAutoEnabled(true);
              await runAutoSelection(force: true);
            }
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              Expanded(child: Text(_autoCountry ?? '选择国家 / 地区',
                  style: _t(14, _autoCountry == null ? _sub : _ink))),
              const Icon(Icons.expand_more, color: _sub),
            ]),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('每 10 分钟自动优选', style: _t(14, _ink, true)),
          subtitle: Text('仅当最快节点比当前节点快 100ms 以上才切换', style: _t(12, _sub)),
          value: _autoEnabled,
          onChanged: _testing ? null : (v) {
            _setAutoEnabled(v);
            if (v) runAutoSelection(force: true);
          },
        ),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: _testing ? null : autoSelectOnce,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('立即测速并启用自动优选'))),
        ],
      ])),
      Text('全部节点', style: _t(17, _ink, true)),
      Text('未识别国家的节点也会显示，并按节点 A、节点 B 编号。', style: _t(12, _sub)),
      for (final proxy in ordinary) nodeCard(proxy),
      if (residential.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text('住宅节点', style: _t(17, _ink, true)),
        Text('住宅 IP 失败请刷新订阅。', style: _t(12, _sub)),
        for (final proxy in residential) nodeCard(proxy),
      ],
      if (nodes.isEmpty) Text('当前账号订阅中没有可用节点。', style: _t(14, _sub)),
      const SizedBox(height: 100), // Keep the final node clear of the bottom navigation.
    ]);
  }
}

Widget _title(String title, String hint) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: _t(20, _ink, true)),
        Text(hint, style: _t(12, _sub)),
      ]),
    );

Widget _switch(String title, String hint, bool value, ValueChanged<bool> onChanged) =>
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: _t(16, _ink, true)),
      subtitle: Text(hint, style: _t(12, _sub)),
      activeTrackColor: _green,
      value: value,
      onChanged: onChanged,
    );

class _Set {
  _Set(this.name, this.domains, this.region, [List<int>? ids]) : ids = ids ?? [];
  String name;
  List<String> domains;
  String region; // a region label, '直连' or '自动优选'
  List<int> ids;

  Map<String, Object> toJson() => {'n': name, 'd': domains, 'r': region, 'i': ids};
  static _Set fromJson(Map<String, dynamic> j) => _Set(j['n'] as String,
      List<String>.from(j['d'] as List), j['r'] as String, List<int>.from(j['i'] as List));
}

class ShanhaiRules extends ConsumerStatefulWidget {
  const ShanhaiRules({super.key});

  @override
  ConsumerState<ShanhaiRules> createState() => _ShanhaiRulesState();
}

class _ShanhaiRulesState extends ConsumerState<ShanhaiRules> {
  static const _key = 'shanhai_sets', _customKey = 'shanhai_custom';
  List<_Set> _sets = [];
  bool _custom = true, _loaded = false, _preview = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (!mounted) return;
    setState(() {
      _custom = prefs.getBool(_customKey) ?? true;
      if (raw != null) {
        _sets = [for (final j in jsonDecode(raw) as List) _Set.fromJson(j as Map<String, dynamic>)];
      }
      _loaded = true;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode([for (final s in _sets) s.toJson()]));
    await prefs.setBool(_customKey, _custom);
  }

  String? _target(String region) {
    if (region == '直连') return 'DIRECT';
    final groups = ref.read(groupsProvider);
    final main = _mainGroup(groups);
    if (main == null) return null;
    if (region == '自动优选') return main.name;
    final pattern = _regions.where((r) => r.$2 == region).firstOrNull?.$3;
    if (pattern == null) return null;
    final re = RegExp(pattern, caseSensitive: false);
    return main.all.where((p) => re.hasMatch(p.name)).firstOrNull?.name;
  }

  /// Rewrites the rules of one set; a set with no usable target gets none.
  void _apply(_Set set) {
    final rules = ref.read(globalRulesProvider.notifier);
    if (set.ids.isNotEmpty) rules.delAll([...set.ids]);
    set.ids = [];
    final target = _custom ? _target(set.region) : null;
    if (target == null) return;
    for (final domain in set.domains) {
      final id = snowflake.id;
      set.ids.add(id);
      rules.put(Rule(
          id: id, ruleAction: RuleAction.DOMAIN_SUFFIX, content: domain, ruleTarget: target));
    }
  }

  Future<void> _edit([_Set? old]) async {
    final name = TextEditingController(text: old?.name);
    final sites = TextEditingController(text: old?.domains.join('\n'));
    var region = old?.region ?? '自动优选';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => _material(StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(old == null ? '新建分组' : '修改分组'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: '名称')),
              TextField(
                  controller: sites,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: '网站（每行一个）')),
              DropdownButton<String>(
                isExpanded: true,
                value: region,
                items: [
                  for (final r in ['自动优选', '直连', for (final x in _regions) x.$2])
                    DropdownMenuItem(value: r, child: Text(r)),
                ],
                onChanged: (v) => setLocal(() => region = v!),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('保存')),
          ],
        ),
      )),
    );
    final domains = sites.text
        .toLowerCase()
        .split(RegExp(r'[\s,，]+'))
        .map((e) => e.contains('://') ? Uri.tryParse(e)?.host ?? '' : e.split('/').first)
        .where((e) => RegExp(r'^[a-z0-9.-]+\.[a-z0-9-]+$').hasMatch(e))
        .toList();
    if (ok != true || !mounted || name.text.trim().isEmpty) return;
    setState(() {
      final set = old ?? _Set('', [], region);
      if (old == null) _sets.add(set);
      set
        ..name = name.text.trim()
        ..domains = domains
        ..region = region;
      _apply(set);
    });
    await _save();
  }

  List<_Set> _decodeImport(String source) {
    final decoded = jsonDecode(source);
    final raw = decoded is List ? decoded : (decoded is Map ? (decoded['groups'] ?? decoded['sets']) : null);
    if (raw is! List) throw const FormatException('需要分组数组，或包含 groups / sets 的对象。');
    final result = <_Set>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final name = (item['name'] ?? item['n'] ?? '').toString().trim();
      final value = item['domains'] ?? item['domain'] ?? item['d'] ?? const [];
      final domains = value is List ? value.map((e) => e.toString().trim().toLowerCase()).where((e) => e.isNotEmpty).toList() : value.toString().split(RegExp(r'[\\s,，]+')).where((e) => e.isNotEmpty).toList();
      final region = (item['region'] ?? item['出口'] ?? item['r'] ?? '自动优选').toString().trim();
      if (name.isNotEmpty) result.add(_Set(name, domains, region.isEmpty ? '自动优选' : region));
    }
    if (result.isEmpty) throw const FormatException('没有识别到有效分组。');
    return result;
  }

  Future<void> _importRules() async {
    final controller = TextEditingController();
    List<_Set>? preview;
    String? error;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _material(StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('高级导入'),
          content: SizedBox(width: double.maxFinite, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('粘贴已有分组内容。先预览名称、域名和出口，确认无误后再导入。'),
            TextButton(onPressed: () { controller.text = '{\"groups\":[{\"name\":\"AI 分组\",\"domains\":[\"openai.com\",\"chatgpt.com\"],\"region\":\"美国\"}]}'; setLocal(() { preview = null; error = null; }); }, child: const Text('填入示例')),
            TextField(controller: controller, minLines: 5, maxLines: 9, decoration: const InputDecoration(labelText: '粘贴导入内容')),
            if (error != null) Text(error!, style: const TextStyle(color: Colors.redAccent)),
            if (preview != null) Text('预览分组数：' + preview!.length.toString(), style: _t(13, _green, true)),
            if (preview != null) for (final item in preview!) Text(item.name + ' · ' + item.domains.join('、') + ' · ' + item.region, style: _t(11, _sub)),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('取消')),
            TextButton(onPressed: () { try { final parsed = _decodeImport(controller.text); setLocal(() { preview = parsed; error = null; }); } catch (e) { setLocal(() { preview = null; error = '格式错误：' + e.toString(); }); } }, child: const Text('预览内容')),
            FilledButton(onPressed: preview == null ? null : () => Navigator.pop(dialogContext, true), child: const Text('确认导入')),
          ],
        ),
      )),
    );
    if (confirmed == true && mounted) {
      try {
        final imported = _decodeImport(controller.text);
        setState(() { for (final item in imported) { final old = _sets.where((s) => s.name == item.name).firstOrNull; if (old == null) { _sets.add(item); _apply(item); } else { old..domains = item.domains..region = item.region; _apply(old); } } });
        await _save();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('导入完成：' + imported.length.toString() + ' 个分组')));
      } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('导入失败：' + e.toString()))); }
    }
    controller.dispose();
  }
  void _addAi() {
    setState(() {
      final set = _Set('🤖 AI 组',
          ['openai.com', 'chatgpt.com', 'claude.ai', 'anthropic.com', 'gemini.google.com'], '美国');
      _sets.add(set);
      _apply(set);
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(patchClashConfigProvider.select((s) => s.mode));
    final lan = ref.watch(networkSettingProvider.select((s) => s.bypassPrivateRoute));
    ref.watch(groupsProvider);
    ref.watch(globalRulesProvider);
    final paid = _isPaid(ref.watch(currentProfileProvider)) && !_preview;

    return _page([
      _title('分流规则', '一般不用改；有特殊网站再填'),
      _box(Column(children: [
        _switch('规则模式', '国内网站直连，国外网站走节点', mode == Mode.rule,
            (v) => ref.read(setupActionProvider.notifier).changeMode(v ? Mode.rule : Mode.global)),
        _switch('自定义规则', '使用下面的分组和网站', _custom, (v) {
          if (!_loaded) return;
          setState(() {
            _custom = v;
            _sets.forEach(_apply);
          });
          _save();
        }),
        _switch(
            '局域网直连',
            '打印机、路由器等不走节点（重新连接后生效）',
            lan,
            (v) => ref
                .read(networkSettingProvider.notifier)
                .update((s) => s.copyWith(bypassPrivateRoute: v))),
      ])),
      _planTabs(_preview, (v) => setState(() => _preview = v)),
      if (!paid) _box(Text('常用分组是付费功能，开通后出现', style: _t(14, _sub))),
      if (paid && _loaded) ...[
        for (final set in _sets)
          _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(set.name, style: _t(16, _ink, true))),
              TextButton(onPressed: () => _edit(set), child: const Text('修改')),
              TextButton(
                onPressed: () {
                  if (set.ids.isNotEmpty) {
                    ref.read(globalRulesProvider.notifier).delAll([...set.ids]);
                  }
                  setState(() => _sets.remove(set));
                  _save();
                },
                child: const Text('删除'),
              ),
            ]),
            Text(set.domains.join('、'), style: _t(12, _sub)),
            Wrap(spacing: 8, children: [
              for (final r in ['自动优选', '直连', for (final x in _regions) x.$2])
                if (_target(r) != null)
                  ChoiceChip(
                    label: Text(r),
                    selected: set.region == r,
                    selectedColor: _green,
                    onSelected: (_) {
                      setState(() {
                        set.region = r;
                        _apply(set);
                      });
                      _save();
                    },
                  ),
            ]),
          ])),
        if (!_sets.any((s) => s.name.contains('AI')))
          TextButton(onPressed: _addAi, child: const Text('添加 AI 分组预设')),
        OutlinedButton.icon(onPressed: _importRules, icon: const Icon(Icons.file_upload_outlined), label: const Text('导入规则')),
        FilledButton(onPressed: () => _edit(), child: const Text('新建分组')),
      ],
    ]);
  }
}

/// Placeholder until a server reports the plan: 山海 subscriptions count as paid.
bool _isPaid(Profile? p) => p?.realLabel.contains('山海') ?? false;

Widget _planTabs(bool preview, ValueChanged<bool> onChanged) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('当前版本')),
          ButtonSegment(value: true, label: Text('免费版预览')),
        ],
        selected: {preview},
        onSelectionChanged: (v) => onChanged(v.first),
      ),
    );

class ShanhaiMine extends ConsumerWidget {
  const ShanhaiMine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountState = ref.watch(shanhaiAccountProvider);
    final account = accountState.account;
    final profile = ref.watch(currentProfileProvider);
    final planName = account?.planName ??
        (profile == null ? '免费版' : profile.realLabel);
    final expiry = account == null || account.expire <= 0
        ? '—'
        : DateTime.fromMillisecondsSinceEpoch(account.expire * 1000)
            .toLocal()
            .toString()
            .substring(0, 10);
    final usedBytes = account == null ? 0 : account.upload + account.download;
    final totalBytes = account?.total ?? 0;

    Future<void> refreshAccount() async {
      await ref.read(shanhaiAccountProvider.notifier).refresh();
      if (!context.mounted) return;
      final latest = ref.read(shanhaiAccountProvider);
      final message = latest.error ??
          latest.subscriptionImportStatus ??
          (latest.account != null
              ? '套餐、流量与订阅已刷新。'
              : '刷新失败，请重新登录后重试。');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }

    return _page([
      Text('我的', style: _t(22, _ink, true)),
      const SizedBox(height: 14),
      _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('当前套餐 · $planName', style: _t(17, _ink, true)),
        if (account != null) ...[
          const SizedBox(height: 8),
          Text('到期时间：$expiry', style: _t(13, _sub)),
          const SizedBox(height: 12),
          Row(children: [
            Text('已用流量', style: _t(13, _sub)),
            const Spacer(),
            Text(
              '${_formatMineBytes(usedBytes)} / ${totalBytes > 0 ? _formatMineBytes(totalBytes) : '总量暂不可用'}',
              style: _t(13, _ink, true),
            ),
          ]),
          if (totalBytes > 0) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (usedBytes / totalBytes).clamp(0.0, 1.0),
              color: _green,
              minHeight: 8,
            ),
          ],
        ] else if (accountState.loading) ...[
          const SizedBox(height: 8),
          Text('正在读取会员套餐与流量…', style: _t(13, _sub)),
        ] else if (accountState.error != null) ...[
          const SizedBox(height: 8),
          Text(accountState.error!, style: _t(13, _amber)),
        ] else
          const SizedBox.shrink(),
        if (accountState.subscriptionImportStatus != null) ...[
          const SizedBox(height: 8),
          Text(accountState.subscriptionImportStatus!, style: _t(12, _sub)),
        ],
      ])),
      if (accountState.hasStoredAuth)
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: accountState.loading ? null : refreshAccount,
            icon: accountState.loading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            label: Text(accountState.loading ? '正在刷新套餐、流量与订阅…' : '刷新订阅与流量'),
          ),
        ),
      _box(
        Row(children: [
          const Icon(Icons.workspace_premium_outlined, color: _green, size: 27),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(accountState.hasStoredAuth ? '会员中心' : '会员中心 / 登录',
                  style: _t(17, _ink, true)),
              const SizedBox(height: 4),
              Text(
                account?.email ??
                    (accountState.hasStoredAuth
                        ? (accountState.error ?? '已登录，正在同步账号订阅')
                        : '登录山海账号，自动获取并同步订阅'),
                style: _t(13, _sub),
              ),
            ],
          )),
          const Icon(Icons.chevron_right, color: _sub),
        ]),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const account_view.ShanhaiView(),
          ),
        ),
      ),
      _box(
        Row(children: [
          const Icon(Icons.info_outline, color: _sub, size: 25),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('关于', style: _t(17, _ink, true)),
              const SizedBox(height: 4),
              Text('软件说明、使用须知与开源声明', style: _t(13, _sub)),
            ],
          )),
          const Icon(Icons.chevron_right, color: _sub),
        ]),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AboutView()),
        ),
      ),
    ]);
  }
}

String _formatMineBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(value >= 10 ? 1 : 2)} ${units[unit]}';
}
