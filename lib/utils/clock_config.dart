import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 常驻时间显示的运行期配置。
///
/// 读取顺序（先找到哪个用哪个）：
///   1. `/storage/emulated/0/PiliPlus/clock.json`  公共目录，任何文件管理器都能改
///   2. `/storage/emulated/0/Android/data/<包名>/files/clock.json`  私有目录，需 ADB
///
/// 两个都不存在时，会尝试在公共目录生成模板；写不进去再退到私有目录。
/// 改完文件重启 App 生效，不需要重新打包。覆盖安装不会清除这两个位置的文件。
///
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

  /// 实际生效的配置文件路径，供排查用。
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
      final candidates = <File>[];

      Directory? priv;
      if (Platform.isAndroid) {
        priv = await getExternalStorageDirectory();
      } else {
        priv = await getApplicationSupportDirectory();
      }

      if (priv != null) {
        // /storage/emulated/0/Android/data/<pkg>/files -> /storage/emulated/0
        var root = priv.path;
        for (var i = 0; i < 4; i++) {
          root = p.dirname(root);
        }
        candidates.add(File(p.join(root, 'PiliPlus', 'clock.json')));
        candidates.add(File(p.join(priv.path, 'clock.json')));
      }

      File? target;
      for (final f in candidates) {
        if (f.existsSync()) {
          target = f;
          break;
        }
      }

      if (target == null) {
        // 首次运行：先尝试公共目录，失败再退私有目录
        for (final f in candidates) {
          try {
            await f.parent.create(recursive: true);
            await f.writeAsString(_sample, flush: true);
            target = f;
            break;
          } catch (_) {
            continue;
          }
        }
      }

      if (target == null) return;
      filePath = target.path;

      final raw = await target.readAsString();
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