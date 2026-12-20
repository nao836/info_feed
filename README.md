# info_feed

求人・IT・趣味の情報を1か所に集め、ニュースのタイムラインのように新しい順に並べて読むための、自分専用の情報収集アプリです。

> 開発中です。フェーズ1（求人の収集）の土台ができ、画面と取得処理を実装しているところです。

## できること（予定）

- 求人サイトから届く通知メールを Gmail から定期的に読み込み、求人を1件ずつタイムラインに並べる
- IT 系の記事を RSS から集めて、同じタイムラインに混ぜる
- カテゴリ・情報源で絞り込み、カードから元のページを開く
- サムネイル付きのカードで表示する（画像は保存せず、元の URL を参照する）

## 進め方

| フェーズ | 内容 | 状態 |
|---|---|---|
| 1 | 求人情報の収集（Green / paiza転職 / Findy の通知メール） | 着手中 |
| 2 | IT 系の情報収集（RSS） | 未着手 |
| 3 | 趣味の情報収集 | 未着手 |

## 技術スタック

| 層 | 技術 |
|---|---|
| バックエンド | Ruby 4.0、Ruby on Rails 8.1（API モード）、MySQL 8.4、Solid Queue（定期実行） |
| フロントエンド | Vite 8、React 19、TypeScript 7、TanStack Query、TanStack Router |
| 検査 | RSpec、RuboCop、Brakeman、bundler-audit、oxlint、npm audit、gitleaks（コミット前に秘密情報を検査） |
| テスト | RSpec + FactoryBot |

## 方針

- 求人サイトのページはスクレイピングせず、利用者本人に届いた通知メールだけを情報源にする（利用規約に従うため）
- 新しい情報源を足すときは、先に利用規約と robots.txt を確認する
- 外部サイトへのアクセスは最小限にする（1件につき1回まで）
- 利用者は本人だけ。公開する場合も Basic 認証をかける
- リポジトリに認証情報や実際のメールの中身は入れない。テストには個人情報を伏せたサンプルを使う

## セットアップ

必要なもの: Ruby 4.0.10（rbenv）、Node.js 26（nvm）、Docker、[gitleaks](https://github.com/gitleaks/gitleaks)

```bash
git config core.hooksPath .githooks   # コミット前に gitleaks で秘密情報を調べる

# バックエンド（http://localhost:3001）
cd backend
bundle install
docker compose up -d --wait           # MySQL 8.4（ポート 3308）
bin/rails db:prepare
bin/dev

# フロントエンド（http://localhost:5174）。別のターミナルで
cd frontend
npm ci
npm run dev
```

- Gmail から求人メールを読むには、Google Cloud の設定が必要（[手順書](docs/setup/gmail-api.md)）

## ドキュメント

- [設計書](docs/design.md): 要件・構成・データモデル・決定ログ
- [ロードマップ](docs/roadmap.md): 今の状態・作業の順番・展望
- [依存・ツールの導入ポリシー](docs/dependency-policy.md): 古いものや危ないものを入れないためのルール
- [ADR](docs/adr/): 実装が終わった決定の記録
