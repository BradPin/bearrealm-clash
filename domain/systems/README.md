# domain/systems

核心系統模組：行動、攻擊、傷害、效果解析、回合與目標選取。

## 設計原則（abilities 自註冊）
- 卡牌、角色能力、狀態的 `abilities` 皆為通用機制；不需額外的集中式觸發器。
- abilities 在「進場/上手/新增狀態（0→X）」時註冊事件；在「離場/離手/移除狀態（X→0）」時退訂。
- 事件皆由實際行為處發的地方發出（例如抽牌事件在 `player.draw()` 內部）。

## 目前重點（MVP1）
- `attack_system.gd`：負責 `attack.*` 時間軸與出牌流程（`card.play.*`），包含卡牌區域轉移。
  - `play_attack_card()`：完整流程（出牌 → 攻擊 → 棄牌），包含區域轉移
  - `perform_attack()`：僅攻擊階段，不處理卡牌移動
- `damage_system.gd`：傷害事件流 `damage.start.on → damage.adjust.on → damage.reduce → damage.resolved.on → draw.on`，在 `reduce` 處理護盾。
- `effect_resolver.gd`：解析 DSL 並委派到對應系統（攻擊/傷害/狀態）。
- `turn_system.gd`：回合事件流 `phase.turn_start.* → phase.prepare.* → phase.action_start.* → phase.action_end.* → phase.turn_end.*`。

## 事件命名
- 一律採用 dot-notation：`attack.*`、`damage.*`、`draw.*`、`phase.*`、`card.play.*`、`zone.move.*`。

## 卡牌區域轉移（依據 design/事件列表.csv）
**出牌流程**（以攻擊為例）：
1. `card.play.pre` - 出牌前事件
2. 手牌 → 施法區（`Player.play_card_to_casting()`）
3. `card.play.on` - 出牌時事件
4. 發動行動（插入攻擊時間軸 `attack.*`）
5. 施法區 → 棄牌區（`Player.discard_from_casting()`）
6. `card.play.post` - 出牌後事件

**設計要點**：
- 施法區（`casting`）是過渡性區域，確保卡牌效果結算時牌的狀態明確
- 所有區域轉移都會發送 `zone.move.on` 事件，包含 `from` 和 `to` 資訊
- 應戰攻擊的牌也需要經過相同的區域轉移流程
- MVP1 階段：由 `AttackSystem.play_attack_card()` 統一處理出牌→攻擊→棄牌流程

## 備註
- `trigger_system.gd` 已移除；abilities 由各自生命週期註冊/退訂。
