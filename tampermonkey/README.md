# CGU 選課輔助油猴腳本

在長庚大學的課程預選頁顯示海報樣式的右側面板。週課表會讀取表格上已顯示的校方志願，並與暫排課程一起標示時段與衝堂。Dcard 按鈕會開啟長庚板的課名搜尋。

## 安裝與試用

1. 在 Tampermonkey 建立新腳本，貼上 `cgu-course-overlay.user.js` 並儲存。
2. 登入長庚大學課程預選。預選期間可從「新增志願」視窗使用「加入課表」暫排。也可單獨開啟課程查詢暫排。[課程預選](https://catalog.cgu.edu.tw/booking) · [課程查詢](https://catalog.cgu.edu.tw/course)
3. 若 GitHub Raw 尚未提供資料，在面板選擇「匯入本機 rules.json」，開啟 `data/rules.json`。
4. 選擇系所、入學年度和適用的修業組別，依成績單填寫已認列學分。已知為零的項目可填 0。文字門檻可依校方審查結果自行標記。

已修學分和暫選後的試算分開顯示。通識會依入學年度和領域計算，課程建議參考所選開課學期，系所建議則標明科目表來源。學程的申請及抵免以來源與系辦審查為準。未收錄的系所年度、缺欄或來源相互矛盾的門檻顯示待確認。

目前有八組入學年度缺少可採用的本地系所規則，包括機械 115、電子 114–115、工設 115，以及醫學科學學士學位學程 112–115。

腳本向公開課程目錄查班別節次。暫排與已修資料存於此瀏覽器，校方志願僅在頁面開啟時讀取，正式送出與調整志願仍由原頁面處理。

## 更新腳本或規則

在儲存庫根目錄執行。匯出工具會以唯讀模式開啟 SQLite。

```bash
python3 tampermonkey/build_rules_json.py
python3 tampermonkey/build_userscript.py
node --test tampermonkey/*.test.cjs
```

編輯入口是 `overlay.js`，打包工具會合併 `schedule.js`、`graduation.js` 與入口。把產出的 `cgu-course-overlay.user.js` 和 `data/rules.json` 一起發布到 GitHub 的 `main/tampermonkey/` 後，就能透過 Raw 安裝與載入規則。若更換儲存庫或分支，請在 `overlay.js` 更新安裝與資料網址後重新打包。

`sql/overlay_queries.sql` 記錄依照現有 SQLite 結構查詢課程、系所門檻、通識與學程的方法。
