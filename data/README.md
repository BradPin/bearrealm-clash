# Data 資料夾說明

## 📁 用途
存放遊戲的資料檔案，包括卡牌、狀態效果等 JSON 格式的遊戲資料。

## 📋 資料結構

### 🃏 卡牌資料 (`cards/`)
- **基本牌組** (`basic/`)：遊戲的核心卡牌
- **專屬牌組** (`exclusive/`)：特定角色或陣營的專屬卡牌

### 🎭 狀態效果 (`status/`)
- **正面狀態**：增益效果
- **負面狀態**：減益效果

## 🔑 關鍵字詞典

### **攻擊相關**
- **`"op": "attack"`** - 發動攻擊
  - **用途**：執行攻擊動作，造成傷害
  - **參數**：
    - `element`: 攻擊屬性 (WIND, FIRE, EARTH, WATER, DARK)
    - `amount`: 傷害數值，通常使用 `{"var": "base_damage"}`

- **`"op": "counter"`** - 應戰攻擊
  - **用途**：應戰敵方的攻擊，可以反擊
  - **參數**：
    - `element`: 應戰屬性

### **治療相關**
- **`"op": "heal"`** - 治療效果
  - **用途**：恢復目標生命值
  - **參數**：
    - `amount`: 治療數值

### **能量相關**
- **`"op": "add_energy"`** - 增加能量
  - **用途**：為目標增加能量點數
  - **參數**：
    - `amount`: 增加的能量數量

### **抽牌相關**
- **`"op": "draw_cards"`** - 抽牌
  - **用途**：從牌庫抽取指定數量的牌
  - **參數**：
    - `count`: 抽牌數量，可以是固定值或範圍物件 `{"min": 1, "max": 3}`

### **狀態相關**
- **`"op": "remove_status"`** - 移除狀態
  - **用途**：移除目標身上的狀態效果
  - **參數**：
    - `type`: 狀態類型 (`"negative"` 表示負面狀態，`"any"` 表示任意類型)
    - `count`: 移除數量，使用範圍物件格式

- **`"op": "add_status"`** - 添加狀態
  - **用途**：為目標添加狀態效果
  - **參數**：
    - `status`: 狀態 ID
    - `amount`: 狀態層數

### **傷害相關**
- **`"op": "deal_damage"`** - 造成傷害
  - **用途**：對目標造成指定傷害
  - **參數**：
    - `element`: 傷害屬性
    - `amount`: 傷害數值，可使用 `{"var": "target.burning.stacks"}` 引用狀態層數
    - `damage_type`: 傷害類型（如 `"magical"`）

### **防禦相關**
- **`"op": "block_attack"`** - 阻擋攻擊
  - **用途**：完全阻擋敵方攻擊，讓攻擊無效
  - **參數**：無特殊參數

- **`"op": "consume_shield_points"`** - 消耗護盾點數
  - **用途**：消耗護盾來抵擋傷害
  - **參數**：無特殊參數

### **其他操作**
- **`"op": "discard_random"`** - 隨機棄牌
  - **用途**：隨機棄置手牌
  - **參數**：無特殊參數

- **`"op": "modify_damage_plus_per_n"`** - 傷害修正
  - **用途**：根據特定條件修正傷害
  - **參數**：根據具體實作而定

## 📝 常用參數格式

### **數量參數**
```json
// 固定數量
"count": 1

// 範圍數量
"count": {
  "min": 1,
  "max": 3
}

// 引用變數
"count": {
  "var": "target.burning.stacks"    // 目標燃燒層數
}
"amount": {
  "var": "self.hand.count"          // 自己手牌數
}
"damage": {
  "var": "field.enemy.count"        // 敵方數量
}
```

### **目標參數**
```json
"target": {
  "relation": "enemy",    // 敵方
  "count": 1             // 目標數量
}

// 或使用簡化格式
"target": {
  "self": true           // 自己
}
```

### **時機點參數**
```json
"when": "action.play.on"     // 出牌時
"when": "on_receive_attack"  // 受到攻擊時
```

### **觸發條件參數**
```json
"condition": {
  "element": "ANY"           // 任何元素攻擊都能觸發
}
```

## 🔗 變數引用規範

### **目標相關變數**
- `target.{status}.stacks` - 目標的狀態層數
- `target.{status}.points` - 目標的狀態點數
- `target.energy.current` - 目標的當前能量
- `target.health.current` - 目標的當前生命值

### **自己相關變數**
- `self.hand.count` - 自己的手牌數
- `self.deck.count` - 自己的牌庫數
- `self.energy.current` - 自己的當前能量
- `self.{status}.stacks` - 自己的狀態層數

### **場上相關變數**
- `field.enemy.count` - 敵方數量
- `field.ally.count` - 友方數量
- `field.total.count` - 總角色數量

## 🔧 程式實作注意事項

1. **時機點對齊**：所有 `when` 欄位都應與 `design/事件列表.csv` 中的事件代號對齊
2. **參數驗證**：實作時需要驗證所有必要參數的存在性和格式
3. **變數引用**：`{"var": "path.to.value"}` 格式需要實作變數解析系統
4. **範圍處理**：範圍數值需要實作隨機選擇或玩家選擇機制
5. **觸發條件**：`condition.element: "ANY"` 表示無元素限制

## 📚 相關文件

- **遊戲規則**：`../design/Bearrealm_Clash_Rulebook.md`
- **事件列表**：`../design/事件列表.csv`
- **專有名詞**：`../design/專有名詞列表.csv`

---

*此文件為程式實作時的關鍵字參考指南，請確保與設計文件保持同步。*
