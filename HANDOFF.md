# CGU 選課系統接手文件

目前斷點是可執行的本機版：iCGU 登入同步修課與成績，依 SQL 規則計算畢業學分缺口並提供選課建議。從專案根目錄執行 `npm ci` 和 `npm run dev` 即可試用。

## 最新驗證（2026-12-05）

- 實站同步三次皆穩定：10 個學期、**62 筆修課紀錄、56 筆成績**。修正了當期學期（初始畫面）在課程 API 回來前被當成空學期的問題。
- 成績來自 iCGU 成績頁 `/stugrade` 背後的 `IsService/api/Course/GetStudentGrade`，一次回傳全部學期，含 `SCORE`、`PASS`、`CREDIT`。`CALL_ID` 即科目代號。實站只看過 `PASS="1"`，不及格的值未確認。
- 學生姓名從校方學籍欄「資工系12級甲班 學號 姓名」解析，存在 `student_imports.student_name`。
- `npm test`（29 項）與 `npm run build` 通過。已用合成資料驗證服務重啟、兩個帳號隔離、同步失敗保留舊資料與登出後保留紀錄。先前已用 Chrome 驗證桌面與手機版畢業學分頁。

## 目前功能

- 示範課程資料已移除。進入網站時，本機尚未儲存學籍就顯示登入頁；儲存後進入畢業學分進度頁，右上角顯示學生姓名與「重新同步」。
- 選課規劃頁 `/plan`（[course-selector.tsx](src/pages/course-selector.tsx)）：`GET /api/sections` 一次取最新開放學期全部開課（約 2000 班，伺服器記憶體快取 10 分鐘），用 `PTIMELIST` 排週課表與檢查衝堂；規劃清單存 localStorage `cgu-plan`。「只看我需要的課」用畢業檢核的缺修必修與建議課名比對開課，系上的課只認本系開的班、排除研究所。
- 榮譽學程進階專業依簡章「採計為所屬學系自由學分」，學分走他系選修→系選修→自由學分；「榮譽學程：進階專業」那列只記進度，不重複加進畢業總學分。
- 修課名稱只比科目表必修多一個「學」（普通物理學(1)／普通物理(1)）直接算必修；其他名稱互相包含的列在「注意」區請使用者確認（沒有官方新舊課名對照表）。
- [登入頁](src/pages/login.tsx) 啟動本機 iCGU 同步（修課清單＋成績＋姓名），再確認入學年度、系所、榮譽學程。
- [畢業學分進度頁](src/pages/audit.tsx)：各類學分、缺的必修、系選修領域分配（可手動改歸類）、選課建議、超修不採計、需自行確認的規定。「把當期修課中的課程也算進去」與領域手動歸類存在瀏覽器 localStorage。
- 計算引擎在 [server/audit.ts](server/audit.ts)，規則全部從 `cgu_courses.db` 讀取：
  - 課名用 NFKC 正規化比對（iCGU 半形括號、規則庫全形括號）。`courses.course_code` 是空的，無法用科目代號比對。
  - 每類學分有上限，超過的先移到自由學分（畢業學分減必修、選修、通識），再滿就列為超修。
  - 榮譽學程：英文專修學習抵通識英文、青年領袖論壇抵多元，這兩類**優先**採計；批判性思考抵任一核心領域，**最後**才算，以補到真正缺的領域。進階專業課另計 3 學分。
  - 他系選修（含學院共構）先受 `external_elective_max` 限制，再算進系選修。
  - 系選修領域：每門跨領域課只能算一個領域，窮舉所有分配找出達標領域數最多、其次最接近門檻的組合；使用者指定的歸類優先。建議會先補離門檻最近的領域。
