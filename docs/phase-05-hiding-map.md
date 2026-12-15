# 第五階段：躲藏點與地圖系統

## 完成內容

- 建立共用 `HidingSpot` 場景與腳本；超市配置 10 個可互動置物櫃躲藏點。
- 玩家瞄準躲藏點按 E 進入，角色模型隱藏、碰撞停用，攝影機切換成向外觀察的躲藏視角；再次按 E 離開後恢復角色、碰撞與攝影機。
- 躲藏點不是安全室，不提供 SAN 恢復、存檔或安全室功能。
- 新增 `MapProgress` 自動載入狀態與可重用區域探索觸發器。玩家進入超市時解鎖超市區域；未探索的住宅區、學校、社區活動中心與中央避難所維持灰色。
- 右上角小地圖呈現賣場輪廓、玩家位置、員工通道任務方向與已發現躲藏點。
- 按 M 開啟／關閉完整區域圖，呈現四個主要區域和中央避難所的連接關係、探索狀態、玩家及任務目標；完整地圖也會標記已發現的躲藏點。
- 怪物位置未加入地圖。

## 變更檔案

- `scripts/map/world_map_state.gd`
- `scripts/map/map_display.gd`
- `scripts/map/region_reveal_area.gd`
- `scripts/interactables/hiding_spot.gd`
- `scenes/interactables/hiding_spot.tscn`
- `scripts/player/player_controller.gd`
- `scripts/world/supermarket_environment.gd`
- `project.godot`：加入跨場景地圖探索狀態自動載入。
- `tests/hiding_map_smoke.gd`

## 驗證結果

使用 Godot 4.7.2 headless 執行：

- `tests/hiding_map_smoke.gd`：PASS。確認 10 個躲藏點、E 進出、角色與視角狀態、探索區域解鎖、已發現位置、任務標記、迷你／完整地圖與 M 鍵開關。
- `tests/interaction_inventory_smoke.gd`：PASS。第四階段互動與道具回歸。
- `tests/supermarket_scene_smoke.gd`：PASS。超市場景及碰撞回歸。
- `tests/player_controller_smoke.gd`：PASS。玩家移動、視角與碰撞回歸。
- 主場景 headless 啟動三個影格：沒有解析或載入錯誤。

## 限制與後續

目前只有超市區域接上探索觸發器；其他區域建立後可重用 `RegionRevealArea` 解鎖。地圖探索與躲藏點紀錄目前保存在執行期間記憶體，磁碟存檔留待後續存檔階段。超市的 10 個躲藏點目前共用置物櫃外觀與行為。

## 下一階段

第六階段：怪物 AI 與 SAN 系統。依專案規格先等待本階段確認。
