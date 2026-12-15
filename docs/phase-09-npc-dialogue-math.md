# 第九階段：NPC 對話與表世界數學問題

## 完成內容

- 超市自由探索新增員工 NPC，透過生活情境提出「和不變」問題：把 3 盒商品從 B 架移到 A 架，兩架合計數量是否改變。
- 對話介面提供選項、提示、「我還不會」與關閉操作，支援觸控尺寸。
- 答對時完成超市任務；答錯或選擇不會時發出裡世界轉換訊號，交由後續階段接入裡世界場景。
- 教學場景保留受控三色豆怪物，供碰觸、SAN、逃跑與躲藏教學；教學結束的自由探索表世界不建立怪物。
- 怪物出現規則收斂為：受控新手教學、對應裡世界、最終逃亡／大逃殺段落。表世界自由探索不生成怪物。
- 三色豆怪會不定時在頭部側邊顯示短對話泡泡，台詞依怪物個性設定，例如「快吃三色豆!!!」。
- 超市自由探索可從正門走到一段社區街道；街上有斑馬線、人行道、路燈、店面與住宅外觀，多數建物以碰撞阻擋、不提供進入互動。
- 離開超市後以一串柔和閃動的光點引導至三位街區 NPC；NPC 對話採用頭部旁氣泡，桌機按 E、平板點擊按鈕逐句閱讀。
- 新增林阿姨的「移物後總量」對話、阿哲的三色豆怪情報、周先生的安全室與 SAN 提醒；每位居民都包含主角回應，不出現未設定的分支。
- 完整地圖改為街區路網視覺，標示道路、街廓、不同區域建物、綠地、玩家、任務與 NPC；小地圖在街道區改顯示道路、沿街建物與居民位置。
- 啟動效能改善：新手教學略過只供自由探索使用的社區街景；貨架 300 件商品與約 90 個瓶蓋合併為兩個 MultiMesh 批次，保留尺寸與色彩差異。
- 更新新手教學順序：補給拾取與使用合併，並移至三色豆怪及 SAN 示範之後；安全室在存檔教學中說明，不作為獨立任務判定。
- 修正員工通道門縫：門框改為左右框與上框，移除遮住門板的整片裝飾板；門板對齊牆面，兩側牆段收齊並與門板略微重疊。
- 鑰匙插入轉動過場，以及角色循開啟櫃門路徑進出和櫃內觀察視角。

## 新增檔案

- `scripts/interactables/supermarket_employee.gd`
- `scenes/interactables/supermarket_employee.tscn`
- `scripts/ui/npc_dialogue_panel.gd`
- `scripts/interactables/city_street_npc.gd`
- `scripts/ui/city_npc_bubble.gd`
- `scenes/interactables/city_street_npc.tscn`
- `tests/npc_dialogue_smoke.gd`

## 修改檔案

- `GAME_DESIGN.md`
- `scripts/world/supermarket_environment.gd`
- `scripts/player/player_controller.gd`
- `scripts/map/map_display.gd`
- `scripts/map/world_map_state.gd`
- `tests/supermarket_scene_smoke.gd`
- `scripts/monsters/monster_ai.gd`
- `scripts/tutorial/tutorial_director.gd`
- `scripts/interactables/hiding_spot.gd`
- `scripts/ui/interaction_cutscene.gd`
- `scenes/interactables/hiding_spot.tscn`
- `scenes/interactables/locked_door.tscn`
- `tests/supermarket_scene_smoke.gd`
- `tests/tutorial_flow_smoke.gd`
- `tests/hiding_map_smoke.gd`
- `tests/monster_san_smoke.gd`

## 驗證

- Godot 4.7.2 headless 編輯器掃描：PASS，腳本已載入；沙盒阻止 Godot 寫入 `.godot` 編輯器快取與使用者設定。
- `tests/npc_dialogue_smoke.gd`：PASS。
- `tests/supermarket_scene_smoke.gd`：先前基礎場景版本 PASS；為符合本次開放出口與新增街道，已更新檢查條件，本次修改尚未重跑。
- `tests/tutorial_flow_smoke.gd`：PASS，確認補給與 SAN 任務順序及教學完成。
- `tests/tutorial_tablet_smoke.gd`：PASS。
- `tests/hiding_map_smoke.gd`：PASS，確認躲藏狀態及櫃內視角。
- `tests/monster_san_smoke.gd`：需重跑確認；上次在警戒轉追逐檢查失敗，測試擺位可能被場景碰撞遮擋視線。
- `tests/player_controller_smoke.gd`：需重跑確認；上次相機彈簧臂牆面檢查失敗。
- 城市街道、三位 NPC 氣泡、城市地圖及出口路徑尚未在 Godot 執行畫面確認。
- MultiMesh 外觀與啟動時間尚未量測；本次未執行 smoke tests。
- 本階段未建立裡世界場景，答錯／不會目前只送出轉場訊號，實際場景轉換屬後續階段。

## 下一階段

第十階段：建立超市裡世界基礎教學與轉換流程。完成本階段後等待使用者確認。
