# ZLPhotoBrowser 原图与多选限制方案

## 1. 背景
- 当前业务已把图片最大选择数开放到 100。
- 因后续处理链路的内存压力，原图模式下不适合超过 9 张。
- 现状中业务层把 `allowSelectOriginal = false`，导致原图入口被完全隐藏。

## 2. 目标
- 重新开放原图入口。
- 当满足「已选择原图 + 选择数量要超过 9 张」时，弹出二选一弹窗：
  - 确认：隐藏原图入口，关闭原图，允许继续按大上限选择（如 100）。
  - 取消：保留原图，回退/限制为最多 9 张。

## 3. 交互规则
- 触发条件：
  - 场景 A：原图已勾选，用户继续勾选第 10 张。
  - 场景 B：用户已选超过 9 张后，再去勾选原图。
- 弹窗文案（建议）：
  - 标题：可为空。
  - 内容：`超过9张不支持原图。`
  - 按钮 1（确认）：`确定`，执行“关闭并隐藏原图入口，继续多选”。
  - 按钮 2（取消）：`取消`，执行“保留原图，仅保留前 9 张选择”。

## 4. 核心设计

### 4.1 会话态放在 Nav 层
- 在 `ZLImageNavController` 增加会话状态（仅本次选图有效）：
  - `originalMaxCountWhenEnabled: Int = 9`
  - `forceHideOriginalOption: Bool = false`
  - `originalLimitAlertShowing: Bool = false`（防止重复弹窗）
- 原因：`Thumbnail` 与 `Preview` 两个控制器共用同一个 `nav`，状态一致性最好。

### 4.2 新增统一判断入口
- 新增一个统一方法（建议放 `ZLGeneralDefine.swift` 或 `ZLImageNavController` 扩展）：
  - 入参：`nav`、`sender`、`onAllowContinue`、`onRejectContinue`。
  - 逻辑：
    - 如果未勾选原图，直接允许继续。
    - 如果勾选原图且即将超过 9 张，弹二选一弹窗：
      - 确认：`nav.isSelectedOriginal = false`、`nav.forceHideOriginalOption = true`，回调允许继续。
      - 取消：保留原图；若当前已 > 9，裁剪为 9 张（按选中顺序保留前 9）；回调拒绝继续。

### 4.3 UI 刷新策略
- 原图入口隐藏条件统一改为：
  - `!allowSelectOriginal || !allowSelectImage || nav.forceHideOriginalOption`
- 原图标签显示条件统一改为：
  - `originalBtn.isSelected == true` 且有选中项。
- 弹窗回调后，两个页面都要调用各自刷新方法以同步 UI（按钮状态、底部栏、遮罩、计数）。

## 5. 具体修改点

### 5.1 配置入口（业务层）
- 你当前业务层两处强制关闭原图，需要先放开：
  - `Modules/SYEditBiz/SYEditBiz/Classes/Modules/PhotoBrowser/ViewModel/SYAlbumListViewModel.swift`
    - `presentToRecentAlbum` 内部设置。
    - `_presentAlbum` 内部设置。
- 建议改为 `allowSelectOriginal = true`，把“超过 9 张限制”下沉到 `ZLPhotoBrowser` 内部规则。

### 5.2 导航状态
- `Modules/ZLPhotoBrowser/Sources/General/ZLImageNavController.swift`
  - 增加本次会话状态字段（见 4.1）。

### 5.3 相册缩略图页
- `Modules/ZLPhotoBrowser/Sources/General/ZLThumbnailViewController.swift`
  - `originalPhotoClick()`：处理“已 > 9 张时点原图”的弹窗逻辑。
  - 单选/滑选增加图片前的路径（点击选中与滑动选中）：接入统一判断方法。
  - `originalBtn` 的 `isHidden` 逻辑改为读取 `nav.forceHideOriginalOption`。
  - `resetBottomToolBtnStatus()` 后保持原图状态同步。

### 5.4 大图预览页
- `Modules/ZLPhotoBrowser/Sources/General/ZLPhotoPreviewController.swift`
  - `originalPhotoClick()`：处理“已 > 9 张时点原图”。
  - `selectBtnClick()`：处理“原图已勾选时，选第 10 张”的拦截弹窗。
  - `resetSubviewStatus()`：原图入口隐藏规则同步为 `forceHideOriginalOption`。

### 5.5 弹窗与文案
- `Modules/ZLPhotoBrowser/Sources/General/ZLGeneralDefine.swift`
  - 使用现有 `showAlertController(...)` 组装二按钮弹窗即可，无需新增弹窗组件。
- `Modules/ZLPhotoBrowser/Sources/General/ZLLanguageDefine.swift`
  - 新增语言 key（建议）：
    - `originalNotSupportedOverLimit`
    - `keepOriginalLimitToNine`
  - 并在 `Sources/ZLPhotoBrowser.bundle/*/Localizable.strings` 增加对应文案。
  - 若本期只覆盖中英文，可先补 `zh-Hans`、`zh-Hant`、`en`，其余语言暂回退英文。

## 6. 边界与一致性
- 进入页面时如果已有历史选中并且 `isSelectedOriginal = true` 且数量 > 9：
  - 首次布局后建议立即触发一次校验弹窗，避免静默进入危险状态。
- 切换页面一致性：
  - `Thumbnail` 与 `Preview` 必须都读取/写回 `nav` 状态，不在 VC 内保留孤立布尔值。
- 防重入：
  - 弹窗未关闭时不要重复弹（`originalLimitAlertShowing`）。

## 7. 验证清单
- Case 1：最大可选 100，原图关闭，连续选到 100，行为与现状一致。
- Case 2：勾选原图后从 1 张选到第 10 张，出现弹窗：
  - 点确定：原图入口消失，继续可选到 100。
  - 点取消：保持原图，保持 9 张，不再增加。
- Case 3：先选 20 张再点原图，出现弹窗：
  - 点确定：原图关闭并隐藏，保持 20 张。
  - 点取消：保留原图，并裁剪到 9 张。
- Case 4：从预览页触发与从缩略图页触发，结果一致。
- Case 5：弹窗期间快速连点，不会叠弹窗，不会状态错乱。

## 8. 实施顺序建议
1. 先改业务入口为允许原图。
2. 增加 `nav` 会话状态。
3. 在 `Thumbnail`、`Preview` 两端接入统一限制方法。
4. 增加语言 key 与文案。
5. 手动走完整回归用例。

