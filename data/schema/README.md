# data/schema

此資料夾存放遊戲用到的 JSON Schema。MVP 階段重點為戰鬥設定、對戰狀態與事件/決策結構對齊 dot-notation。

## 現有 Schemas
- `effects.schema.json`：效果 DSL（既有）
- `context.schema.json`：效果解析上下文（既有）
- `condition.schema.json`：條件判斷（既有）
- `battle_config.schema.json`：對戰設定（新增）
  - `mode`（MVP：`"3v3"`）
  - `players[]`：`id/name/team/deck_spec{pool,counts,shuffle}`
  - `rules`：`mulligan.discard_top`、`start_hand`、`power`、`shield`
- `match_state.schema.json`：對戰狀態（新增）
  - `turn/current_player_idx/phase/state`
  - `players[]`：`id/name/team/power/shield/zones{hand,library,pile,front,void}`
  - `winner_team?`

## 命名方針
- 事件一律採用 dot-notation（例如：`attack.declare.on`、`damage.resolved.on`、`draw.on`）。
- 後續若補事件 payload schema，建議以 `events.attack.schema.json`、`events.damage.schema.json` 命名。

## 待辦（下一步）
- 定義 `events.attack.schema.json` 與 `events.damage.schema.json`（payload 結構）
- 定義 `decision.schema.json`（`DecisionBroker` 請求/回覆）
