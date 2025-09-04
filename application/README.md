# application

用例層（Application Service）。協調 UI 與領域：
- `game_composer.gd`：組裝注入 EventBus、DecisionBroker、Match 與各系統
- `game_service.gd`：協調對戰流程（開始回合、推進回合、查詢當前玩家）

原則：
- 不實作領域規則；僅串接/協調
- 依賴抽象（未來可引入 ports 介面），避免直依賴具體 infra

## 近期更新
- `GameComposer`：
  - 注入 `TurnSystem / AttackSystem / DamageSystem / EffectResolver / Targeting` 到 `Match`
  - 於 `create_players_for_3v3()` 之後、初始化之前，為每位 `Player` 注入 `bus/card_db/match_ref`
- `GameService`：MVP 階段可提供自動決策（透過 DecisionBroker 回覆），日後可關閉改為互動式 UI
