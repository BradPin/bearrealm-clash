# domain/systems

核心系統模組：行動、攻擊、傷害、效果解析、回合與目標選取。

## 設計原則（abilities 自註冊）
- 卡牌、角色能力、狀態的 `abilities` 皆為通用機制；不需額外的集中式觸發器。
- abilities 在「進場/上手/新增狀態（0→X）」時註冊事件；在「離場/離手/移除狀態（X→0）」時退訂。
- 事件皆由實際行為處發的地方發出（例如抽牌事件在 `player.draw()` 內部）。

## 目前重點（MVP1）
- `attack_system.gd`：負責 `attack.*` 時間軸，必要時呼叫 `DamageSystem.resolve_damage()`。
- `damage_system.gd`：傷害事件流 `damage.start.on → damage.adjust.on → damage.reduce → damage.resolved.on → draw.on`，在 `reduce` 處理護盾。
- `effect_resolver.gd`：解析 DSL 並委派到對應系統（攻擊/傷害/狀態）。
- `turn_system.gd`：回合事件流 `phase.turn_start.* → phase.prepare.* → phase.action_start.* → phase.action_end.* → phase.turn_end.*`。

## 事件命名
- 一律採用 dot-notation：`attack.*`、`damage.*`、`draw.*`、`phase.*`。

## 備註
- `trigger_system.gd` 已移除；abilities 由各自生命週期註冊/退訂。
