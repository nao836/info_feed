# info_feed

自分専用の情報収集ツール。アプリの概要は `README.md`、このファイルには構成と開発のルールを書く。

最初に読むこと:
- `docs/roadmap.md`: 今の状態・作業の順番・展望（ロードマップ）
- `docs/design.md`: 要件・構成・データモデル・未決事項（設計書）

## 構成

```
info_feed/
├── README.md     アプリの概要とセットアップ（公開向け）
├── CLAUDE.md     構成と開発ルール（このファイル）
├── .gitignore    秘密情報・実物のメール・依存物を除外する
├── .claude/
│   └── skills/release-age/ 依存の更新で上がった版の公開日を確かめるスキル（7日ルール）
├── .githooks/
│   └── pre-commit gitleaks でステージした差分の秘密情報を調べる
├── .github/
│   ├── workflows/ci.yml  CI: Brakeman・bundler-audit・RuboCop・RSpec・oxlint・build・npm audit・gitleaks
│   ├── dependabot.yml    依存の更新の知らせ（cooldown 7日）。リポジトリの設定で alerts・security updates・secret scanning・CodeQL も有効（docs/dependency-policy.md 5章）
│   ├── ISSUE_TEMPLATE/   issue のテンプレート（機能・改善 / 不具合 / 設定・依存・文書）
│   └── pull_request_template.md  PR の本文のテンプレート
├── docs/
│   ├── design.md  設計書（要件・データモデル・決定ログ）
│   ├── roadmap.md ロードマップ（今の状態・作業の順番・展望）
│   ├── setup/     設定手順書（gmail-api.md: Google Cloud・Gmail API）
│   ├── dependency-policy.md 依存・ツールの導入ポリシー
│   └── adr/       ADR（実装が終わった決定の記録）。書式は template.md
├── backend/      Rails 8.1 API モード: 取得・解析・保存、JSON API、Basic 認証（予定）
│   ├── compose.yaml   MySQL 8.4（Docker）
│   ├── bin/dev        開発用の起動（ポート 3001）
│   └── spec/          RSpec + FactoryBot
└── frontend/     Vite 8 + React 19 + TypeScript 7 + TanStack Query + TanStack Router（CSR）
    ├── .npmrc         min-release-age=7（7日ルール）
    ├── vite.config.ts ポート 5174、/api を Rails に転送
    └── src/
        ├── routes/          入口（URL とクエリの検証、機能の画面を呼ぶだけ）。全体の枠は __root.tsx
        ├── features/<機能>/ 1つの機能でしか使わない部品と CSS（例: timeline）
        ├── components/      2つ以上の機能で使う見た目の部品（今はない）
        ├── api/             Rails の API の型と取得（リソース単位: entries.ts）
        └── lib/             React に関係しない共通の処理
```

- frontend の置き場のルール（理由は ADR 0003）
  - 1つの機能でしか使わないものは `features/<機能>/` に置く。迷ったらここに置く
  - 2つ目の機能で使い始めたら、そのときに `components/`（見た目）か `lib/`（処理）へ移す。先回りして移さない
  - 読み込みの向きは `api・lib → components → features → routes` の一方向。機能どうしは読み込まない
  - CSS は同じ名前の `.module.css` を部品の隣に置く。バレルファイル（まとめて書き出し直すだけの index.ts）と、部品ごとのフォルダは作らない
  - `routes/` の中のルートでないファイルは、名前を `-` で始める（例: `-root.module.css`）

- `rails new` で外した機能: Minitest・Action Mailer / Mailbox / Text / Cable・Active Storage・Kamal・Thruster・Dockerfile・jbuilder（理由は設計書の決定ログ）。CI は `rails new` のものではなく、リポジトリ直下の `.github/` に自分で作った
- 実際に受け取ったメールは、リポジトリの外の `~/info_feed_samples/` に置く（取得用の使い捨てスクリプトも `~/info_feed_samples/tools/`）
- Google の OAuth クライアントの JSON とトークンは、リポジトリの外の `~/.config/info_feed/` に置く（権限は 600）。中身を表示したり会話に出したりしない
  - 認可は `bin/rails gmail:authorize`（ユーザーが自分のターミナルで実行する）、確かめは `bin/rails gmail:check`（権限と件数だけを出す）。手順と、漏れたときの対応は `docs/setup/gmail-api.md`

## 環境

確認日: 2026-12-20（バージョンを上げたらここも直す）

