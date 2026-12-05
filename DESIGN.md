---
name: CGU Course Selector
description: 長庚大學選課規劃工具的橘紫視覺規格
---

<!-- SEED: established with the user before implementation; re-run $impeccable document once there's code to capture the actual tokens and components. -->

# CGU 選課網站視覺規格

## Overview

選定方向為 **橘紫課程索引**。配色與資訊密度源自 [CGU 專案海報](poster.jpeg)。米白底承載課程與時段資料，橘色標出主要動作，紫色讓目前頁籤與選取狀態容易辨認。

選取課程時，同時標出課程列與週課表上的對應時段。發生衝堂時，在兩處顯示相同的時段與相關課名，讓學生能從搜尋結果直接定位衝突。

## Colors

| 色彩 | 規劃值 | 用途 |
| --- | --- | --- |
| 橘 | `#FFA31A` | 主要按鈕與品牌識別，搭配深色文字 |
| 紫 | `#5B2A86` | 選取、目前頁籤與鍵盤焦點 |
| 米白 | `#FFF8EC` | 頁面底色 |
| 白 | `#FFFFFF` | 課程表與主要操作區 |
| 深棕 | `#2E241B` | 主要文字 |
| 淺棕 | `#E8DCC8` | 裝飾性分隔線 |
| 紅 | `#D9504B` | 衝堂標記與外框，警示小字使用深色 |

警示同時顯示文字與圖示。實作時逐一驗證按鈕、控制項邊界及各狀態的 WCAG AA 對比。

## Typography

沿用規格中的 Albert Sans、Noto Sans TC 與 JetBrains Mono 提案。繁體中文課名優先閱讀，課號與數字靠欄位對齊，學分和節次使用等寬數字。實際字體載入與中文換行在網頁可執行後驗證。

## Layout

桌面保留可並讀的資料表與週課表，採用固定欄位順序和清楚的表頭。窄版維持搜尋與課程操作的優先順序，透過「我的規劃」入口切換至清單與課表。詳細首屏、互動和驗收條件見 [選課系統設計規格](docs/superpowers/specs/2026-12-05-cgu-course-selector-design.md)。

## Elevation & Depth

以背景明度與細邊框區分操作區。表格與課表保持平整，陰影用來辨識浮在內容上方的選單。

## Shapes

外層面板沿用 14px 圓角提案。資料列靠水平線分隔，課表色塊沿節次格對齊。

## Do's and Don'ts

- 課程列保持課名、時段與加入狀態可掃讀，主要操作使用熟悉的網頁控制項。
- 對應課程被選取時，以文字和樣式同步標示課程列與課表。減少動態效果設定下直接切換狀態。
- 使用「加入規劃」與「已加入規劃」清楚標示操作結果。
