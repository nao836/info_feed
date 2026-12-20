# info_feed

自分専用の情報収集ツール。アプリの概要は `README.md`、このファイルには構成と開発のルールを書く。

最初に読むこと:
- `HANDOFF.md`: これまでの経緯と次の作業
- `docs/design.md`: 要件・構成・データモデル・未決事項（設計書）

## 構成

`backend/` と `frontend/` はまだ作っていない（予定）。

```
info_feed/
├── README.md     アプリの概要（公開向け）
├── CLAUDE.md     構成と開発ルール（このファイル）
├── HANDOFF.md    経緯と次の作業（セッションの引き継ぎ用）
├── .gitignore    秘密情報・実物のメール・依存物を除外する
├── docs/
│   └── design.md 設計書（要件・データモデル・決定ログ）
├── backend/      （予定）Rails API モード: 取得・解析・保存、JSON API、Basic 認証
└── frontend/     （予定）Vite + React + TypeScript + TanStack Query + TanStack Router（CSR）
```

- 実際に受け取ったメールは、リポジトリの外の `~/info_feed_samples/` に置く

- 環境（Ruby / Node / Docker / MySQL）は `~/projects/frontend_study/CLAUDE.md` の「環境」と同じものを使う想定。使ったバージョンは、構築したらこの CLAUDE.md に書く
- ポートは他のアプリ（sample_app: MySQL 3306、frontend_study: MySQL 3307・Rails 3000・Vite 5173）と重ならないように決める

## 開発ルール

- 設計を変えたら `docs/design.md` を直し、末尾の「決定ログ」に1行足す
- 新しい情報源を足すときは、先に利用規約と robots.txt を確認して `docs/design.md` の4章に書く。スクレイピングを禁止しているサイト（Findy など）のページには自動でアクセスしない
- 外部サイトへのアクセスは少なく保つ（1件につき1回まで）。画像は保存せず URL を参照する
- Gmail の権限は読み取り専用に絞る。認証情報・パスワードは Rails credentials か環境変数に置き、Git に入れない
- ライブラリの API は Context7 で最新ドキュメントを確認してから書く
- テストは RSpec + FactoryBot（`frontend_study` と同じ）。求人メールのパーサーは、個人情報を伏せたサンプルメールを fixture（テスト用の固定データ）にしてテストする
- seed やテストデータに、実在する人の個人情報や、実際に受け取ったメールの中身をそのまま入れない

## Git・公開のルール

- GitHub の公開リポジトリにする想定（ポートフォリオ用）。コミットしたものは全世界に公開されると考える
- コミットは作業の区切りごとにこまめにする。コミットの前に `git status` と `git diff --cached` で中身を確認する
- 次のものはコミットしない: `.env`、`master.key` などの鍵、Google OAuth のクライアント情報・トークン、実際のメール（`.eml`）、本物の個人情報。`.gitignore` で除外しているが、それに頼らず毎回確かめる
- コミットの作者のメールは GitHub の noreply アドレスを使う（設定済み）
