# 0003. frontend のファイルを「入口・機能・共通」に分けて置く

- 状態: 採用
- 決定日: 2026-12-21
- 実装完了: 2026-12-21
- 関連: [設計書 5章](../design.md#5-全体構成)、[0001](0001-frontend-stack.md)、#5

## 背景

- タイムライン画面（#5）を作った時点では、`src/components/` に、画面の本体（Timeline）と、その画面でしか使わない部品（EntryCard・Thumbnail・LoadMore）と、それぞれの CSS が同じ階層に並んでいた。どれがページで、どれが部品なのかが、置き場所から分からなかった
- 作る人の本業は Rails で、置き場所で役割が決まる構成（`app/controllers`・`app/views`・`app/views/shared`）に慣れている
- 開発は1人で、AI（Claude Code）と一緒に進める。置き場所の判断が人によっても AI でもぶれないように、短いルールにしたい
- 画面はタイムラインが中心で、小規模のまま続く見込み。情報源は増えるが、その多くは backend の都合で、画面の機能は増えにくい
- 決める前に、フロントエンドの設計・Rails と Vite の CSR・保守性とポートフォリオの3つの観点で、別々に検討した

## 検討した選択肢

| 案 | 良い点 | 気になる点 |
|---|---|---|
| A. `components/` に部品ごとのフォルダを作る（`components/EntryCard/EntryCard.tsx`） | ファイルの並びが整う | ページと部品が混ざる問題は残る |
| B. ルートの中に置く（`routes/-components/`。TanStack Router は名前が `-` で始まるものをルートとして扱わない） | ページ専用の部品をページの近くに置ける | URL の構成と機能のまとまりがずれると、置き場に迷う |
| C. 機能ごとにまとめる（`features/<機能>/`。Bulletproof React の考え方を小さく使う） | 入口（routes）・機能（features）・共通（components）の役割が分かれる。Rails の置き場所の考え方に近い | 機能が1つのうちは、フォルダが1段増えるだけに見える |
| D. CSS を別のフォルダに集める（`styles/`） | Rails の `app/assets/stylesheets` に近い | CSS Modules（部品ごとに閉じた CSS）の利点がなくなる。部品を消すときに CSS が残りやすい |

- 案 C の中でも、次の点を比べた
  - API の型と取得を、機能の中（`features/timeline/api/`）に置くか、`src/api/` に置くか
  - 機能の中を `components/` などで分けるか、平らにするか
  - 汎用に見える部品（Thumbnail）を、最初から共通（`components/`）に置くか
- 比べた時点の情報: TanStack Router の `-` 接頭辞（`routeFileIgnorePrefix`）、Bulletproof React の構成（読み込みの向きを一方向にする、バレルファイルを使わない）を、Context7 でドキュメントを確かめた

## 決定と理由

選んだ案: 「C」を小さく使う。

```
src/
├── routes/            入口: URL とクエリの検証、機能の画面を呼ぶだけ。全体の枠は __root.tsx
├── features/<機能>/   1つの機能でしか使わない部品と CSS（平らに置く）
├── components/        2つ以上の機能で使う見た目の部品（今はない）
├── api/               Rails の API の型と取得（リソース単位）
└── lib/               React に関係しない共通の処理
読み込みの向き: api・lib → components → features → routes（機能どうしは読み込まない）
```

理由:

- 入口・機能・共通の役割が、置き場所で分かる。Rails に当てはめると、routes がルーティングと薄いコントローラー、features が画面ごとのビュー、components が `app/views/shared/` にあたる
- **共通にするのは「2つ以上の機能で使ったとき」だけ**にした。「汎用に見えるか」で決めると判断がぶれる。実際、Thumbnail は汎用に見えたが、`Entry` 型を読み込んでいて、最初から共通に置くと読み込みの向きが崩れることが、検討で分かった
- **API の層は機能の外（`src/api/`）に置いた**。`api/entries.ts` は Rails の `resources :entries` と `EntrySerializer` の受け取る側にあたる。将来の `sources` などは、複数の機能から使う見込みが高い
- 機能の中は平らにした。ファイルが数個のうちは、`components/` などで分けると、かえって読みにくくなる
- CSS は同じ名前の `.module.css` を部品の隣に置く。部品と一緒に動かしたり消したりできる
- バレルファイル（まとめて書き出し直すだけの `index.ts`）は使わない。Vite で使わないコードを除く処理（tree shaking）の妨げになることがあるため（Bulletproof React の説明）

## 結果・影響

- 良くなったこと
  - どれが画面の本体で、どれが部品なのかが、置き場所から分かるようになった
  - 置き場に迷ったときのルール（迷ったら features、2つ目で使ったら移す）を、CLAUDE.md の「構成」に短く書けた
- 受け入れた欠点
  - 機能が1つのうちは、`features/timeline/` の1段が増えただけに見える
  - 読み込みの向きは、CLAUDE.md のルールとレビューで守る。lint では強制していない
- あえて作らなかったもの
  - 空の `components/`、Bulletproof React のほかの層（stores・hooks・types など）、部品ごとのフォルダ、OpenAPI からの型の自動生成
- 見直す条件
  - 2つ目の機能（設定の画面など）ができたとき: 共通の部品を `components/` に移す。読み込みの向きを oxlint の `no-restricted-imports` で強制するかも考える
  - API のエンドポイントが数本に増えたとき、または書き込みの API が入ったとき: 型を手で書き続けるか、OpenAPI から作るかを考える
