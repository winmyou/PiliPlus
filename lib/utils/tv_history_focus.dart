/// 「我的」页第一条观看记录的焦点入口。
///
/// 电视/投影上用遥控器在侧栏按 OK 选中「我的」时，即使已经停在这一页，
/// 也通过它把焦点交到第一条观看记录上，省掉一路按方向键。
typedef MineHistoryFocusRequest = void Function();

MineHistoryFocusRequest? requestMineHistoryFocus;
