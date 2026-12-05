# CoedxCGU

長庚大學選課規劃網站。可查詢課程、組合篩選條件、排週課表與檢查衝堂。

## 本機執行

使用 Node.js 22.13 以上版本。

```sh
npm ci
npm run dev
```

瀏覽終端機顯示的網址，預設為 <http://localhost:5173/>。可從「排課表」查詢當期開課並暫排課程。

「按課表篩選」可直接點選星期與節次。

## 本機修課匯入

在「登入與修課紀錄」選擇「開始 iCGU 登入同步」，並在開啟的 Google Chrome 視窗完成校方登入。登入狀態會保存在專案專用的本機 Chrome profile，後續同步會沿用尚未過期的 session，只有校方 session 失效時才需要重新登入。匯入後可手動補填入學年度、系所與榮譽學程。

課程規則資料庫 `cgu_courses.db` 來自 `main`。可用 `npm run catalog:export` 重產公開課程與通識規則索引。

同步器會讀取已登入 iCGU 頁面的修課清單，依開課學期選單逐學期擷取開課序號、科目代號、開課單位、課程名稱、授課教師、學分、上課時間與狀態，並寫入本機資料庫。尚未完成正式 API 後端部署。

```sh
npm test
npm run build
```

校務登入、共用 API、資料庫與 SQL 畢業規則的進度見 [接手文件](HANDOFF.md)。

## 油猴腳本

在校方課程預選頁顯示課表、衝堂及畢業學分進度。使用 Tampermonkey [安裝油猴腳本](https://raw.githubusercontent.com/WeiChengTW/CodexCGU/main/tampermonkey/cgu-course-overlay.user.js)，或查看[安裝與成績匯入說明](tampermonkey/README.md)。
