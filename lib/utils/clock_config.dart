import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 常驻时间显示的运行期配置。
///
/// 读取顺序（先找到哪个用哪个）：
///   1. `/storage/emulated/0/PiliPlus/clock.json`  公共目录，任何文件管理器都能改
///   2. `/storage/emulated/0/Android/data/包名/files/clock.json`  私有目录
///
/// 两个都不存在时会尝试生成模板：启动时先试一次，启动 3 秒后再试一次，
/// 打开播放页时还会再试一次（那时权限一定已经就绪）。
/// 改完文件重启 App 生效。覆盖安装不会清除这两处的文件。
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

  /// /storage/emulated/0
  static String? _root;

  /// 应用外部私有目录，即 Android/data/包名/files
  static String? _privPath;

  static bool _ensured = false;

  static const String _sample = '''{
  "enabled": true,
  "top": 5,
  "fontSize": 14,
  "color": "#00E676",
  "align": "center"
}''';

  static List<File> _candidates() {
    final list = <File>[];
    final root = _root;
    if (root != null) {
      list.add(File(p.join(root, 'PiliPlus', 'clock.json')));
    }
    final priv = _privPath;
    if (priv != null) {
      list.add(File(p.join(priv, 'clock.json')));
    }
    return list;
  }

  /// 解析并记录公共目录 / 私有目录。
  static Future<bool> _resolveDirs() async {
    if (_root != null && _privPath != null) return true;
    try {
      final Directory? priv = Platform.isAndroid
          ? await getExternalStorageDirectory()
          : await getApplicationSupportDirectory();
      if (priv == null) return false;
      _privPath = priv.path;
      var root = priv.path;
      for (var i = 0; i < 4; i++) {
        root = p.dirname(root);
      }
      _root = root;
      return true;
    } catch (e) {
      debugPrint('clock.json resolve dirs error: $e');
      return false;
    }
  }

  static Future<void> load() async {
    try {
      if (!await _resolveDirs()) return;

      File? target;
      for (final f in _candidates()) {
        if (f.existsSync()) {
          target = f;
          break;
        }
      }
      target ??= await ensureFile(force: true);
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

  /// 确保配置文件存在；已有文件时直接返回它。
  /// [force] 为 true 时不看 [_ensured]，用于启动阶段。
  static Future<File?> ensureFile({bool force = false}) async {
    if (!force && _ensured) return null;
    _ensured = true;
    try {
      if (!await _resolveDirs()) return null;
      final candidates = _candidates();
      for (final f in candidates) {
        try {
          if (f.existsSync()) return f;
        } catch (_) {}
      }
      for (final f in candidates) {
        try {
          final dir = f.parent;
          if (!dir.existsSync()) {
            dir.createSync(recursive: true);
          }
          f.writeAsStringSync(_sample, flush: true);
          filePath = f.path;
          return f;
        } catch (e) {
          debugPrint('clock.json write failed: ${f.path} $e');
        }
      }
    } catch (e) {
      debugPrint('clock.json ensure error: $e');
    }
    return null;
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