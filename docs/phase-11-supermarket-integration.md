# 第十一階段：超市完整關卡整合與測試

## 完成內容

- 整合超市、街區 NPC、和不變問題、裡世界練習、三色豆怪、置物櫃、安全室、SAN 補給及存檔流程。
- 修正第三人稱鏡頭被貨架等場景物件遮擋時，玩家在近距離仍無法互動的問題；互動視線改從玩家眼高判斷，並檢查物件不同高度。
- 開啟的門扇會遮住自身互動範圍；玩家在門邊可從兩側再次按 E 關門。
- 將怪物加入安全室可偵測的碰撞層，確保怪物進入安全區時會被推出。
- 修正 3D 過場 SubViewport 的 Stretch 設定，讓自訂尺寸正常套用且不再輸出 Stretch 尺寸警告。
- 新手教學完成逃跑與躲藏後，先顯示怪物扣 SAN 說明；玩家開始示範後系統自動扣除 20 SAN，接著進入補給回復任務，不要求再次被怪物碰撞。
- SAN 每次變動時，在 SAN HUD 附近顯示短暫上浮淡出的數字，例如「−20 SAN」或「+10 SAN」；歸零復活、安全室回復也會顯示變化。
- 校正既有 smoke tests，使檢查內容符合目前背包自動開啟、三秒互動過場、門扇旋轉碰撞、SAN 復活及安全室行為。

## 修改檔案

- `scripts/player/player_controller.gd`
- `scenes/monsters/three_bean_monster.tscn`
- `scripts/ui/interaction_cutscene.gd`
- `scripts/tutorial/tutorial_director.gd`
- `GAME_DESIGN.md`
- `tests/player_controller_smoke.gd`
- `tests/interaction_inventory_smoke.gd`
- `tests/hiding_map_smoke.gd`
- `tests/monster_san_smoke.gd`
- `tests/supply_safe_save_smoke.gd`
- `tests/tutorial_flow_smoke.gd`

## 驗證

使用 Godot 4.7.2 headless 執行下列 11 個 smoke tests，全部通過：

- `tests/player_controller_smoke.gd`
- `tests/interaction_inventory_smoke.gd`
- `tests/hiding_map_smoke.gd`
- `tests/monster_san_smoke.gd`
- `tests/supply_safe_save_smoke.gd`
- `tests/tutorial_tablet_smoke.gd`
- `tests/tutorial_flow_smoke.gd`
- `tests/npc_dialogue_smoke.gd`
- `tests/otherworld_lesson_smoke.gd`
- `tests/supermarket_scene_smoke.gd`
- `tests/tutorial_skip_button_smoke.gd`

主場景以 Godot headless 啟動 3 幀，正常完成。之後會另以桌面 Godot 視窗確認並留在可遊玩畫面。

## 限制

- SAN 恐慌目前以畫面色調呈現，異常音效仍待後續整合。
- 平板操作以模擬觸控事件驗證；尚未使用實體平板或建立 Android 匯出版本測試。
- 其他區域、結局遊玩時長統計與結果頁依後續階段製作；復活次數已記錄。
- 存檔暫存／備份已涵蓋正常讀寫與資料檢查，尚未做獨立故障注入測試。
- Godot headless 輸出主機 user:// 日誌路徑與根憑證存取警告；上述 11 項測試仍皆以 exit code 0 通過。

## 下一階段

第十二階段：住宅區與牙醫怪。先等待使用者確認本階段，再開始新區域製作。
