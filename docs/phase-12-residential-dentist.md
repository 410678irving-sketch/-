# 第十二階段：住宅區與牙醫怪

## 完成內容

- 建置傍晚色調住宅街：道路、人行道、門牌、住宅立面、路樹、路燈與區域招牌；建物以碰撞封閉，住宅街不是空白傳送點。
- 住宅區接入非同步區域管理器，含跨區觸發、地圖探索區域及返回社區街道的轉場。
- 新增居民林阿姨與年齡差問題：哥哥 12 歲、妹妹 8 歲，兩年後同時增加 2 歲，兩人仍相差 4 歲。
- 新增住宅差不變裡世界：可觀察兩數同增／同減、三層提示、答錯重試與 9/5 練習；通過後回到原位置並重新開啟居民原題。
- 新增牙醫怪：老舊醫師袍、異常面具與牙齒、牙科工具；有巡邏、視線偵測、腳步聲吸引、警戒、追逐與搜尋行為，警戒／追逐時播放金屬牙科工具聲。
- 住宅街配置三個置物櫃、兩間安全室與記錄設備。
- 修正牙醫怪沿用三色豆外觀的初始化問題，並以專屬測試鎖定正確外觀與聲音偵測。
- 後續修正戶外道路封鎖：一般道路與人行道只作視覺表面，由連續地面承托；移除通往住宅區前的封路牆，只有封閉建物與未開放邊界保留阻擋。
- 將狗的雙眼向臉部前表面移動，避免眼睛埋在頭部內。
- 戶外新增成批繪製的花圃、花朵、消防栓與路燈柱；中心區在四個數學區任務完成前只顯示一般道路，完成後才顯示中央避難所，且存檔保留完成狀態。

## 主要檔案

- `scripts/world/residential_environment.gd`
- `scenes/world/residential.tscn`
- `scripts/interactables/residential_resident.gd`
- `scenes/interactables/residential_resident.tscn`
- `scripts/world/residential_otherworld_lesson.gd`
- `scenes/world/residential_otherworld.tscn`
- `scripts/monsters/dental_monster.gd`
- `scenes/monsters/dental_monster.tscn`
- `scripts/monsters/monster_ai.gd`
- `scripts/world/world_zone_manager.gd`

## 驗證

Godot 4.7.2 headless 執行原有 11 個必要 smoke tests 與住宅區兩項新測試，全部通過。後續修正另重跑超市道路／狗模型、住宅區通行／中心解鎖、住宅跨區流程與存讀檔共 4 項測試，全部通過。專項測試檢查一般道路沒有阻擋碰撞、狗眼位置、中心區四區門檻及存檔保留完成區域。

## 限制

- 本階段新增的路樹、住宅外觀與牙醫怪是程序化 3D 模型，尚未使用外部高細節模型資產。
- 平板實機與匯出版本未在本階段測試。
- Godot headless 仍回報主機根憑證讀取警告；測試 exit code 均為 0。

## 階段確認

本階段完成，等待使用者檢視；確認後才進入第十三階段。
