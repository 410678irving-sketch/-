# 需求追溯

| 需求 ID | 設計需求 | 實作 | 驗證 | 狀態 |
|---|---|---|---|---|
| FR-INT-01 | 以 E 鍵進行通用互動 | `scripts/player/player_controller.gd`, `scripts/interactables/game_interactable.gd` | `tests/interaction_inventory_smoke.gd` 送出 E 鍵事件 | 通過 |
| FR-INV-01 | 以 Tab 開啟基本背包並列出物品 | `scripts/player/player_inventory.gd`, 玩家 HUD | 送出 Tab 並檢查面板狀態 | 通過 |
| FR-ITEM-01 | E 鍵拾取鑰匙及手電筒 | 共用 `InventoryPickup` 場景與腳本 | E 射線拾取兩種道具並核對背包 | 通過 |
| FR-ITEM-02 | 使用拾取到的手電筒 | 玩家 SpotLight 與 F 鍵 | 檢查手電筒光源開關 | 通過 |
| FR-DOOR-01 | 員工門要求鑰匙，開門使用轉軸動畫，門扇保留碰撞並可關閉 | `scripts/interactables/locked_door.gd`, 玩家近距離互動 | `tests/interaction_inventory_smoke.gd` | 通過 |
| FR-HIDE-01 | E 鍵進出躲藏點並切換躲藏視角及玩家狀態 | `scripts/interactables/hiding_spot.gd`, 玩家控制器 | `tests/hiding_map_smoke.gd` | 通過 |
| FR-MAP-01 | 顯示小地圖與玩家位置、探索區域、任務目標 | `scripts/map/map_display.gd`, `scripts/map/world_map_state.gd` | `tests/hiding_map_smoke.gd` | 通過 |
| FR-MAP-02 | M 鍵開關完整地圖，展示區域連接與探索解鎖 | 完整地圖 UI、自動載入的探索狀態、`RegionRevealArea` | `tests/hiding_map_smoke.gd` | 通過 |
| FR-MAP-03 | 發現後才在地圖標記躲藏點 | `HidingSpot.set_occupied`, `MapProgress.discover_location` | `tests/hiding_map_smoke.gd` | 通過 |
| FR-AI-01 | 怪物使用巡邏、警戒、追逐、搜尋、返回狀態，並限制追逐時間 | `scripts/monsters/monster_ai.gd` | `tests/monster_san_smoke.gd` | 通過 |
| FR-AI-02 | 超市測試怪物開場遠離玩家，且搜尋躲藏點不保證成功 | 三色豆怪場景與 `MonsterAI._try_find_hidden_player` | 怪物初始巡邏／躲藏狀態整合檢查 | 通過 |
| FR-SAN-01 | SAN 100 起始，不隨時間下降；怪物碰觸扣 20 並有冷卻 | `scripts/san/san_manager.gd`, 玩家 `receive_monster_contact` | `tests/monster_san_smoke.gd` | 通過 |
| FR-SAN-02 | HUD 顯示 SAN 狀態並依狀態呈現視覺效果 | 玩家 SAN HUD 與全螢幕色調 | `tests/monster_san_smoke.gd` | 通過 |
| FR-SAN-03 | SAN 歸零淡出並返回 checkpoint，SAN 恢復 70 並增加復活次數 | `scripts/saving/save_system.gd`, 玩家崩潰流程 | `tests/monster_san_smoke.gd`, `tests/supply_safe_save_smoke.gd` | 通過 |
| FR-ITEM-03 | 巧克力／餅乾／飯糰／能量棒回復 SAN 10／15／20／30；SAN 滿時拒絕使用 | `InventoryPickup`, 玩家 Tab 背包使用按鈕 | `tests/supply_safe_save_smoke.gd` | 通過 |
| FR-SAFE-01 | 超市至少兩間安全室，怪物不能進入，SAN 漸進恢復 | `scripts/safe_rooms/safe_room_area.gd`, `scenes/monsters/three_bean_monster.tscn`, 超市場景建置 | `tests/supply_safe_save_smoke.gd` | 通過 |
| FR-SAFE-02 | 安全室提供手動存檔設備；進入不自動存檔 | `SaveDevice`, 玩家安全室／存檔面板 | E 射線開啟面板並手動儲存 | 通過 |
| FR-SAVE-01 | 儲存並讀取玩家、SAN、背包、任務與世界探索狀態 | `scripts/saving/save_system.gd`, `WorldMap` | `tests/supply_safe_save_smoke.gd` | 通過 |
| FR-SAVE-02 | 驗證存檔資料並以備份保護原存檔 | 暫存檔提交、`.bak` 備份、JSON 結構驗證 | 程式檢查；主要存讀流程 smoke | 通過；故障注入未獨立測試 |
| FR-TUT-01 | 新手教學以實際操作教授主要玩法，失敗可重試且 SAN 不會歸零 | `scripts/tutorial/tutorial_director.gd`, 玩家教學安全保護 | `tests/tutorial_flow_smoke.gd` | 通過 |
| FR-TUT-02 | 玩家可重新查看鍵鼠及觸控操作說明，教學後可自由探索 | 教學說明面板、完成面板與場景轉換 | `tests/tutorial_flow_smoke.gd` | 通過 |
| FR-TOUCH-01 | 平板可移動、轉動視角、互動、奔跑、蹲下、開背包、地圖與手電筒 | `scripts/ui/touch_controls.gd`, `scripts/ui/tablet_joystick.gd`, `PlayerController` 觸控 API | `tests/tutorial_tablet_smoke.gd` | 通過；以觸控事件模擬，尚未實機驗證 |
| FR-TOUCH-02 | 平板可關閉背包、地圖、存檔面板，控制版面支援觸控顯示／隱藏 | 觸控關閉按鈕、自動顯示與桌機 T 切換 | `tests/tutorial_tablet_smoke.gd` | 通過 |
| FR-NPC-01 | 超市 NPC 以生活情境呈現和不變題，答錯／不會發出裡世界轉場請求 | `scripts/interactables/supermarket_employee.gd`, `scripts/ui/npc_dialogue_panel.gd`, `PlayerController` | `tests/npc_dialogue_smoke.gd`, `tests/otherworld_lesson_smoke.gd` | 通過 |
| FR-MON-03 | 教學結束後表世界自由探索無怪物；怪物限教學遭遇、裡世界、最終逃亡段落 | `scripts/world/supermarket_environment.gd`, 教學完成時停用測試怪物 | `tests/supermarket_scene_smoke.gd` | 通過 |
| FR-MON-04 | 怪物依自身設定不定時顯示個性台詞 | `scripts/monsters/monster_ai.gd` | `tests/npc_dialogue_smoke.gd` | 通過 |
| FR-CITY-01 | 超市自由探索可離開建物進入社區街道，並以路燈、斑馬線及不可進入的街屋呈現城市街廓 | `scripts/world/supermarket_environment.gd` | `tests/supermarket_scene_smoke.gd` | 通過 |
| FR-CITY-02 | 街上三位 NPC 可透過 E／觸控以頭部旁氣泡互動，對話含教育與怪物情報 | `scripts/interactables/city_street_npc.gd`, `scripts/ui/city_npc_bubble.gd` | `tests/npc_dialogue_smoke.gd`, `tests/supermarket_scene_smoke.gd` | 通過 |
| FR-MAP-04 | 完整地圖使用城市街道、街廓、建物輪廓呈現區域連結；街道小地圖顯示 NPC 與任務 | `scripts/map/map_display.gd`, `scripts/map/world_map_state.gd` | `tests/hiding_map_smoke.gd`, `tests/supermarket_scene_smoke.gd` | 通過 |

