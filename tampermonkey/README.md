# CGU 選課輔助油猴腳本

在長庚大學的課程預選頁顯示海報樣式的右側面板。週課表會讀取表格上已顯示的校方志願，並與暫排課程一起標示時段與衝堂。Dcard 按鈕會開啟長庚板的課名搜尋。

## 安裝與試用

1. 用已啟用 Tampermonkey 的瀏覽器開啟安裝連結，在擴充功能畫面確認安裝。如果舊版仍啟用，可先停用舊版以避免重複執行。新版可沿用同一瀏覽器內保存的暫排和系所設定，成績需重新匯入。[安裝腳本](https://raw.githubusercontent.com/WeiChengTW/CodexCGU/main/tampermonkey/cgu-course-overlay.user.js)
2. 登入長庚大學課程預選。預選期間可從「新增志願」視窗使用「加入課表」暫排。也可單獨開啟課程查詢暫排。[課程預選](https://catalog.cgu.edu.tw/booking) · [課程查詢](https://catalog.cgu.edu.tw/course)
3. 等待面板從 GitHub Raw 載入 `main` 分支根目錄的 `cgu_courses.db`。連線失敗時可重試或「匯入本機 SQLite」。[SQLite 下載](https://raw.githubusercontent.com/WeiChengTW/CodexCGU/main/cgu_courses.db)
4. 在面板選「開啟成績查詢以匯入」，登入並等待校方的成績表載入，再按「匯入本頁成績」。若有抵免紀錄，等「抵免學分核准結果」載入後再匯入。返回預選頁，選擇系所、入學年度與修業組別。
5. 查看必修、系內選修、通識與有規則可比對的專業領域。待確認科目可查開課單位，學分欄也可依校方確認結果補填。

已修進度採用成績表的「實得學分」與抵免表的核准學分，和暫選試算分開顯示。從舊版更新後，請重新匯入成績以讀取核准數字。已達成的學分類別會提示無須補修。有可確認的缺口時，每項缺口列一門最接近的課程。各系門檻依入學年度，通識課程依實際修課學期分類。

含結構化專業領域規則的系所可自動把跨領域課程分配到其中一個領域，並允許手動調整。面板會顯示適用的他系選修上限與已知的超修學分。修讀榮譽學程者可在系所設定中勾選身分，套用對應的通識抵免。資料不足或修課紀錄有歧義的項目會顯示「待確認」。

匯入紀錄儲存在此瀏覽器的 Tampermonkey 腳本空間，可在面板清除。切換系所、入學年或修業組別時，可以自行選擇是否套用現有的匯入紀錄。「查開課單位」只會把待確認科目的科目代號及修課學期送到校方公開課程目錄。SQLite 由 sql.js 在瀏覽器中唯讀查詢。正式送出與調整志願由校方原頁面處理。

## 更新腳本

在儲存庫根目錄執行。

```bash
python3 tampermonkey/build_userscript.py
node --test tampermonkey/*.test.cjs
```

發布 `main/tampermonkey/cgu-course-overlay.user.js` 供安裝與更新。資料檔所在分支和路徑由 `overlay.js` 的 `DATABASE_BRANCH` 和 `DATABASE_PATH` 設定。面板的規則來源連到 `Hanson` 分支的課程文件。

`sqlite_rules.js` 讀取系所門檻、通識、學程和課程。`build_rules_json.py` 可提供離線查核的 JSON 匯出，匯出時會唯讀開啟指定的 SQLite。`sql/overlay_queries.sql` 提供可在 SQLite 命令列執行的查詢範例。
