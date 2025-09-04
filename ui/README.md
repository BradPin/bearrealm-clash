# ui

UI 元件與場景局部模組。

## 目前內容
- `PlayerPanel.tscn` + `PlayerPanel.gd`：
  - 顯示玩家名稱、隊伍（紅/藍）、區域數量摘要（library/hand/pile/front）、護盾與能量
  - 提供 `update_from_player(player)` 介面，由 `Match.gd` 呼叫以刷新

## BottomPanel（Match 場景）
- Action 按鈕：`BottomPanel/ActionArea/ActionButtons(Attack|Spell|EndTurn)`
- 手牌區：`BottomPanel/ActionArea/HandArea/HandCards`
- 訊息區：`BottomPanel/ActionArea/MessagePanel/MessageLabel`

目前 Attack 按鈕已串接「最小攻擊流程」（自動挑選第一張攻擊卡與第一個敵方目標並呼叫 `ActionSystem.resolve_attack`）。互動式卡片/目標選擇將在下一步加入。

## 待辦（下一步）
- 與 `Match.tscn` 的紅/藍隊容器整合（動態實例化 依 players 數量）
- 當前玩家高亮樣式、隊伍色條