- API：`GET /api/me`、`GET /api/course?section=…|name=…`、`POST /api/auth/logout`、`GET /api/audit?current=0|1&domains={課名:領域}`，皆只接受本機請求。
- 各類學分可展開看計算明細（每門課採計幾學分、榮譽抵免、他系選修、歸入哪個領域、由哪類超出移入、超修不計）；系必修展開會列出尚未修的必修。他系選修是「上限」，只在規則庫有 `external_elective_max` 時顯示。
- 抵免學分：同步時一併讀成績頁的 `GetStudentUnderStudies`（`APPROVED` 為核准學分，0 代表未核准、略過），存進 `imported_grades`（`note='抵免'`），明細標示「抵免」。
- 課程詳細資料彈窗（[CourseDialog.tsx](src/components/CourseDialog.tsx)）：本機伺服器代查 iCGU 公開 API `GetCourseSections`（不需登入，見 [server/course.ts](server/course.ts)）。修過的課用開課序號查；建議課程用課名查最新開放學期，沒開再查前一個正規學期並註明；名稱不完全相同時（「普通物理(2)」vs「普通物理學(2)」）以去掉編號的課名查、標示「名稱相近」。
- 登出會撤銷本機登入並清除 iCGU 登入狀態與瀏覽器偏好，已儲存的學資留在本機資料庫。
- 沒有括號編號的必修（如「體育」）用課名開頭比對修課紀錄（「體育大一(1)」）。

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
| [`server/cgu-history.ts`](server/cgu-history.ts) | 讀取校方學籍欄、切換學期及判斷修課表載入狀態 |
| [`server/cgu-sync.ts`](server/cgu-sync.ts) | 本機同步服務、欄位解析與 SQLite 寫入 |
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

## 資料庫與待接功能

- `cgu_courses.db` 來自 `main` 的 `f749351`。系選修領域規則原本只存在 PDF 文字，已整理成 [scripts/rules/csie-elective-domains.sql](scripts/rules/csie-elective-domains.sql) 並套用到 `program_requirements`（資工 112–115：四領域、至少 2 領域各 12 學分、他系上限 112/113 為 6、114/115 為 9）。同時修正 112/113「人工智慧」領域被切成「人」「工智慧」。腳本可重複執行。
- 其他系所的領域規則也只在 `source_documents.extracted_text` 裡，還沒結構化；沒有規則的系所不做領域檢查、他系選修暫不設上限。
- 114/115 資工「人工智慧學系大三以上課程最多 12 學分可認列人工智慧領域」尚未實作。
- 科目表課名與實際開課名稱不一致（例：化材必修「普通物理(1)」實際為「普通物理學(1)」）時，計算會把它當成他系選修、必修顯示未修。需要「課程對應／抵免」資料才能正確處理。
- 本機同步資料存於 `~/.cgu-course-selector/student-records.sqlite`，可用 `CGU_PRIVATE_DIR` 指定。`user` 保存學號、姓名、學籍、榮譽學程、最後同步時間與學分摘要，修課和成績用同一匯入識別關聯。學分頁可從儲存資料依最新規則重算。
- 同一瀏覽器可在服務重啟後使用原本的登入狀態。登出撤銷登入並清除專用 Chrome 設定檔，資料庫保留。再次以同一校方帳號登入可讀取舊紀錄；「重新同步」才更新已存批次。只有一份已確認的舊版匯入時，可用登入頁的「使用上次儲存的資料」完成一次性本機移轉。
- 對外測試仍需選定雲端主機及資料庫。現行後端只對本機提供服務，校務同步依賴同一個專用 Chrome 設定檔。公開環境須以每位測試者各自驗證的校方身分綁定匯入與查詢，並確保測試帳號間資料隔離。現有 MySQL 匯出腳本處理公用規則庫。
- 當期開課：iCGU `/course` 背後是 `IsService/api/Course/GetCourseSections`（可依 termid、departmentid、sectionid、call_id 等查詢），回傳時段、人數、教室、教學大綱欄位。課程詳細資料是頁面內彈窗、沒有獨立網址；網址參數只支援 `?d=`（base64 單位代碼）與 `?t=`（base64 教師名）。尚未串接。

## 下一步

1. 串接 `GetCourseSections` 當期開課，選課建議只推本學期有開的課，並恢復課程搜尋、加入規劃、週課表與衝堂檢查（以真實資料重做）。
2. 決定課程詳細資料的呈現方式（見對話：官網無單課網址）。
3. 把其他系所的領域規則結構化進 `program_requirements`。
4. 與插件分支對齊共用 API（`/api/audit` 的回傳格式可直接作為畢業學分進度來源）。

## 交接注意事項

- 不要把 `.env`、登入狀態、MOOCS 密碼、API key、修課資料或 mitmproxy capture 加入 Git。
- 不要把畢業規則複製到前端或油猴插件，兩邊只讀共享 API 結果。
- 不要把正式選課送出誤寫成第一版功能。第一版只建立規劃清單與衝堂檢查。
- `DESIGN.md` 是視覺世界規格，surface brief 是選課頁的頁面契約，兩者要同時遵守。
- `poster.jpeg` 是參考資產，不要直接把海報排版複製成網頁。
