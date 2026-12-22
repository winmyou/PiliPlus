import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// 播放屏显配置。
///
/// 安卓端通过 MediaStore 把配置文件放在公共目录：
///   /storage/emulated/0/Download/PiliPlus/overlay_config.txt
/// 不需要任何存储权限（文件由本应用创建，可读写），任何文件管理器都能看到、编辑。
/// 其他平台或通道失败时退回应用外部目录。
/// 每次进入播放页重新读取，改完重进播放页即生效。
class OverlayConfig {
  static bool enabled = true;
  static Color color = const Color(0xFF00FF00);
  static double fontSize = 16;
  static bool bold = true;
  static String position = 'top_left'; // top_left / top_right / top_center
  static double marginTop = 6;
  static double marginLeft = 12;
  static double marginRight = 12;
  static bool showPlayback = true;
  static bool showSystemTime = true;

  /// 实际生效的配置文件路径（供排查）
  static String? filePath;

  static const String _fileName = 'overlay_config.txt';
  static const MethodChannel _channel =
      MethodChannel('com.example.piliplus/overlay_config');

  static const String defaultContent = '''# PiliPlus 播放屏显配置
# 用任意文件管理器编辑本文件（位于 Download/PiliPlus/ 目录），
# 保存后重新进入播放页即生效，覆盖安装不会丢失。

# 总开关 true/false
enabled=true

# 文字颜色，RRGGBB 十六进制（不带#号），如 FFFFFF 白色、00FF00 绿色
color=00FF00

# 字号（像素）
font_size=16

# 是否加粗 true/false
bold=true

# 显示位置: top_left 左上 / top_right 右上 / top_center 顶部居中
position=top_left

# 边距（像素）：距顶部、距左、距右
margin_top=6
margin_left=12
margin_right=12

# 显示项开关 true/false
show_playback=true      # 当前播放时间 / 总时长
show_system_time=true   # 系统时间（秒级）
''';

  static Future<void> load() async {
    String? content;
    // 1) 安卓公共目录（MediaStore，无需权限）
    if (Platform.isAndroid) {
      try {
        final res = await _channel.invokeMethod<String>('ensure', {
          'name': _fileName,
          'relativeDir': 'PiliPlus',
          'default': defaultContent,
        });
        if (res != null && res.isNotEmpty) {
          filePath = res;
          content = await _channel.invokeMethod<String>('read', {
            'name': _fileName,
            'relativeDir': 'PiliPlus',
          });
        }
      } catch (_) {
        content = null;
      }
    }
    // 2) 兜底：应用外部目录
    if (content == null) {
      try {
        final dir = await getExternalStorageDirectory();
        final base = dir ?? await getApplicationDocumentsDirectory();
        final f = File('${base.path}/$_fileName');
        filePath = f.path;
        if (!await f.exists()) {
          await f.create(recursive: true);
          await f.writeAsString(defaultContent);
          return;
        }
        content = await f.readAsString();
      } catch (_) {
        return; // 读不到就用内置默认值，不影响播放
      }
    }
    try {
      _parse(content);
    } catch (_) {}
  }

  static void _parse(String content) {
    for (final raw in const LineSplitter().convert(content)) {
      final line = raw.split('#').first.trim();
      if (line.isEmpty || !line.contains('=')) continue;
      final i = line.indexOf('=');
      final k = line.substring(0, i).trim();
      final v = line.substring(i + 1).trim();
      switch (k) {
        case 'enabled':
          enabled = _b(v, enabled);
          break;
        case 'color':
          color = _c(v, color);
          break;
        case 'font_size':
          fontSize = _d(v, fontSize).clamp(8.0, 72.0);
          break;
        case 'bold':
          bold = _b(v, bold);
          break;
        case 'position':
          if (['top_left', 'top_right', 'top_center'].contains(v)) {
            position = v;
          }
          break;
        case 'margin_top':
          marginTop = _d(v, marginTop).clamp(0.0, 200.0);
          break;
        case 'margin_left':
          marginLeft = _d(v, marginLeft).clamp(0.0, 400.0);
          break;
        case 'margin_right':
          marginRight = _d(v, marginRight).clamp(0.0, 400.0);
          break;
        case 'show_playback':
          showPlayback = _b(v, showPlayback);
          break;
        case 'show_system_time':
          showSystemTime = _b(v, showSystemTime);
          break;
      }
    }
  }

  static bool _b(String v, bool old) =>
      v == 'true' ? true : (v == 'false' ? false : old);

  static double _d(String v, double old) => double.tryParse(v) ?? old;

  static Color _c(String v, Color old) {
    final hex = v.replaceFirst('#', '');
    if (hex.length == 6) {
      final i = int.tryParse('FF$hex', radix: 16);
      if (i != null) return Color(i);
    } else if (hex.length == 8) {
      final i = int.tryParse(hex, radix: 16);
      if (i != null) return Color(i);
    }
    return old;
  }
}
