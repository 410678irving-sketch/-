# GAS 通關紀錄接收服務

此服務將通關時間、復活次數與下修次數寫入 Google 試算表。只接收匿名代碼及遊戲統計，不需要姓名或電子郵件。

## 建立與部署

1. 在 Google 雲端硬碟新增試算表，例如「零號封鎖區－通關紀錄」。
2. 在試算表選擇「擴充功能 → Apps Script」。
3. 將編輯器中的程式換成同資料夾的 `Code.gs` 全部內容，儲存。
4. 在函式選單選 `setup`，按「執行」，依 Google 畫面授權。試算表會新增「遊戲通關紀錄」分頁及欄名。
5. 選「部署 → 新增部署 → 網頁應用程式」。執行身分選「我」。測試時若需要免登入接收，存取權選「任何人」，實際選項依帳號及學校管理政策而異。
6. 按「部署」，複製結尾為 `/exec` 的網址。請保留網址供 Godot 串接。
7. 在瀏覽器開啟網址，應看到 `{"ok":true,...}`。

## 測試寫入

在 PowerShell 將網址換成你的 `/exec` 網址，再執行：

```powershell
$url = "貼上你的 /exec 網址"
$body = @{
  schema_version = 1
  run_id = [guid]::NewGuid().ToString("N")
  player_code = "TEST"
  game_version = "test"
  duration_seconds = 120
  revival_count = 2
  scaffold_uses = 3
} | ConvertTo-Json
Invoke-RestMethod -Uri $url -Method Post -ContentType "application/json" -Body $body
```

回傳 `ok: true` 後，確認試算表出現 TEST 紀錄。測完可手動刪除該列。同一個 `run_id` 重送會回傳 `duplicate: true`，不會新增重複列。

## 遊戲送出的格式

以 POST 傳送 JSON 到 `/exec`，Content-Type 為 `application/json`。每次通關產生一個新的 32 位小寫十六進位 `run_id`，重試沿用同一個值。`player_code` 可省略，預設為 anonymous。統計欄位必須是非負整數。

```json
{
  "schema_version": 1,
  "run_id": "0123456789abcdef0123456789abcdef",
  "player_code": "P001",
  "game_version": "1.0.0",
  "duration_seconds": 120,
  "revival_count": 2,
  "scaffold_uses": 3
}
```

請檢查回應 JSON 的 `ok`。Google Content Service 可能重新導向至 `script.googleusercontent.com`，HTTP 用戶端需允許重新導向。網頁版還需實測瀏覽器的跨來源限制。

## 更新與安全

- 修改程式後，至「部署 → 管理部署作業 → 編輯」，選擇新版本並部署。沿用同一部署即可保留網址。
- 公開 Web App 允許知道網址的人送資料，輸入驗證與去重無法證明紀錄來自真實玩家。正式學生使用前，請依學校規範評估登入、驗證、流量限制及資料保存政策。不要將學生姓名、憑證或紀錄提交至 GitHub。
- Google Apps Script 有執行配額。全班同時測試時應先小規模驗證，遇到 `busy` 可稍後重試。
- Godot 已設定通關上傳，送出結果會顯示在通關紀錄畫面。失敗紀錄保留於本機，連線恢復後自動重試。
- 桌面版已測試 GAS 寫入與回應。網頁版仍需在實際發布網域驗證跨來源請求。
