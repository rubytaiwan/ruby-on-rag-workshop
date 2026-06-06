# Session Outline

> [English version below](#english-version)

## 目錄

- [1. Demo：建置成功長什麼樣子](#1-demo建置成功長什麼樣子)
- [2. 本專案的範圍](#2-本專案的範圍)
- [3. 使用的框架與套件](#3-使用的框架與套件)
- [4. 環境建置](#4-環境建置)
- [5. 檔案結構導覽](#5-檔案結構導覽)
- [6. 上半場 NLP Basics 對應到程式碼哪裡](#6-上半場-nlp-basics-對應到程式碼哪裡)
- [7. 延伸挑戰題](#7-延伸挑戰題)
  - [小試身手](#小試身手)
  - [進階延伸](#進階延伸)

---

## 1. Demo：建置成功長什麼樣子

用已經跑起來的環境，快速操作展示過主要功能，讓學員對目標終點有具體印象。

## 2. 本專案的範圍

說明本次活動聚焦的部分、與刻意捨棄的部分
→ 詳見 README [關於本專案](README.md#關於本專案)

## 3. 使用的框架與套件

→ 詳見 README [使用到的技術](README.md#使用到的技術)

## 4. 環境建置

從乾淨狀態重建，讓學員跟著操作。
此階段預期會遇到不少問題，請助教們多多觀察協助大家 🙏🏻

→ 詳見 README [開發環境設置](README.md#開發環境設置)

## 5. 檔案結構導覽

視現場情況，可能趁 `bin/setup` 等待時進行。

→ 詳見 README [專案結構](README.md#專案結構)

## 6. 上半場 NLP Basics 對應到程式碼哪裡

→ 詳見 README [本專案 RAG 基本流程](README.md#本專案-rag-基本流程)

## 7. 延伸挑戰題

### 小試身手

#### Prompt 調整與優化

試著修改 Prompt，觀察不同指令對回答風格與準確度的影響。

#### 參數最佳化實驗

調整 `CHUNK_SIZE`、`CHUNK_OVERLAP`、`TOP_K_RESULTS`、`SIMILARITY_THRESHOLD` 等參數，觀察對檢索結果品質的影響，找出適合你知識庫的最佳組合。

#### 探索 RubyLLM 的功能

可以瀏覽 [RubyLLM 文件](https://rubyllm.com)，試著整合本專案尚未使用的功能。

### 進階延伸

#### 支援非 Markdown 文件

目前系統只支援 Markdown 格式，若使用者想上傳 PDF 或 Word 等文件，你會如何調整索引流程？

#### 活用既有 Metadata

若 Markdown 文件本身就含有 YAML Front Matter 或自訂 Metadata 段落，可以如何在切塊時加以保留，並活用在檢索上？

#### 讓 Chatbot 回答出圖片

目前的 RAG 流程只處理文字，若知識庫文件中包含圖片，你會如何讓 chatbot 能夠「回答出圖片」？

#### 實作 Hybrid Search

向量搜尋和關鍵字精確匹配各有哪些長處？你會如何實作 Hybrid Search（向量搜尋 ＋ 全文搜尋）？

---

## English Version

> [回到中文版](#session-outline)

### Table of Contents

- [1. Demo: What a Successful Setup Looks Like](#1-demo-what-a-successful-setup-looks-like)
- [2. Project Scope](#2-project-scope)
- [3. Frameworks and Gems](#3-frameworks-and-gems)
- [4. Environment Setup](#4-environment-setup)
- [5. File Structure Walkthrough](#5-file-structure-walkthrough)
- [6. Connecting NLP Basics to Code](#6-connecting-nlp-basics-to-code)
- [7. Extension Challenges](#7-extension-challenges)
  - [Quick Wins](#quick-wins)
  - [Advanced](#advanced)

---

### 1. Demo: What a Successful Setup Looks Like

Walk through the main features using a pre-built environment, so attendees have a concrete picture of what they're working toward.

### 2. Project Scope

Explain what this project focuses on and what is intentionally left out.
→ See README [About](README.md#about)

### 3. Frameworks and Gems

→ See README [Tech Stack](README.md#tech-stack)

### 4. Environment Setup

Rebuild from a clean state so attendees can follow along.
TAs — please keep an eye out and help people who get stuck. 🙏

→ See README [Development Setup](README.md#development-setup)

### 5. File Structure Walkthrough

May be done during the `bin/setup` wait time, depending on the pace.

→ See README [Project Structure](README.md#project-structure)

### 6. Connecting NLP Basics to Code

→ See README [RAG Workflow](README.md#rag-workflow)

### 7. Extension Challenges

#### Quick Wins

##### Prompt Tuning

Modify the prompt and observe how different instructions affect response style and accuracy.

##### Parameter Optimization

Adjust `CHUNK_SIZE`, `CHUNK_OVERLAP`, `TOP_K_RESULTS`, and `SIMILARITY_THRESHOLD`. Observe the impact on retrieval quality and find the best combination for your knowledge base.

##### Explore RubyLLM

Browse the [RubyLLM docs](https://rubyllm.com) and try integrating features the project hasn't used yet.

#### Advanced

##### Support Non-Markdown Documents

The system currently only accepts Markdown files. How would you adjust the indexing pipeline to support PDF or Word uploads?

##### Leverage Existing Metadata

If a Markdown document contains YAML Front Matter or custom metadata sections, how would you preserve that data during chunking and use it to improve retrieval?

##### Return Images in Answers

The current RAG pipeline only processes text. If the knowledge base contains images, how would you make the chatbot able to return images in its answers?

##### Implement Hybrid Search

What are the strengths of vector search vs. exact keyword matching? How would you implement Hybrid Search (vector search + full-text search)?
