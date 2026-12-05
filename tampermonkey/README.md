# CGU 選課輔助油猴腳本

在長庚大學的課程預選頁顯示海報樣式的右側面板。週課表會讀取表格上已顯示的校方志願，並與暫排課程一起標示時段與衝堂。Dcard 按鈕會開啟長庚板的課名搜尋。

## 安裝與試用

1. 安裝或更新 [CGU 選課輔助腳本](https://raw.githubusercontent.com/WeiChengTW/CodexCGU/main/tampermonkey/cgu-course-overlay.user.js)。
2. 登入長庚大學課程預選。預選期間可從「新增志願」視窗使用「加入課表」暫排。也可單獨開啟課程查詢暫排。[課程預選](https://catalog.cgu.edu.tw/booking) · [課程查詢](https://catalog.cgu.edu.tw/course)
3. 若 GitHub Raw 尚未提供資料，在面板選擇「匯入本機 rules.json」，開啟 `data/rules.json`。
4. 在面板選「開啟成績查詢以匯入」，登入並等待校方的成績表載入，再按「匯入本頁成績」。若有抵免紀錄，等「抵免學分核准結果」載入後再匯入。返回預選頁，選擇系所、入學年度與修業組別。
5. 查看必修、系內選修、通識與有規則可比對的專業領域。待確認科目可查開課單位，學分欄也可依校方確認結果補填。

已修學分採用成績表的「實得學分」。已修進度與暫選後的試算分開顯示。已達成的學分類別會提示無須補修。有可確認的缺口時，每項缺口列一門學分最接近的課程，同樣接近時優先顯示可補足的課程。各系選修門檻依入學年度，通識課程則對照實際修課學期。重複、抵免或歸屬不明的科目需依校方認列結果確認。

目前有八組入學年度缺少可採用的本地系所規則，包括機械 115、電子 114–115、工設 115，以及醫學科學學士學位學程 112–115。

匯入紀錄儲存在此瀏覽器的 Tampermonkey 腳本空間，可在面板清除。切換系所、入學年或修業組別時，可以自行選擇是否套用現有的匯入紀錄。「查開課單位」只會把待確認科目的科目代號及修課學期送到校方公開課程目錄。GitHub Raw 提供的是公開規則 JSON。正式送出與調整志願由校方原頁面處理。

## 更新腳本或規則

在儲存庫根目錄執行。匯出工具會以唯讀模式開啟 SQLite。

```bash
python3 tampermonkey/build_rules_json.py --db cgu_courses_mysql/cgu_courses.db
python3 tampermonkey/build_userscript.py
node --test tampermonkey/*.test.cjs
```

匯出預設採用本機 `cgu_courses_mysql/cgu_courses.db`，沒有該檔案時使用專案根目錄的 `cgu_courses.db`。可用 `--db` 指定來源。打包工具會合併 `schedule.js`、`graduation.js`、`transcript.js` 與入口 `overlay.js`。

把產出的 `cgu-course-overlay.user.js` 和 `data/rules.json` 一起發布到 GitHub 的 `main/tampermonkey/`，即可透過 Raw 安裝與載入規則。若更換儲存庫或分支，在 `overlay.js` 更新安裝與資料網址後重新打包。

`sql/overlay_queries.sql` 記錄依照現有 SQLite 結構查詢課程、系所門檻、通識與學程的方法。
