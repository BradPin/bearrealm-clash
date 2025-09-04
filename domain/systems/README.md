# domain/systems

核心系統模組：行動、傷害、效果解析、觸發、回合與目標選取。

## 目前重點變更（MVP1）
- `action_system.gd`：
  - 攻擊流程改為 dot-notation 事件（`attack.declare.* → attack.targeted.* → attack.react.on → attack.hit.* → attack.resolve.on`）。
  - 應戰（counter）會遞迴呼叫 `resolve_attack` 開啟新的攻擊時間軸。
  - 承傷統一交由 `DamageSystem.resolve_attack`，護盾不在此處結算。
- `damage_system.gd`：
  - 事件改為 `damage.start.on → damage.adjust.on → damage.reduce → damage.resolved.on → draw.on`。
  - 在 `damage.reduce` 階段處理護盾吸收並回報 `absorbed/shield_after`。
- `effect_resolver.gd`：維持既有 DSL 解析，攻擊/傷害委派至對應系統。

## 事件命名
- 一律採用 dot-notation：`attack.*`、`damage.*`、`draw.*`。

## 待辦（下一步）
- `action_system.gd`：將行動按鈕串接（Game 場景）
- `trigger_system.gd`：補齊與新事件命名對齊的介面
