# 0001. Rails API と Vite + TanStack Router の SPA に分けて作る

- 状態: 採用
- 決定日: 2026-12-20
- 実装完了: 2026-12-20（土台の作成まで）
- 関連: [設計書 5章](../design.md#5-全体構成)、[0002](0002-dependency-policy.md)

## 背景

- 画面はブラウザ側で組み立てる CSR（クライアントサイドレンダリング）で作ると、先に決めていた
- 利用者は本人だけなので、SEO（検索エンジン向けの最適化）や、最初の表示の速さはほとんど要らない
- 作る人の本業は Rails（バックエンド）で、フロントエンドは別のプロジェクト（Vite + React + TanStack Query）で学習中
- ポートフォリオとして公開するので、2026 年時点で標準的な構成にしたい
- 画面の数は少ないが、カテゴリ・ソースでの絞り込み（F5）がある。絞り込みの状態は URL に持たせ、再読み込みやブックマークでも残るようにしたい

## 検討した選択肢

| 案 | 良い点 | 気になる点 |
|---|---|---|
| A. Rails API ＋ Vite + React + TS + TanStack Query + **TanStack Router** | 絞り込みの状態を型付きの URL クエリとして持てる（`validateSearch`）。ローダー（画面を出す前にデータを読む関数）から TanStack Query を呼べる。学習中の構成の続きになる | Router の分だけ覚えることが増える |
| B. A のルーターを React Router v7（SPA モード、`ssr: false`）にする | 利用者が多く、情報も多い | SPA モードではローダーをルート（最上位）にしか置けず、action も使えない。型の安全さは A に劣る |
| C. Inertia Rails ＋ React（Rails 1つにまとめる） | JSON API・CORS・proxy が要らない。Rails のコントローラーの書き方に近い | API モードをやめることになり、フェーズ2以降に情報源を足すときの API の切り分けがあいまいになる。TanStack Query の学習とつながりにくい |
| D. Next.js（静的出力 `output: 'export'`） | よく知られている | CSR だけで使うと Server Actions・画像最適化・Rewrites・Cookies などが使えず、Next.js を選ぶ利点がほとんど残らない |

- 比べた時点の情報: Vite 8（ビルドは Rolldown）、React Router v7、Inertia Rails、Next.js の静的出力の制約を、それぞれ Context7 で公式ドキュメントを確かめた
- React Compiler（再描画を減らす処理を自動で入れる仕組み）は使わないことにした。`useMemo` などを自分で書いて学ぶため

## 決定と理由

選んだ案: 「A」。理由:

- 絞り込みを URL に持たせる用途に、TanStack Router の型付きクエリがぴったり合う
- Rails の JSON API とフロントを分けておくと、フェーズ2・3で情報源が増えても、それぞれ独立して広げやすい
- 学習中の構成（Vite + React + TanStack Query）をそのまま活かせる

## 結果・影響

- 良くなったこと
  - 開発中は Vite の proxy で `/api` を Rails に転送するので、ブラウザから見ると同じオリジン（同じ配信元）になり、CORS の設定が要らない
  - フロントの依存は 195 個に収まった（devtools を含む）
- 受け入れた欠点
  - 開発中は Rails と Vite の2つを起動する必要がある
  - gem と npm の2種類の依存を管理する（[0002](0002-dependency-policy.md) のルールで確かめる）
  - 本番では、React のビルド結果を Rails から配信するか別に置くかを、デプロイのときに決める必要がある
- 見直す条件
  - 本人以外にも見せる公開ページが必要になり、SEO や最初の表示の速さが大事になったとき
  - 画面がほとんど増えず、ルーターが重荷に感じられたとき
