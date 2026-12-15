# 第四階段：基本互動與道具

## 完成內容

- 建立共用 `GameInteractable` 基底，所有互動物件由玩家相機中心射線辨識，顯示 E 鍵操作提示。
- 加入可重用的背包資料模型，支援物品數量、名稱、移除和 Tab 背包面板。
- 加入共用拾取物場景；手電筒與員工鑰匙使用相同拾取腳本，不為各道具建立重複互動流程。
- 手電筒拾取後可按 F 開關玩家隨身光源。
- 員工通道加入有碰撞的鎖門；沒有鑰匙時拒絕開門，取得員工鑰匙後可用 E 開關門，門狀態同步啟用／停用碰撞。
- 將鑰匙放在員工門入口附近，避免被收銀櫃遮擋；手電筒放在入口內側。
- 加入提示、狀態訊息及背包 HUD，提示文字加描邊提升場景中的辨讀性。

## 變更檔案

- `scripts/interactables/game_interactable.gd`
- `scripts/interactables/inventory_pickup.gd`
- `scripts/interactables/locked_door.gd`
- `scripts/player/player_inventory.gd`
- `scripts/player/player_controller.gd`
- `scenes/items/inventory_pickup.tscn`
- `scenes/interactables/locked_door.tscn`
- `scenes/player/player.tscn`
- `scripts/world/supermarket_environment.gd`
- `tests/interaction_inventory_smoke.gd`

## 驗證結果

使用 Godot 4.7.2 headless 執行：

- `tests/interaction_inventory_smoke.gd`：PASS。以實際 E、Tab、F 鍵事件檢查背包介面、無鑰匙拒絕開門、射線拾取手電筒與鑰匙、手電筒開關、持鑰匙開關員工門及碰撞狀態。
- `tests/supermarket_scene_smoke.gd`：PASS。玩家出生、地板碰撞、收銀區、倉庫與五排貨架正常。
- `tests/player_controller_smoke.gd`：PASS。移動、滑鼠視角、奔跑、蹲下、玩家碰撞與相機牆面碰撞正常。
- 主場景 headless 啟動三個影格：沒有解析或載入錯誤。

## 決策與限制

依使用者指定，沿用《等式之外：零號封鎖區》的既有設定，不加入理財玩法。遊戲結束統計將記錄遊戲時長、復活次數等遊玩資料。使用者希望新手指引區完成後取得可玩版本；這項交付目標保留在後續階段。此階段的背包提供基本物品清單與手電筒使用，其他消耗品使用流程留待之後道具／SAN 系統階段。

## 下一階段

第五階段：躲藏點與地圖系統。按專案規格先等待本階段確認。
