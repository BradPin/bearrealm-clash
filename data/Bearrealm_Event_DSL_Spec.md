# Bearrealm Clash — DSL 規格 v0.5
_Last updated: 2025-09-04 15:36:40 +0800_

## 本版摘要
- 全域統一使用 **`abilities`**，移除 `skills` 與 `triggers` 結構；**一個觸發=一個 ability**。
- `ability.type` 四型：**`attack` | `spell` | `react` | `passive`**。
- 新明確劃分：`damage.start.*`（宣告）與 `damage.adjust.*`（數值調整）。
- **護盾（Shield）**移至**基本流程**的 `damage.reduce` 階段由引擎處理；**護盾類狀態不應再有能力**。
- **聖祐（Holy Shield）**在 `attack.protect.on` 自動觸發（被動、強制），介入命中前，消耗1層並令本次未命中。
- `can_counter` / `can_protect` 只出現在 **會產生攻擊的 effect**（`attack` / `counter`）。

## 1. 事件與時點（節錄）
- `pre / on / post` 為唯一時點集合。
- 攻擊：`attack.targeted.pre|on|post` → `attack.react.on` → `attack.protect.on` → `attack.hit.pre|on|post`。
- 傷害：`damage.start.pre|on|post` → `damage.adjust.pre|on|post` → `damage.reduce` → `damage.resolved.pre|on|post`。

> `attack.react.on` 與 `attack.protect.on` 請確認已存在於《事件列表.csv》。

## 2. 護盾與聖祐（引擎行為）
### 2.1 護盾（Shield）— 基本流程
- **處理點**：`damage.reduce`（傷害調整後）。
- **行為**：以目標當前護盾值抵擋 `damage.current`，直到傷害歸 0 或護盾歸 0。  
- **資料**：護盾值掛在玩家狀態樹（如 `$target.shield.value`），**不需狀態能力**。

### 2.2 聖祐（Holy Shield）— 自動保護窗
- **處理點**：`attack.protect.on`（在反應窗 `attack.react.on` 後、命中前）。
- **行為**：若被攻擊者身上有「聖祐」層數，**強制**消耗1層，並 `set_attack_outcome(hit=false, reason="protected_miss")`。

## 3. Abilities 定義
- 欄位：`id`（必填）、`type`（四選一）、`when`（必填）、`condition?`、`effects[]`。
- 互動判準：`type !== "passive"` → 需要玩家確認或選目標。

## 4. Condition 與 Context Schema
- 見附件：`condition.schema.json`, `context.schema.json`。  
- 路徑取值：`$context.*` / `$owner.*` / `$target.*`。  
- 攻擊上下文：`attack{element,attacker,defender,can_counter,can_protect,hit,outcome}`。  
- 傷害上下文：`damage{type,element,base,current}`；數值調整只改 `current`。

## 5. Effects（關鍵字）
- 見附件：`effects.schema.json`。涵蓋：
  - 攻擊系：`attack` / `counter`（含 `can_counter` / `can_protect`）。
  - 狀態系：`add_status` / `remove_status` / `consume_status`。
  - 傷害數值系：`modify_damage_plus` / `modify_damage_plus_per_n` / `multiply_damage` / `min_damage` / `max_damage` / `cancel_damage`。
  - 流程系：`set_attack_outcome`（命中覆寫）。
  - 手牌資源系：`discard_random` / `draw_cards`。

## 6. 遷移與資料清理
- 將所有狀態檔案：`skills` → **`abilities`**；移除 `triggers`；每個觸發一條 ability。
- **護盾類**狀態：移除一切能力（僅保留屬性與層數/數值）。
- **聖祐**狀態：確保存在一條 `type:"passive" | when:"attack.protect.on"` 的能力，效果為：
  1) `consume_status`（amount:1）；2) `set_attack_outcome(hit:false, reason:"protected_miss")`。

## 7. 檔案與工具
- `condition.schema.json`：條件 DSL Schema  
- `context.schema.json`：事件上下文 Schema  
- `effects.schema.json`：所有 Effect 關鍵字定義與參數 Schema

---

建議：在 CI 中用這三個 Schema 做靜態驗證，並加入對事件代碼的枚舉校驗（從你的《事件列表.csv》產生）。
