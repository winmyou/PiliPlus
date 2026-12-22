import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 常驻时间显示的运行期配置。
///
/// 配置文件固定放在公共目录：
///   /storage/emulated/0/PiliPlus/clock.json
///
/// 任何文件管理器都能直接改，改完重启 App 生效，不需要重新打包。
/// 覆盖安装不会清除这个文件。
///
/// 旧版本可能把它写在应用私有目录（Android/data/包名/files/clock.json），
/// 启动时会自动迁移到公共目录，之后只认公共目录那一份。
///
/// 生成时机：启动时一次，启动 3 秒后一次，打开播放页时再一次。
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

  /// /storage/emulated/0/Android/data/<包名>/files
  static String? _privPath;

  static bool _ensured = false;

  static const String _sample = '''{
  "enabled": true,
  "top": 5,
  "fontSize": 14,
  "color": "#00E676",
  "align": "center"
}''';

  static File? get _publicFile => _root == null
      ? null
      : File(p.join(_root!, 'PiliPlus', 'clock.json'));

  static File? get _privateFile =>
      _privPath == null ? null : File(p.join(_privPath!, 'clock.json'));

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

      File? target = _publicFile;
      if (target == null || !target.existsSync()) {
        // 公共目录没有：如果私有目录有旧文件，迁移过来
        final old = _privateFile;
        if (old != null && old.existsSync()) {
          target = _migrate(old, _publicFile);
        }
        target ??= await ensureFile(force: true);
      }
      if (target == null || !target.existsSync()) return;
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

  /// 把旧文件内容写到公共目录，返回公共目录的文件；失败返回 null。
  static File? _migrate(File from, File? to) {
    if (to == null) return null;
    try {
      final dir = to.parent;
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      to.writeAsStringSync(from.readAsStringSync(), flush: true);
      return to;
    } catch (e) {
      debugPrint('clock.json migrate failed: $e');
      return null;
    }
  }

  /// 确保公共目录里的配置文件存在；已存在时直接返回它。
  /// 公共目录写不进去时不再往私有目录写，避免出现两份互相干扰。
  static Future<File?> ensureFile({bool force = false}) async {
    if (!force && _ensured) return null;
    _ensured = true;
    try {
      if (!await _resolveDirs()) return null;
      final pub = _publicFile;
      if (pub == null) return null;
      if (pub.existsSync()) {
        filePath = pub.path;
        return pub;
      }
      final dir = pub.parent;
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      pub.writeAsStringSync(_sample, flush: true);
      filePath = pub.path;
      return pub;
    } catch (e) {
      debugPrint('clock.json ensure failed: $e');
      return null;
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