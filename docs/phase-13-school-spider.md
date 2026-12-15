# 第十三階段：學校區與蜘蛛怪

## 完成內容

- 新增可跨區探索的安和國小校園，包含道路、校舍外牆、自然教室花圃、長椅、路燈與 MultiMesh 批次樹木；住宅區東側打開校園入口，兩邊使用同一條轉場觸發帶。
- 依校園平面參考擴充操場、生態池、圖書室立面、午餐廚房服務區、自行車架與成對子母車垃圾桶；校舍改成有入口缺口的分段碰撞牆，玩家能從正門穿行。
- 校園學生分為陳老師的互動式積不變解題 NPC，以及三組無互動碰撞區的學生閒聊群；後者只用 Label3D 將對話文字浮在空中，不顯示互動提示。
- 校園閒聊文字改為約每 12–20 秒短暫出現，避免整段探索一直掛在頭頂；校園樹改為分枝樹幹與多色葉片批次組成，校門加入開啟停靠的滑門與校名牌。
- 新增陳老師 NPC 與花圃生活題：6×4 改為 12×2，正確面積均為 24 平方公尺；答錯可重答，也可進入積不變裡世界。
- 新增暗色、霧氣與紅光的校園裡世界，提供 24 格花圃、長寬倍增／折半操作、三層提示、可重試練習及返回表世界流程。
- 新增黑色多眼蜘蛛程序化模型與 8 隻細長肢節腳；蜘蛛在裡世界待命，數學操作期間停止，答對並選擇逃離後才從天花板現身，沿天花板、牆角及地面追近玩家。
- 校園有三個躲藏櫃、兩間安全室與存檔設備；校園表世界不生成蜘蛛怪。
- 住宅街與校園道路加入斑馬線、停止線與車道分隔線，校門入口方向也延伸行人穿越線；小地圖同步繪製街道標線，完整地圖與縮圖上的玩家箭頭依角色朝向轉動。
- 左上新手任務框會顯示目前地圖目標、相對方位與距離，並提醒學生查看地圖上的黃色目標標記。
- 住宅區北端不再誤接到沒有地面的戶外座標；北邊界已封閉，回超市仍走南端的街道出口。
- 共用怪物 AI 的完整 3D 移動不套用重力，維持原有地面怪物行為。

## 主要檔案

- `scripts/world/school_environment.gd`, `scenes/world/school.tscn`
- `scripts/interactables/school_teacher.gd`, `scenes/interactables/school_teacher.tscn`
- `scripts/world/school_otherworld_lesson.gd`, `scenes/world/school_otherworld.tscn`
- `scripts/monsters/spider_monster.gd`, `scenes/monsters/spider_monster.tscn`
- `scripts/world/world_zone_manager.gd`, `scripts/monsters/monster_ai.gd`
- `tests/school_phase_smoke.gd`, `tests/school_transition_smoke.gd`
- `scripts/map/map_display.gd`, `scripts/tutorial/tutorial_director.gd`

## 驗證

- Godot 4.7.2 編輯器腳本掃描：新增全域類別已註冊，未回報 GDScript 語法錯誤。
- `tests/school_phase_smoke.gd`：通過。
- `tests/school_transition_smoke.gd`：通過。
- 校園 smoke 另檢查操場、生態池、廚房、子母車、三組空中閒聊文字，以及閒聊 NPC 沒有互動區。
- `tests/hiding_map_smoke.gd`, `tests/residential_phase_smoke.gd`, `tests/supermarket_scene_smoke.gd`, `tests/zone_round_trip_smoke.gd`, `tests/residential_transition_smoke.gd`, `tests/school_transition_smoke.gd`：通過；涵蓋小地圖方向、道路標線、校門入口及區域往返。
- `tests/tutorial_flow_smoke.gd`：驗證左上任務框能顯示目的地、方向與距離。

## 限制

- 校園和蜘蛛採程序化幾何模型，尚未替換為外部高細節美術資產。
- 蜘蛛逃離流程是短段教學追逐；10 秒後自動回到表世界，玩家也能按 Esc 提早返回。
- Godot 主機環境回報根憑證與寫入 `.godot`／使用者日誌目錄警告；腳本掃描及兩項 smoke tests 的執行結果不受阻。

## 階段確認

第十三階段完成，等待使用者檢視；確認後才進入第十四階段。
