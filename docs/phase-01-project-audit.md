# 第一階段：專案檢查與技術規劃

日期：2026-12-05（Asia/Taipei）
狀態：盤點完成，等待使用者確認。

## 專案現況

- Godot 專案根目錄：`godot-game/`。
- Godot 執行版本：`4.7.2.stable.official.ed1daf0bf`，由專案編輯器中繼資料所指向的執行檔確認。
- 入口場景：`main.tscn`，根節點為 `Node3D`，掛載 `scripts/main.gd`。
- 主要遊戲邏輯目前集中在 `scripts/main.gd`（約 24 KB）；尚未拆分成可重用系統與場景。
- 現有模型：`assets/dream_tower.glb`、`assets/finance_castle.glb`。
- 專案已有部分 3D 生存解謎功能，但現有題材是理財古堡，和本次指定的《等式之外：零號封鎖區》不同。

## 本次規格基準

依使用者明確更正，後續只以 `GAME_DESIGN.md` 的「等式之外：零號封鎖區」為設計基準，不使用理財題材。既有理財場景、腳本內容及模型皆視為舊專案內容；未經階段核准不會把它們當成新遊戲設計或直接覆蓋。

## 第一階段完成項目

- 確認專案結構、入口場景、主腳本與可用模型。
- 確認 Godot 版本為 4.7.2。
- 確認目前專案並非空白，但與新規格在題材、教育內容及遊戲流程上有重大差異。
- 確認專案目前沒有 `scenes/`、`systems/`、`ui/`、`data/` 等功能分層目錄；主邏輯集中於單一腳本。

## 建議的後續目錄規劃

沿用 Godot 慣例並對應 `GAME_DESIGN.md`：

- `scenes/world/`：連續城市、四區域表世界與裡世界、中央避難所。
- `scenes/player/`、`scenes/npc/`、`scenes/monsters/`、`scenes/interactables/`：可重用角色與互動場景。
- `scripts/player/`、`scripts/systems/`、`scripts/ui/`：玩家控制、遊戲系統及介面程式。
- `data/dialogue/`、`data/math/`、`data/items/`：對話、數學題目與物品資料。
- `assets/models/`、`assets/materials/`、`assets/audio/`：美術與音訊資產。

這是規劃建議，尚未建立目錄或修改遊戲程式。

## 風險與限制

- 現有資產名稱與內容偏向理財古堡，不能據此判定適合新作；新題材所需城市、超市、住宅、學校、活動中心及怪物素材仍待盤點或製作。
- 專案有編輯器版本中繼資料，但本環境的 `godot` 命令不在 PATH；雖以中繼資料指向的執行檔確認版本，本階段未啟動編輯器或遊戲。
- 未執行遊戲測試或修改既有程式。

## 後續開發計畫

依 `GAME_DESIGN.md` 的 16 階段順序推進，每階段完成後等待確認。第一階段完成後，下一階段為第三人稱玩家控制；在開始其實作前，先依 `game-design` 完成教育遊戲設計 brief、獎勵函數優先順序訪談及遊戲概念選擇關卡。