| 対象 | バージョン | 入手元・管理 |
|---|---|---|
| Ruby / Bundler | 4.0.10 / 4.0.22 | rbenv（`backend/.ruby-version`）。4.0.7 には深刻な脆弱性（CVE-2026-132825、Brakeman が検出）があるため 4.0.10 にした |
| Rails | 8.1.4.1 | `backend/Gemfile.lock` |
| Node.js / npm | v26.13.1 / 11.20.0 | nvm（`frontend_study` と同じ） |
| Vite / React / TypeScript | 8.4.2 / 19.3.1 / 7.0.2 | `frontend/package-lock.json` |
| MySQL | 8.4（Docker 公式イメージ `mysql:8.4`） | `backend/compose.yaml` |
| Docker / Compose | 29.8.2 / v5.6.0 | `frontend_study` と同じ |
| gitleaks | 8.30.1 | GitHub の公式リリース（チェックサム確認済み）→ `~/.local/bin/gitleaks`。2026-12-20 導入 |
| Playwright（デバッグ用） | 1.66.0 | npm レジストリ → `~/tools/playwright-debug/`（`.npmrc` で min-release-age=7）。2026-12-21 導入 |
| Chromium（画面なしで動く版） | Playwright 1.66.0 に合う版 | Playwright の公式の配布元（cdn.playwright.dev）→ `~/.cache/ms-playwright/`。2026-12-21 導入 |
| Chromium が使うライブラリ・日本語フォント | libnss3・libnspr4・libasound2t64・fonts-noto-cjk | Ubuntu の公式リポジトリ（apt）。2026-12-21 導入 |

- リポジトリの外に入れたツールは、この表に版・入手元・導入日を書く
- Playwright は画面のデバッグ用。Claude が Rails と Vite を起動したうえで、ブラウザを操作して動きを確かめたり、スクリーンショットを撮ったりする。確認のスクリプトはリポジトリに入れない（E2E テストを CI で動かすことは、必要になったら issue にする）

### ポート

| 対象 | info_feed | 他のアプリ |
|---|---|---|
| MySQL | 3308（`127.0.0.1` にだけ公開） | sample_app 3306 / frontend_study 3307 |
| Rails | 3001（`bin/dev`） | frontend_study 3000 |
| Vite | 5174（`strictPort`: 使用中ならエラー） | frontend_study 5173 |

- `bin/rails server` をそのまま使うと 3000 番になる（`config/puma.rb` のポートより Rails の既定値が優先される）。開発では `bin/dev` を使う
- DB の接続先は環境変数 `DB_HOST` / `DB_PORT` で上書きできる。DB 名は `info_feed_development` / `info_feed_test`

### 起動手順（タブを2つ使う）

1. `cd ~/projects/info_feed/backend` → `docker compose up -d --wait` → `bin/rails db:prepare` → `bin/dev`
2. 別タブで `cd ~/projects/info_feed/frontend` → `npm run dev`
3. Windows のブラウザで http://localhost:5174 を開く

- 終了: 各タブで `Ctrl+C`、MySQL は `docker compose stop`（データは Docker volume `mysql_data` に残る）
- 検査: `backend` で `bundle exec rspec`・`bin/rubocop`・`bin/brakeman`・`bin/bundler-audit`、`frontend` で `npm run lint`・`npm run build`・`npm audit`

## 開発ルール

- 設計を変えたら `docs/design.md` を直し、末尾の「決定ログ」に1行足す
- 作業を始めたとき・終えたときは `docs/roadmap.md` の状態を書き換える
- ADR（Architecture Decision Record: 決定の背景・内容・影響を1件1ファイルで残す記録）は、区切りのよいタイミングで Claude が作成を提案し、了承を得てから `docs/adr/NNNN-タイトル.md` に書く。対象は決定ログのうち実装が終わったもの。書いたら決定ログの行に ADR へのリンクを付ける
  - 書式は MADR 4.0 を日本語にして簡略化したもの（`docs/adr/template.md`）。本文は日本語、ファイル名は英語（例: `0001-frontend-stack.md`）
- 新しい情報源を足すときは、先に利用規約と robots.txt を確認して `docs/design.md` の4章に書く。スクレイピングを禁止しているサイト（Findy など）のページには自動でアクセスしない
- 外部サイトへのアクセスは少なく保つ（1件につき1回まで）。画像は保存せず URL を参照する
- Gmail の権限は読み取り専用に絞る。認証情報・パスワードは Rails credentials か環境変数に置き、Git に入れない
- ライブラリの API は Context7 で最新ドキュメントを確認してから書く
- テストは RSpec + FactoryBot（`frontend_study` と同じ）。求人メールのパーサーは、個人情報を伏せたサンプルメールを fixture（テスト用の固定データ）にしてテストする
- seed やテストデータに、実在する人の個人情報や、実際に受け取ったメールの中身をそのまま入れない

