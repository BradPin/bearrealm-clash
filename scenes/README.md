# scenes

場景資源與腳本。MVP 聚焦於 `Match.tscn` 戰鬥場景。

## 目前內容
- `Match.tscn`：戰鬥場景骨架（頂部回合資訊、中間紅/藍隊容器，底部操作區待補）
 - `Match.tscn`：戰鬥場景骨架（頂部回合資訊、中間紅/藍隊容器，底部操作區已建立：`BottomPanel/ActionArea/ActionButtons(Attack|Spell|EndTurn)`、`HandArea/HandCards`、`MessagePanel/MessageLabel`）
- `Match.gd`：
  - 初始化 3v3 假設定（`Match.create_players_for_3v3` → `assign_teams_3v3` → `initialize_players_basic_decks`）
  - 動態依 `match_instance.players` 產生玩家面板（紅隊/藍隊，不寫死 3+3）
  - 不直接組裝 Domain；改呼叫 `application/GameComposer`、`GameService`
  - 事件訂閱：`draw.*`、`damage.resolved.*`、`attack.resolve.*` 觸發 UI 刷新
  - 接 `DecisionBroker.decision_requested`（MVP 可由 `GameService` 自動回覆，日後可切 UI）

## 待辦（下一步）
- 在 `Match.tscn` 補上 `BottomPanel/ActionArea/ActionButtons(Attack|Spell|EndTurn)` 與 `HandArea/HandCards`、`MessagePanel/MessageLabel`
 - 已完成：補上底部操作區節點樹（見上）
- 行動按鈕串接 `ActionSystem`（選牌→選目標→攻擊流程）
- 勝利條件 UI 顯示（接 `match.ended.on` 或對應 dot-notation 事件）
