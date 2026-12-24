/*
 * This file is part of PiliPlus
 *
 * Persistent overlay: always-on playback position + system clock,
 * independent of the control bar's show/hide animation.
 */

import 'dart:async' show Timer;

import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/utils/clock_config.dart';
import 'package:PiliPlus/utils/hms_format.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:intl/intl.dart' show DateFormat;

class PersistentClock extends StatefulWidget {
  const PersistentClock({
    super.key,
    required this.controller,
    this.color = const Color(0xFF00E676),
    this.fontSize = 14,
  });

  final PlPlayerController controller;
  final Color color;
  final double fontSize;

  @override
  State<PersistentClock> createState() => _PersistentClockState();
}

class _PersistentClockState extends State<PersistentClock> {
  static final DateFormat _clockFormat = DateFormat('HH:mm:ss');
  late String _now = _clockFormat.format(DateTime.now());
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // 打开播放页时再兜底生成一次配置文件
    ClockConfig.ensureFile();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final next = _clockFormat.format(DateTime.now());
      if (mounted && next != _now) {
        setState(() => _now = next);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final style = TextStyle(
        color: ClockConfig.color,
        fontSize: ClockConfig.fontSizeRx.value,
        fontWeight: FontWeight.w600,
        shadows: const [
          Shadow(blurRadius: 2, color: Color(0xCC000000)),
          Shadow(blurRadius: 6, color: Color(0x99000000)),
        ],
      );
      final pos = formatHms(widget.controller.position.value);
      final dur = formatHms(widget.controller.duration.value);
      final progress = dur == '0:00:00' ? pos : '$pos / $dur';
      return Text('$progress   $_now', style: style);
    });
  }
}
