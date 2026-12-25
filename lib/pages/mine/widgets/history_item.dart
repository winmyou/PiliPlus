import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/models_new/history/list.dart';
import 'package:PiliPlus/pages/history/widgets/item.dart' show onPushHistory;
import 'package:material_ui/material_ui.dart';

class MineHistoryItem extends StatefulWidget {
  const MineHistoryItem({
    super.key,
    required this.item,
    required this.onPop,
    this.focusNode,
  });

  final HistoryItemModel item;
  final VoidCallback onPop;
  final FocusNode? focusNode;

  @override
  State<MineHistoryItem> createState() => _MineHistoryItemState();
}

class _MineHistoryItemState extends State<MineHistoryItem> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final hasDuration = item.hasDuration;
    return InkWell(
      focusNode: widget.focusNode,
      borderRadius: Style.mdRadius,
      // 聚焦底色去掉，只用下面的绿框表示焦点
      focusColor: Colors.transparent,
      onFocusChange: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      onTap: () => onPushHistory(item).whenComplete(widget.onPop),
      child: Container(
        decoration: _focused
            ? BoxDecoration(
                borderRadius: Style.mdRadius,
                border: Border.all(color: const Color(0xFF00E676), width: 2),
              )
            : null,
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Stack(
              clipBehavior: .none,
              children: [
                NetworkImgLayer(
                  src: item.cover,
                  width: 180,
                  height: 110,
                ),
                if (hasDuration)
                  ...item.progressIndicator(ColorScheme.of(context)),
                ?item.label,
              ],
            ),
            const SizedBox(height: 8),
            Text(
              ' ${item.title}',
              maxLines: 2,
              overflow: .ellipsis,
              style: const TextStyle(height: 1.42, letterSpacing: 0.3),
            ),
          ],
        ),
      ),
    );
  }
}
