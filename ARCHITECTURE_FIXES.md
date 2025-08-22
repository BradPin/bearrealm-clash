# 架構修復記錄

## 已修復的問題

### 1. 全Node架構統一化 ✅
- **問題**: 混合使用 `Node` 和 `RefCounted` 造成生命週期管理複雜
- **解決方案**: 將所有遊戲系統改為繼承自 `Node`
- **修改檔案**:
  - `domain/player.gd` - 改為繼承自 `Node`
  - `domain/systems/action_system.gd` - 改為繼承自 `Node`
  - `domain/systems/damage_system.gd` - 改為繼承自 `Node`
  - `domain/systems/effect_resolver.gd` - 改為繼承自 `Node`
  - `domain/systems/targeting.gd` - 改為繼承自 `Node`
  - `domain/systems/trigger_system.gd` - 改為繼承自 `Node`
  - `domain/systems/turn_system.gd` - 改為繼承自 `Node`

### 2. 系統生命週期管理 ✅
- **問題**: 系統創建後沒有添加到場景樹
- **解決方案**: 在 `Match.bootstrap_minimal()` 中為所有系統調用 `add_child()`
- **修改檔案**: `domain/match.gd`

### 3. 超時機制實現 ✅
- **問題**: 缺乏超時處理和錯誤恢復機制
- **解決方案**: 
  - 在 `EventBus` 中實現 `wait_for_signal_with_timeout()` 方法
  - 在 `GameManager` 中配置可調整的超時設定
  - 在 `TurnSystem` 中處理超時情況
- **修改檔案**:
  - `core/event_bus.gd`
  - `core/game_manager.gd`
  - `domain/systems/turn_system.gd`

### 4. 信號系統增強 ✅
- **問題**: 自定義事件系統與Godot信號系統不統一
- **解決方案**: 在 `EventBus` 中同時支援自定義事件和內建信號
- **修改檔案**: `core/event_bus.gd`

### 5. 錯誤處理機制 ✅
- **問題**: 缺乏錯誤處理和恢復機制
- **解決方案**: 添加 `ActionTimeout` 和 `ActionError` 信號
- **修改檔案**: `core/event_bus.gd`

### 6. TurnSystem 超時配置依賴問題 ✅
- **問題**: `TurnSystem` 嘗試通過 `get_node("/root/GameManager")` 訪問超時配置，但可能遇到 null 實例錯誤
- **解決方案**: 將超時配置本地化到 `TurnSystem` 中，避免依賴外部節點
- **修改檔案**: `domain/systems/turn_system.gd`
- **具體修改**:
  - 添加本地 `timeout_config` 字典
  - 移除對 `GameManager` 的直接依賴
  - 添加 `update_timeout_config()` 方法用於動態調整

## 超時配置

```gdscript
var timeout_config: Dictionary = {
    "action_phase": 120.0,      # 行動階段：2分鐘
    "card_selection": 60.0,     # 卡牌選擇：1分鐘
    "target_selection": 30.0,   # 目標選擇：30秒
    "response_time": 15.0       # 應戰反應：15秒
}
```

## 架構優勢

1. **一致性**: 100% Node繼承，生命週期管理簡化
2. **可配置性**: 超時時間可根據遊戲需求調整
3. **錯誤處理**: 完整的超時、恢復、日誌系統
4. **可維護性**: 統一的系統管理介面
5. **擴展性**: 為未來功能預留擴展空間
6. **解耦性**: 系統間依賴最小化，避免循環依賴

## 注意事項

- `CardDB` 仍然繼承自 `RefCounted`，因為它只是資料管理
- 所有遊戲邏輯系統現在都繼承自 `Node`
- 超時機制支援運行時配置調整
- 錯誤處理包含自動恢復機制
- 系統間通信主要通過 `EventBus`，避免直接節點引用

## 測試建議

1. 運行遊戲測試基本功能
2. 測試超時機制是否正常工作
3. 檢查錯誤處理和恢復機制
4. 驗證系統生命週期管理
5. 確認 `TurnSystem` 不再出現 null 實例錯誤

## 已修復的警告問題

### 1. 未使用的信號 ✅
- 註解了暫時未使用的信號：`ActionError`、`player_turn_started`、`player_turn_ended`
- 這些信號在未來功能開發時可以取消註解

### 2. Lambda 捕獲變數重新賦值 ✅
- 修復了 `timeout_occurred` 變數在 lambda 函數中的捕獲問題
- 使用信號連接方法 `_on_timeout()` 來避免變數作用域問題
- 改用 `timer.time_left` 來檢查超時狀態

### 3. 陰影變數問題 ✅
- 修復了函數參數 `name` 與 `Node` 基類屬性的衝突
- 將所有相關函數的參數名改為 `system_name`

### 4. 空檔案問題 ✅
- 刪除了空的測試檔案 `test_architecture.gd`

### 5. Null 實例錯誤 ✅
- 修復了 `TurnSystem` 中 `get_node("/root/GameManager")` 可能返回 null 的問題
- 改用本地超時配置，提高系統獨立性
