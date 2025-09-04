# infrastructure

技術適配層（Adapters）。提供對外部或引擎的具體實作，供 application/domain 透過介面使用。

- events/event_bus.gd：事件匯流排（暫保留舊事件名相容，後續統一為 dot-notation）
- brokers/decision_broker.gd：玩家決策請求/回覆代理
- repositories/card_repository.gd（預留）：包裝 `data/card_db.gd` 為介面實作

約定：
- 不在此層實作領域規則（例如傷害計算），僅處理 I/O 與技術細節。
- 事件命名一律 dot-notation（`attack.*`, `damage.*`, `draw.*`, `phase.*`）。
