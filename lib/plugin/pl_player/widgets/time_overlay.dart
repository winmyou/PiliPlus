import 'dart:async';

import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/utils/overlay_config.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// 播放界面常驻屏显：当前播放时间/总时长、系统时间。
/// 样式由外部配置文件控制（Android/data/com.example.piliplus/files/overlay_config.txt），
/// 首次播放自动生成，可用文件管理器修改字号、颜色、边距、位置、显示项。
class PlayerTimeOverlay extends StatefulWidget {
  const PlayerTimeOverlay({required this.controller, super.key});

  final PlPlayerController controller;

  @override
  State<PlayerTimeOverlay> createState() => _PlayerTimeOverlayState();
}

class _PlayerTimeOverlayState extends State<PlayerTimeOverlay> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    // 每次进入播放页读取一次配置（不存在则创建默认）
    OverlayConfig.load().then((_) {
      if (mounted) setState(() {});
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  static String _fmtHMS(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static String _fmtDur(int seconds) {
    if (seconds <= 0) return '--:--';
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  static String _fmtClock(DateTime t, {bool withSeconds = false}) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mi = t.minute.toString().padLeft(2, '0');
    if (!withSeconds) return '$hh:$mi';
    return '$hh:$mi:${t.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (!OverlayConfig.enabled) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(child: Obx(() => _buildBody(context))),
    );
  }

  Widget _buildBody(BuildContext context) {
    final style = TextStyle(
      color: OverlayConfig.color,
      fontSize: OverlayConfig.fontSize,
      fontWeight: OverlayConfig.bold ? FontWeight.bold : FontWeight.normal,
      shadows: const [Shadow(color: Colors.black87, blurRadius: 2)],
    );
    final pos = widget.controller.position.value;
    final dur = widget.controller.duration.value;

    final leftGroup = <Widget>[
      if (OverlayConfig.showPlayback) ...[
        Text(_fmtHMS(pos), style: style),
        Text(' / ', style: style),
        Text(_fmtDur(dur), style: style),
      ],
    ];
    final sysText = OverlayConfig.showSystemTime
        ? Text(_fmtClock(_now, withSeconds: true), style: style)
        : const SizedBox.shrink();

    final top = MediaQuery.of(context).padding.top + OverlayConfig.marginTop;
    final Widget content;
    switch (OverlayConfig.position) {
      case 'top_right':
        content = Padding(
          padding: EdgeInsets.only(top: top, right: OverlayConfig.marginRight),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (leftGroup.where((w) => w is! SizedBox).isNotEmpty) ...[
                ...leftGroup,
                const SizedBox(width: 24),
              ],
              sysText,
            ],
          ),
        );
        break;
      case 'top_center':
        content = Padding(
          padding: EdgeInsets.only(top: top, left: OverlayConfig.marginLeft),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [...leftGroup, const SizedBox(width: 24), sysText],
          ),
        );
        break;
      default:
        content = Padding(
          padding: EdgeInsets.only(
            top: top,
            left: OverlayConfig.marginLeft,
            right: OverlayConfig.marginRight,
          ),
          child: Row(
            children: [
              ...leftGroup,
              Expanded(child: Align(alignment: Alignment.center, child: sysText)),
            ],
          ),
        );
    }

    return content;
  }
}
