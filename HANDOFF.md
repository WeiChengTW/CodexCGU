# CGU 選課系統接手文件

目前斷點是可執行的前端示範版。從專案根目錄執行 `npm ci` 和 `npm run dev` 即可試用。

## 示範版進度

- 已完成課程搜尋、六種篩選、加入與取消規劃、週課表、衝堂提示與規劃學分統計。學生加入後才會在清單與週課表看到課程。
- 「按課表篩選」可點選單一節次，再點一次清除。星期與節次下拉選單同步更新，其他搜尋條件保留。
- 示範課程在 [courses.ts](src/data/courses.ts)。開啟或重新整理頁面時，規劃清單為空。
- [登入頁](src/pages/login.tsx) 可啟動本機 iCGU 修課匯入，並提供入學年度、系所與榮譽學程的手動補填欄位。登入 cookie 保存在 `~/.cgu-course-selector/browser-profile`，後續同步會沿用 session。
- 頁面入口是 [course-selector.tsx](src/pages/course-selector.tsx)。[PlanningPanel.tsx](src/components/PlanningPanel.tsx) 顯示規劃與課表，[schedule.ts](src/lib/schedule.ts) 提供時段重疊計算及搜尋篩選。
- `npm test` 執行規則測試，`npm run build` 執行 TypeScript 檢查與正式建置。已用 Playwright MCP 驗證桌面與手機的搜尋、加入、移除、衝堂及課表連動。

## 目前結論

- 第一版做學生選課規劃與衝堂檢查。
- 網站負責課程搜尋、篩選、加入規劃、週課表與學分摘要。
- 正式送出選課仍回到長庚校務系統完成。
- 油猴插件負責在校務系統頁面顯示畢業學分進度。
- 網站與油猴插件共用後端 API 與資料庫。
- 系所與通識規則來源是 `main` 的 `cgu_courses.db`。學籍選單從資料庫取得系所與入學年度。
- 登入沿用長庚校務系統身份。
- 裝置策略是桌面優先，手機可以完成核心操作。
- 前端採 React、TypeScript 與 Vite。此技術選擇由使用者授權決定。
- 視覺方向已選定為 **橘紫課程索引**。

## 已選定的設計方向

第一屏使用左寬右窄的兩欄工作區。

- 左側是學期、搜尋、篩選與課程結果表。
- 右側依序顯示週課表、規劃清單與學分摘要。
- 主要操作是課程列上的 `加入規劃`。
- 選取課程時，課程列與週課表的對應時段同步高亮。
- 衝堂在課程列與週課表同時顯示相關課名與時段。
- 視覺保留海報的橘色、紫色、米白色與高資訊密度。
- 路線圖只借用「轉接與關聯」的狀態語法，不把整個頁面做成交通圖。

## 重要檔案

| 檔案 | 用途 |
| --- | --- |
| [`PRODUCT.md`](PRODUCT.md) | Impeccable 產品上下文與長期產品事實 |
| [`DESIGN.md`](DESIGN.md) | 已選定的橘紫視覺世界與設計規則 |
| [`docs/superpowers/specs/2026-12-05-cgu-course-selector-design.md`](docs/superpowers/specs/2026-12-05-cgu-course-selector-design.md) | 完整產品、頁面、API、無障礙與驗收規格 |
| [`.impeccable/surfaces/src-pages-course-selector-tsx.md`](.impeccable/surfaces/src-pages-course-selector-tsx.md) | Impeccable 選課頁 surface brief 與方向契約 |
| [`poster.jpeg`](poster.jpeg) | 原始海報與配色、資訊密度參考 |
| [`.gitignore`](.gitignore) | 本機工具、瀏覽器狀態、proxy capture、credentials 的排除規則 |

## 工具安裝狀態

### 已完成

- Impeccable Skill 已安裝至 `~/.agents/skills/impeccable`。
- Impeccable 官方引擎已下載到專案的 `.impeccable/bin/`。
- Chrome DevTools MCP 已全域安裝並註冊到 Codex，名稱是 `chrome-devtools`。
- Playwright MCP 已全域安裝並註冊到 Codex，名稱是 `playwright`。
- mitmproxy 12.3.1 已安裝在專案隔離環境 `.tools/mitmproxy/`。
- Spectral CLI 6.17.1 已全域安裝，命令是 `spectral`。
- webcrack 2.16.0 已安裝在 `.tools/webcrack/`，命令是 `.tools/webcrack/node_modules/.bin/webcrack`。

### 工具命令

```bash
# Impeccable
IMPECCABLE_HOME="$PWD/.impeccable" \
  ~/.agents/skills/impeccable/scripts/impeccable context

# mitmproxy
.tools/mitmproxy/bin/mitmproxy
.tools/mitmproxy/bin/mitmweb
.tools/mitmproxy/bin/mitmdump

# Spectral
spectral lint <openapi-file>

# webcrack
.tools/webcrack/node_modules/.bin/webcrack <bundle.js> -o <output-dir>

# MCP 設定檢查
codex mcp list
```

兩個 MCP 已寫入使用者層級的 Codex 設定，目前工作階段已用 Playwright MCP 驗證本機網站。

## REA 狀態

「REA」有多個不同的 Reverse Engineering Assistant 專案，目前沒有安裝，避免在名稱不明時引入不相關的逆向工具。後續如果要分析自己有權限的網站或 Electron 應用，請先指定確切的 REA 專案或 npm/GitHub 來源。網站分析仍遵守目標網站服務條款與授權範圍。

## 目前尚未完成

- `cgu_courses.db` 來自 `main` 的 `f749351`，包含課程架構、系所與通識規則。用 `npm run catalog:export` 重產查詢索引。
- 本機同步資料預設存於 `~/.cgu-course-selector/student-records.sqlite`，也可透過 `CGU_PRIVATE_DIR` 指定。每次同步使用獨立匯入識別碼。
- 已確認 iCGU 修課清單欄位包含開課序號、科目代號、開課單位、課程名稱、授課教師、學分、上課時間與狀態。
- 同步器會讀取開課學期選單，逐一切換並匯入所有學期，再以開課序號與課程代號去重。真實帳號的全學期結果仍需下一次實站同步驗證。
- 正式 SSO callback 與個人化選課建議仍待串接。

## 下一步

1. 與插件分支對齊課程與開課識別、規劃紀錄、畢業進度的共享 API 格式。
2. 確認校方 SSO、與之分開的修課資料讀取授權，以及 iCGU 可用的正式 API 或校方核准的匯入方式。
3. 確認匯入紀錄與可用的課程識別，再使用適用的系所、入學年度與全校通識規則計算缺口，並依缺口回傳當期開課建議及規則依據。
4. 把示範課程替換成共用 API，驗證兩端回傳的資料與失敗狀態。

## 交接注意事項

- 不要把 `.env`、登入狀態、MOOCS 密碼、API key、修課資料或 mitmproxy capture 加入 Git。
- 不要把畢業規則複製到前端或油猴插件，兩邊只讀共享 API 結果。
- 不要把正式選課送出誤寫成第一版功能。第一版只建立規劃清單與衝堂檢查。
- `DESIGN.md` 是視覺世界規格，surface brief 是選課頁的頁面契約，兩者要同時遵守。
- `poster.jpeg` 是參考資產，不要直接把海報排版複製成網頁。