| FR-OW-01 | 超市裡世界場景與冷色霧氣、紅色裂隙光、遠方社區天際線 | `scenes/world/supermarket_otherworld.tscn`, `scripts/world/otherworld_math_lesson.gd` | `tests/otherworld_lesson_smoke.gd` | 通過 |
| FR-OW-02 | 和不變互動示範、三層提示、可重試基礎練習且不扣 SAN | `scripts/world/otherworld_math_lesson.gd` | `tests/otherworld_lesson_smoke.gd` | 通過 |
| FR-OW-03 | 通過後返回表世界並重新挑戰原始 NPC 問題 | `scripts/world/world_zone_manager.gd` | `tests/npc_dialogue_smoke.gd`, `tests/otherworld_lesson_smoke.gd` | 通過 |
| FR-RES-01 | 建立可行走住宅街、封閉不可進入住宅、探索標記及跨區轉場 | `scripts/world/residential_environment.gd`, `scripts/world/world_zone_manager.gd` | `tests/residential_phase_smoke.gd`, `tests/residential_transition_smoke.gd` | 通過 |
| FR-NPC-02 | 居民提供兩數同增後年齡差不變的生活問題；答錯／求助可進裡世界 | `scripts/interactables/residential_resident.gd`, `scripts/ui/npc_dialogue_panel.gd` | `tests/residential_transition_smoke.gd` | 通過 |
| FR-OW-04 | 差不變裡世界提供同增／同減觀察、提示、重試與通過返回原題 | `scripts/world/residential_otherworld_lesson.gd`, `scripts/world/world_zone_manager.gd` | `tests/residential_phase_smoke.gd`, `tests/residential_transition_smoke.gd` | 通過 |
| FR-MON-05 | 住宅區牙醫怪有醫師袍外觀、巡邏、腳步聲偵測、追逐及牙科工具提示聲 | `scripts/monsters/dental_monster.gd`, `scripts/monsters/monster_ai.gd` | `tests/residential_phase_smoke.gd` | 通過 |
| FR-SAFE-03 | 住宅區配置至少兩間安全室、存檔設備及多個躲藏點 | `scripts/world/residential_environment.gd` | `tests/residential_phase_smoke.gd` | 通過 |
| FR-CITY-03 | 戶外道路、人行道保持可走；裝飾造物以批次繪製；住宅前路線不被封鎖牆截斷 | `scripts/world/supermarket_environment.gd`, `scripts/world/residential_environment.gd` | `tests/supermarket_scene_smoke.gd`, `tests/residential_phase_smoke.gd` | 通過 |
| FR-END-01 | 中央避難所只在超市、住宅區、學校及活動中心任務完成後顯示；狀態隨存檔保留 | `scripts/map/world_map_state.gd`, `scripts/map/map_display.gd`, `scripts/saving/save_system.gd` | `tests/residential_phase_smoke.gd`, `tests/supply_safe_save_smoke.gd` | 通過 |
| FR-SAN-04 | SAN 改變時顯示短暫正負數提示；教學自動示範扣 SAN 並接補給任務 | `scripts/player/player_controller.gd`, `scripts/tutorial/tutorial_director.gd` | `tests/tutorial_flow_smoke.gd` | 通過 |
| FR-SCHOOL-01 | 學校區域接通住宅街，包含可走校園、NPC 任務與跨區探索 | `scripts/world/school_environment.gd`, `scripts/world/world_zone_manager.gd` | `tests/school_transition_smoke.gd` | 通過 |
| FR-NPC-03 | 陳老師以長方形花圃生活情境教學積不變，面積保持不變 | `scripts/interactables/school_teacher.gd` | `tests/school_phase_smoke.gd` | 通過 |
| FR-OW-05 | 學校裡世界提供長寬倍增／折半、提示、重試與面積練習 | `scripts/world/school_otherworld_lesson.gd` | `tests/school_phase_smoke.gd` | 通過 |
| FR-MON-06 | 學校蜘蛛在裡世界待命，完成數學後啟動天花板與牆角追逐 | `scripts/monsters/spider_monster.gd`, `scripts/monsters/monster_ai.gd` | `tests/school_phase_smoke.gd` | 通過 |
| FR-SAFE-04 | 學校區有至少兩間安全室、存檔設備及多個躲藏點 | `scripts/world/school_environment.gd` | `tests/school_phase_smoke.gd` | 通過 |
| FR-SCHOOL-03 | 學校有清楚可通行的校門、子母車四輪、自然樹冠與間歇空中閒聊 | `scripts/world/school_environment.gd`, `scripts/world/natural_tree_builder.gd`, `scripts/world/ambient_chat_group.gd` | `tests/school_phase_smoke.gd` | 通過 |
| FR-WORLD-01 | 超市外為早晨日光，住宅區和學校為午後日光；裡世界保持獨立氣氛 | `scripts/world/world_zone_manager.gd` | `tests/zone_round_trip_smoke.gd` | 通過 |
| FR-WORLD-02 | 可由超市往返戶外、住宅區、學校；道路入口保持暢通 | `scripts/world/supermarket_environment.gd`, `scripts/world/residential_environment.gd`, `scripts/world/school_environment.gd` | `tests/zone_round_trip_smoke.gd` | 通過 |
| FR-CITY-04 | 狗貓眼睛固定於頭部，消防栓底座貼地，街樹使用枝幹和批次葉片 | `scripts/world/street_animal.gd`, `scripts/world/supermarket_environment.gd`, `scripts/world/natural_tree_builder.gd` | `tests/supermarket_scene_smoke.gd` | 通過 |
| FR-SCHOOL-02 | 校園依平面圖包含操場、生態池、校舍入口、廚房與子母車 | `scripts/world/school_environment.gd` | `tests/school_phase_smoke.gd` | 通過 |
| FR-NPC-04 | 校園閒聊 NPC 只顯示空中對話文字、不參與互動；老師保留解題互動 | `scripts/world/school_environment.gd`, `scripts/interactables/school_teacher.gd` | `tests/school_phase_smoke.gd` | 通過 |
| FR-COM-01 | 活動中心含可走道路、文具倉庫 NPC、商不變生活題、兩間安全室與躲藏點 | `scripts/world/community_center_environment.gd`, `scripts/interactables/community_clerk.gd` | `tests/community_center_phase_smoke.gd` | 通過 |
| FR-COM-02 | 文具商不變裡世界提供操作示範、提示與可重試練習；蟑螂怪只在逃跑階段啟動 | `scripts/world/community_otherworld_lesson.gd`, `scripts/monsters/cockroach_monster.gd` | `tests/community_center_phase_smoke.gd` | 通過 |
| FR-END-02 | 四區任務完成後開放中央避難所與四題綜合挑戰；結果顯示遊戲時長及復活次數 | `scripts/world/central_shelter_environment.gd`, `scripts/interactables/central_final_challenge.gd`, `scripts/session/game_session.gd` | `tests/central_final_challenge_smoke.gd` | 通過 |
| FR-TRANS-02 | 校園、活動中心、中央避難所雙向連通，中央門閘依四區任務狀態開關，轉場落點有連續地面 | `scripts/world/school_environment.gd`, `scripts/world/community_center_environment.gd`, `scripts/world/central_shelter_environment.gd`, `scripts/world/world_zone_manager.gd` | `tests/civic_zone_transition_smoke.gd` | 通過 |
