// 綁定至 Google 試算表後，先在編輯器執行 setup。
const SHEET_NAME = '遊戲通關紀錄';
const HEADERS = [
  '伺服器收到時間', '紀錄代碼', '玩家代碼', '遊戲版本',
  '通關秒數', '復活次數', '下修次數'
];

function setup() {
  const spreadsheet = SpreadsheetApp.getActiveSpreadsheet();
  if (!spreadsheet) throw new Error('請從 Google 試算表的「擴充功能 → Apps Script」執行 setup。');
  PropertiesService.getScriptProperties().setProperty('SPREADSHEET_ID', spreadsheet.getId());
  const lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    getLogSheet_(spreadsheet);
  } finally {
    lock.releaseLock();
  }
}

function doGet() {
  return json_({ok: true, service: 'zero-zone-records', schema_version: 1});
}

function doPost(e) {
  let data;
  try {
    const body = e && e.postData && e.postData.contents;
    if (typeof body !== 'string' || body.length > 4096) return json_({ok: false, error: 'invalid_body'});
    data = JSON.parse(body);
  } catch (_) {
    return json_({ok: false, error: 'invalid_json'});
  }
  if (!validRecord_(data)) return json_({ok: false, error: 'invalid_record'});

  const id = PropertiesService.getScriptProperties().getProperty('SPREADSHEET_ID');
  if (!id) return json_({ok: false, error: 'setup_required'});
  const lock = LockService.getScriptLock();
  if (!lock.tryLock(10000)) return json_({ok: false, error: 'busy'});
  try {
    const sheet = getLogSheet_(SpreadsheetApp.openById(id));
    const last = sheet.getLastRow();
    if (last > 1) {
      const found = sheet.getRange(2, 2, last - 1, 1).createTextFinder(data.run_id)
        .matchEntireCell(true).findNext();
      if (found) return json_({ok: true, duplicate: true});
    }
    sheet.appendRow([
      new Date(), data.run_id, data.player_code || 'anonymous', data.game_version,
      data.duration_seconds, data.revival_count, data.scaffold_uses
    ]);
    SpreadsheetApp.flush();
    return json_({ok: true, duplicate: false});
  } catch (error) {
    console.error('Record write failed: ' + error.message);
    return json_({ok: false, error: 'write_failed'});
  } finally {
    lock.releaseLock();
  }
}

function validRecord_(data) {
  if (!data || typeof data !== 'object' || Array.isArray(data)) return false;
  if (data.schema_version !== 1) return false;
  if (typeof data.run_id !== 'string' || !/^[a-f0-9]{32,64}$/.test(data.run_id)) return false;
  if (typeof data.game_version !== 'string' || !/^[a-zA-Z0-9][a-zA-Z0-9._-]{0,39}$/.test(data.game_version)) return false;
  if (data.player_code != null &&
      (typeof data.player_code !== 'string' || !/^[a-zA-Z0-9_-]{1,32}$/.test(data.player_code))) return false;
  return integerInRange_(data.duration_seconds, 0, 31536000) &&
    integerInRange_(data.revival_count, 0, 1000000) &&
    integerInRange_(data.scaffold_uses, 0, 1000000);
}

function integerInRange_(value, min, max) {
  return Number.isSafeInteger(value) && value >= min && value <= max;
}

function getLogSheet_(spreadsheet) {
  let sheet = spreadsheet.getSheetByName(SHEET_NAME);
  if (!sheet) sheet = spreadsheet.insertSheet(SHEET_NAME);
  if (sheet.getLastRow() === 0) {
    sheet.getRange(1, 1, 1, HEADERS.length).setValues([HEADERS]);
    sheet.setFrozenRows(1);
  } else {
    const existing = sheet.getRange(1, 1, 1, HEADERS.length).getValues()[0];
    if (existing.some((value, index) => value !== HEADERS[index])) {
      throw new Error('紀錄工作表欄位與程式設定不一致。');
    }
  }
  return sheet;
}

function json_(value) {
  return ContentService.createTextOutput(JSON.stringify(value))
    .setMimeType(ContentService.MimeType.JSON);
}
