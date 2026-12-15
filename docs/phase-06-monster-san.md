# 第六階段：怪物 AI 與 SAN 系統

## 完成內容

- 建立可重用 `MonsterAI` 狀態機：Patrol → Alert → Chase → Search → Return。
- 偵測使用距離與遮擋射線；追逐有時限，失去視線或追逐超時後搜尋，搜尋到時返回巡邏路線。
- 怪物搜尋玩家躲藏點時使用 30% 發現機率，不會每次都找到玩家。
- 建立程序化、非血腥的三色豆測試怪物，於超市後區巡邏。玩家出生點與怪物保持距離，開場不會立即追逐。
- SAN 初始及最大值為 100；SAN 不會隨時間下降。
- 只有怪物觸碰玩家會呼叫 SAN 傷害，每次 20 點，玩家端設 1.5 秒冷卻，避免重疊碰觸時快速扣光。
- HUD 顯示 SAN 數值和狀態：70–100 正常、40–69 輕度恐慌、1–39 高度恐慌、0 精神崩潰。
- SAN 降低時加入逐級紅色畫面色調；SAN 歸零後淡出、顯示「精神崩潰，返回最後的安全記錄點」並鎖定玩家操作。

## 變更檔案

- `scripts/monsters/monster_ai.gd`
- `scenes/monsters/three_bean_monster.tscn`
- `scripts/san/san_manager.gd`
- `scripts/player/player_controller.gd`
- `scripts/world/supermarket_environment.gd`
- `project.godot`：加入 SAN 管理器自動載入。
- `tests/monster_san_smoke.gd`

## 驗證結果

使用 Godot 4.7.2 headless 執行：

- `tests/monster_san_smoke.gd`：PASS。逐項檢查巡邏、警戒、追逐、搜尋、返回巡邏、開場不追逐、碰觸扣 SAN、冷卻、不隨時間扣 SAN、HUD 狀態效果及 SAN 歸零畫面。
- `tests/player_controller_smoke.gd`：PASS。
- `tests/supermarket_scene_smoke.gd`：PASS。
- `tests/interaction_inventory_smoke.gd`：PASS。
- `tests/hiding_map_smoke.gd`：PASS。
- 主場景 headless 啟動三個影格：沒有解析或載入錯誤。

## 限制與後續

目前的 SAN 歸零流程已顯示返回存檔點訊息並停止玩家操作，但尚未實際回到最後存檔位置；存檔與安全記錄點在第七階段建立後再接合。此階段使用視覺色調表現恐慌，異常聲效仍待音效整合。數學答題系統尚未建立，因此目前沒有任何答題程式會扣除 SAN。

## 下一階段

第七階段：零食、安全室與存檔系統。依專案規格先等待本階段確認。
