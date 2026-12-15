# 第二階段：第三人稱玩家控制

日期：2026-12-05（Asia/Taipei）
狀態：完成；等待使用者確認。

## 完成項目

- 新增 `scenes/player/player.tscn` 與 `scripts/player/player_controller.gd`，建立 `CharacterBody3D` 玩家與膠囊碰撞。
- 新增第三人稱攝影機樞紐與 `SpringArm3D`，支援滑鼠水平／垂直視角，並限制俯仰角。
- 依攝影機方向實作 WASD／方向鍵移動；Shift 奔跑、Ctrl 蹲下。
- 蹲下時縮小玩家碰撞高度；站起前檢查上方空間，避免穿過天花板。
- 新增非理財控制測試空間 `scenes/dev/player_controller_test.tscn`，包含地面、牆面、障礙物與操作說明。
- 專案名稱改為《等式之外：零號封鎖區》，預設啟動控制測試空間。舊 `main.tscn`、`scripts/main.gd` 與舊資產保留，沒有覆蓋或刪除。
- 新增可重現的 headless smoke test：`tests/player_controller_smoke.gd`。

## 驗證

使用 Godot 4.7.2 headless 執行 `tests/player_controller_smoke.gd`，結果 `PASS`：

- 前進輸入會移動玩家。
- 滑鼠視角計算會更新 yaw 與 pitch。
- Shift 奔跑速度生效。
- Ctrl 蹲下會縮小碰撞高度，無障礙時可站起。
- 玩家不能穿過測試牆面。
- 攝影機彈簧臂在牆面前縮短距離。

Godot 專案匯入／場景載入檢查未記錄錯誤。由於 headless 環境不能捕捉實體滑鼠，且專案管理員 UI 偵測到使用者輸入，實體鍵盤映射與視窗中的滑鼠捕捉尚未手動驗證。

## 後續需求紀錄

依使用者補充，遊戲結尾顯示遊玩統計（至少包括總遊戲時長、復活次數等），不把這些統計宣稱為學習成效。此項留待結局／整合階段實作。

## 下一階段

依 `GAME_DESIGN.md` 順序，下一階段為超市場景。開始前需先確認本階段結果。