## Git・公開のルール

- GitHub の公開リポジトリにする想定（ポートフォリオ用）。コミットしたものは全世界に公開されると考える
- コミットは作業の区切りごとにこまめにする。コミットの前に `git status` と `git diff --cached` で中身を確認する
- main は保護されている（PR 必須・CI の5つのジョブの成功が必須・管理者にも適用）。main に直接 push しない。作業はすべて下の「issue と PR の進め方」で行う
- 次のものはコミットしない: `HANDOFF.md`（作る場合は使い捨ての引き継ぎメモ）、`.env`、`master.key` などの鍵、Google OAuth のクライアント情報・トークン、実際のメール（`.eml`）、本物の個人情報。`.gitignore` で除外しているが、それに頼らず毎回確かめる
- コミットの作者のメールは GitHub の noreply アドレスを使う（設定済み）
- コミットの直前に gitleaks（秘密情報を見つけるツール）が自動で動く（`.githooks/pre-commit`）。止められたら中身を確かめて直す。フックを飛ばす `--no-verify` は使わない
  - 有効にする設定: `git config core.hooksPath .githooks`（クローンし直したらもう一度実行する）。gitleaks 本体は「環境」の表を参照
  - gitleaks は個人情報（名前や本文中のメールアドレス）は見つけにくい。fixture に実際のメールの中身が入っていないかは目で確かめる

## issue と PR の進め方

2026-12-20 から。作業の単位は GitHub の issue（マイルストーン「フェーズ1」など、ラベル `backend` / `frontend` / `docs`）。

```
issue を作る（目的・やること・完了条件）
→ main から作業ブランチを切る
→ 実装・テスト・コミット（コミットの前に秘密情報・個人情報を確かめる）
→ ブランチを push して PR を作る（本文に Closes #番号）
→ CI がすべて通ることを確かめる → ユーザーがレビューしてマージする
```

- **新しい作業は、先に issue にする**。issue にない作業を思いついたら、issue の案を示して了承を得てから作る
- issue と PR は `.github/` のテンプレートの見出しで書く。`gh` で作るときも同じ見出しにする
- ブランチ名: `<種類>/<issue番号>-<英語の短い説明>`。種類は `feature`（機能）・`fix`（不具合）・`docs`（文書）・`chore`（設定・依存の更新）。例: `feature/4-timeline-api`
- PR は1つの issue につき1つ。本文の先頭に `Closes #番号`（マージすると issue が自動で閉じる）、続けて「概要 / 確認したこと / 注意点 / 備考」を書く。注意点はマージの前に知っておくべきこと、備考は読まなくても判断できる補足
- PR のタイトルは `<種類>: <何をしたか>`。種類は `feat`（機能）・`fix`（不具合）・`docs`（文書）・`refactor`（整理）・`test`（テスト）・`chore`（設定・依存）。Squash and merge では PR のタイトルが main のコミットの件名になるため、コミットと同じ形にそろえる
- ユーザーが「#番号を進めて」と言ったら、ブランチの push と PR の作成までは Claude が行ってよい。**マージはユーザーが行う**（Claude はマージしない）
- CI が落ちたら、同じブランチで直して push し直す
- マージされたら、手元の main を更新（`git switch main && git pull`）して、作業ブランチを消す
- ロードマップ（`docs/roadmap.md`）はフェーズ単位の流れと issue へのリンクだけを持つ。細かい作業の状態は issue で管理する

## 依存・ツールの導入

詳しくは `docs/dependency-policy.md`。要点:

- 新しい gem・npm パッケージ・ツールは、**すべて事前に了承を得てから入れる**。必要性・入手元・最終リリース・利用者数・既知の脆弱性・ライセンス・公開からの日数を表にして示す
- 基準: 直接の依存は最終リリースが1年以内。どれも公開から7日以上たった版（脆弱性の修正は例外）。間接の依存は、アーカイブされていないことと既知の脆弱性がないことを確かめる。気にするのはセキュリティのリスクで、小さく安定したものは例外にしてよい
- 入手元は rubygems.org・npm レジストリ・Ubuntu 公式・公式の GitHub リリース（チェックサムを確認）に限る。`curl ... | sh`、`sudo` での gem や npm の導入、知らないパッケージの `npx` はしない
- ロックファイル（`Gemfile.lock`・`package-lock.json`）をコミットする
- Dependabot の PR をマージする前や、ロックファイルを変えたときは、上がったすべての版の公開日を確かめる（`release-age` スキル）。Dependabot の cooldown は間接の依存には効かない
