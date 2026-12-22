import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// 常驻时间显示的运行期配置。
///
/// 首次启动会在 App 外部私有目录生成 `clock.json`：
/// `/storage/emulated/0/Android/data/<包名>/files/clock.json`
///
/// 用文件管理器（NP/MT）改这个文件后，重启 App 生效，不需要重新打包。
/// 字段说明：
///   enabled  : true/false，是否显示
///   top      : 距离画面顶部的像素，默认 5
///   fontSize : 字号，默认 14
///   color    : 颜色，"#00E676" 这种十六进制
///   align    : "center" / "left" / "right"，水平位置
class ClockConfig {
  static bool enabled = true;
  static double top = 5;
  static double fontSize = 14;
  static Color color = const Color(0xFF00E676);
  static String align = 'center';

  /// 配置文件绝对路径，供提示用。
  static String? filePath;

  static const String _sample = '''{
  "enabled": true,
  "top": 5,
  "fontSize": 14,
  "color": "#00E676",
  "align": "center"
}''';

  static Future<void> load() async {
    try {
      String? dir;
      if (Platform.isAndroid) {
        dir = (await getExternalStorageDirectory())?.path;
      } else {
        dir = (await getApplicationSupportDirectory()).path;
      }
      if (dir == null) return;
      final f = File('$dir/clock.json');
      filePath = f.path;
      if (!f.existsSync()) {
        await f.writeAsString(_sample, flush: true);
        return;
      }
      final raw = await f.readAsString();
      final m = jsonDecode(raw);
      if (m is! Map) return;
      if (m['enabled'] is bool) {
        enabled = m['enabled'] as bool;
      }
      if (m['top'] is num) {
        top = (m['top'] as num).toDouble();
      }
      if (m['fontSize'] is num) {
        fontSize = (m['fontSize'] as num).toDouble();
      }
      if (m['color'] is String) {
        color = _parseColor(m['color'] as String) ?? color;
      }
      if (m['align'] is String) {
        final a = (m['align'] as String).toLowerCase();
        if (a == 'left' || a == 'center' || a == 'right') {
          align = a;
        }
      }
    } catch (e) {
      debugPrint('clock.json load error: $e');
    }
  }

  static Color? _parseColor(String s) {
    var v = s.trim().replaceAll('#', '');
    if (v.length == 6) {
      v = 'FF$v';
    }
    final n = int.tryParse(v, radix: 16);
    if (n == null) return null;
    return Color(n);
  }
}