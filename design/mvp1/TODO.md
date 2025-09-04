# MVP1 開發待辦清單

## ✅ 已完成

### 第一優先級（核心功能）
- [x] **3v3團隊對戰框架建立** - 完成
- [x] **陣營系統實作（紅隊 vs 藍隊）** - 完成
- [x] **完整回合系統實作** - 完成
- [x] **基本卡牌系統實作** - 完成
- [x] **基本UI介面** - 完成

### 架構重構
- [x] **建立模式介面** `../../domain/modes/mode_base.gd` - 完成
- [x] **實作 3v3 模式** `../../domain/modes/mode_3v3.gd` - 完成
- [x] **擴充 `../../domain/match.gd`**：注入模式、隊伍/回合API - 完成
- [x] **更新 `../../scenes/TestScene.gd`** 使用 `Match + mode_3v3` - 完成
- [x] **移除 `../../domain/test_match.gd` 之使用** - 完成
 - [x] **事件命名改為 dot-notation**（`attack.*`、`damage.*`、`draw.*`） - 完成
 - [x] **傷害流程統一**：護盾於 `damage.reduce` 階段結算（`domain/systems/damage_system.gd`） - 完成
 - [x] **戰鬥場景改為 `Match`**：新增 `scenes/Match.tscn` + `scenes/Match.gd`，移除舊 `Game.*`，主場景指向 `Match.tscn` - 完成
 - [x] **玩家面板元件**：`ui/PlayerPanel` 串接 `Match.gd` 動態產生紅/藍隊面板 - 完成
 - [x] **資料結構**：新增 `data/schema/battle_config.schema.json` 與 `match_state.schema.json`（`zones` 含 `void`） - 完成
 - [x] **文件整理**：於 `data/schema/`、`domain/systems/`、`scenes/`、`ui/` 補 README - 完成

## 🔄 進行中

### 第二優先級（完善功能）
- [x] **戰鬥場景操作區（節點骨架）**：已建立 `BottomPanel/ActionArea/ActionButtons`、`HandArea/HandCards`、`MessagePanel/MessageLabel`
- [x] **行動串接（最小）**：Attack 按鈕→自動選第一張攻擊卡→第一個敵→`ActionSystem.resolve_attack`
- [ ] **行動串接（互動式 UI）**：卡片與目標手動選擇流程
- [ ] **事件繫結刷新**：`attack.*`、`damage.*`、`draw.on`、回合切換觸發 UI 更新
- [ ] **完整應戰系統實作**
- [ ] **勝利條件判定**
- [ ] **玩家狀態管理**
- [ ] **錯誤處理與驗證**
- [ ] **陣營相關UI優化**

## 📋 待開發

### 第三優先級（優化體驗）
- [ ] **UI佈局優化**
- [ ] **操作流程優化**
- [ ] **遊戲平衡性調整**
- [ ] **測試與除錯**

## 🎯 當前狀態

**第一優先級項目已全部完成！** 

現在已經成功實作了：
1. **3v3團隊對戰框架**：使用策略模式（Match + Mode）架構
2. **陣營系統**：紅隊 vs 藍隊，每隊3人
3. **完整回合系統**：4個階段（開始、抽牌、行動、結束）
4. **基本卡牌系統**：5種攻擊卡牌，每種10張
5. **事件統一**：全面採用 dot-notation，護盾在 `damage.reduce` 統一結算
6. **戰鬥場景骨架**：`Match.tscn` + 動態玩家面板（紅/藍各 3 人）

### 架構優勢
- **可擴展性**：未來新增對戰模式只需實作新的Mode類別
- **解耦合**：對戰邏輯與模式規則分離
- **易測試**：每個組件都可以獨立測試
- **易維護**：核心Match類別穩定，模式可獨立迭代

## 🚀 下一步建議

現在可以：
1. **運行測試**：驗證第一優先級功能是否正確實作
2. **開始第二優先級**：實作應戰系統和勝利條件；將 Attack 按鈕完成串接
3. **優化UI**：改善遊戲介面的使用體驗

---

## 🔧 架構重構（提案・追蹤）
- [ ] **事件總線統一**：EventBus 僅保留 dot-notation 事件（移除 `Card:Played` 等冒號命名）
- [ ] **用例層建立**：`application/game_service.gd` + `GameComposer` 組裝注入，`Match.gd` 僅呼叫用例
- [ ] **資料規格校驗**：以 CSV 為權威，建立事件常量與 JSON 檢核流程

---

## 🧩 分階段重構與實作順序

### 第一階（快速解鎖 MVP）
- [x] `Match.tscn` 補底部操作區節點樹（ActionButtons/HandCards/Message）
- [x] `Match.gd` 增加 null 防護（hand_cards/message_label）
- [x] 按鈕→`ActionSystem.resolve_attack` 的最小流程（只攻擊卡）

### 第二階（事件總線統一）
- [ ] `EventBus` 全面改為 dot-notation 事件
- [ ] 移除冒號命名事件（如 `Card:Played`）
- [ ] `ActionSystem`/`DamageSystem`/`EffectResolver`/`TriggerSystem` 事件名全面對齊（如 `counter_attack.skipped`、`defense.shield_used`、`attack.resolved` 等）
- [ ] 由 `設計/事件列表.csv` 產生 `data/generated/events.gd` 常量表，避免手動打字錯誤

### 第三階（用例層抽離）
- [ ] 建立 `application/game_service.gd`（啟戰→回合→請求行動 協調）
- [ ] 建立 `GameComposer`/`bootstrap.gd` 組裝注入（EventBus/CardRepo/Resolver/Systems/GameService）
- [ ] `MatchScene` 僅呼叫用例；移除 UI 直接 new Domain 的行為

### 第四階（資料與規則一致性）
- [ ] CSV→常量/校驗流程：狀態 JSON `skills.type` 使用英文關鍵字；`triggers.on` 對齊事件表
- [ ] 修訂 `design/Bearrealm_Clash_Rulebook.md` 與 `README.md`：明示 CSV 為權威、規則書為摘要

### 第五階（文件與 README）
- [ ] `application/`、`infrastructure/` 新增 `README.md`（列出內容與契約）
- [ ] `scenes/`、`ui/` README 持續更新節點樹與資料流

### UI/交互補強（持續）
- [ ] 行動串接（互動式 UI）：手動選卡、選目標、回饋
- [ ] 勝利條件 UI 顯示（接 `match.ended` 或對應 dot-notation）
- [ ] 陣營相關 UI 強化（標色、高亮當前玩家）

### 戰鬥規則補完
- [ ] 完整應戰系統實作（反擊流程、目標重選、移卡等）
- [ ] 玩家狀態管理（狀態層、+1/-1 顯示規範）
- [ ] 錯誤處理與驗證（非法操作/超時 等）

## 📚 相關文件

- [MVP1開發目標](./mvp1.md)
- [測試指南](./TESTING.md)
- [遊戲規則書](../Bearrealm_Clash_Rulebook.md)
