# info_feed ロードマップ

更新: 2026-12-20

実装の順番・今の状態・この先の展望をまとめる。要件や構成などの「何を作るか」は [設計書](design.md)、実装が終わった決定の記録は [ADR](adr/) にある。

- 作業を始めたら、または終えたら、このファイルの状態を書き換える
- 順番や方針を変えたら、[設計書](design.md)の決定ログにも1行足す

## 今の状態

- GitHub の公開リポジトリ（https://github.com/nao836/info_feed ）に push 済み（2026-12-20）。CI（GitHub Actions）と Dependabot が動いている
- フロントの構成は決まった（Vite 8 + React + TS + TanStack Query + TanStack Router）
- Gmail API の設定が済み、求人メールの形式を分析した（[設計書 7章](design.md#求人メールの分析2026-12-20実物を-gmail-api-で取得して確認)）
- 分析で出た設計の判断（重複の扱い・件数だけのメール・サムネイル）も決めた（設計書の決定ログ）
- 土台（Rails API・Vite・MySQL）ができた。起動手順は CLAUDE.md の「環境」
- 2026-12-20 から、作業は GitHub の issue と PR で進める（CLAUDE.md の「issue と PR の進め方」）
- 次の作業: [#2 データモデル](https://github.com/nao836/info_feed/issues/2)

## フェーズ

| フェーズ | 目標 | 状態 |
|---|---|---|
| 1 | 求人通知メール（Green / paiza転職 / Findy）を Gmail から取り込み、タイムラインで読める | 着手中 |
| 2 | IT 系の記事（Rails、AI など）を RSS から取り込み、同じタイムラインに混ぜる | 未着手 |
| 3 | 趣味の情報を取り込む（ジャンル・サイトは未定） | 未着手 |

- 前のフェーズが終わってから次に進む。ただしデータ構造は最初から求人専用にしない（[設計書 6章](design.md#6-データモデル案)）

## フェーズ1: 求人の収集

### 完了条件

- Gmail から3サイトの求人通知を定期的に取り込み、重複なく保存できる
- タイムライン画面で新しい順に読め、カテゴリ・ソースで絞り込め、元の求人ページを開ける
- 手元（ローカル）で Basic 認証付きで動く

### ここまでの作業（issue で管理する前）

| # | 作業 | 状態 |
|---|---|---|
| 1-1 | フロントの構成を決める | 完了 → [ADR 0001](adr/0001-frontend-stack.md) |
| 1-2 | Gmail API を設定する（Personal モード、[手順書](setup/gmail-api.md)） | 完了 |
| 1-3 | API で求人メールの実物を取得して分析する（[設計書 7章](design.md#求人メールの分析2026-12-20実物を-gmail-api-で取得して確認)） | 完了 |
| 1-4 | 土台を作る（Rails API・Vite・MySQL）、CI・Dependabot、GitHub に公開 | 完了 → [ADR 0002](adr/0002-dependency-policy.md) |

### これからの作業（[マイルストーン「フェーズ1」](https://github.com/nao836/info_feed/milestone/1)）

細かい作業の状態は issue で管理する。進め方は CLAUDE.md の「issue と PR の進め方」。

| 段階 | issue | 区切り（ADR の候補） |
|---|---|---|
| 進め方を決める | [#1](https://github.com/nao836/info_feed/issues/1) 進め方 → [#12](https://github.com/nao836/info_feed/issues/12) テンプレート | - |
| ダミーデータで画面が動く | [#2](https://github.com/nao836/info_feed/issues/2) データモデル → [#3](https://github.com/nao836/info_feed/issues/3) seed → [#4](https://github.com/nao836/info_feed/issues/4) API → [#5](https://github.com/nao836/info_feed/issues/5) 画面 → [#22](https://github.com/nao836/info_feed/issues/22) エラーの扱い | データモデル（sources / entries / job_postings）、frontend の構成（[ADR 0003](adr/0003-frontend-file-structure.md)） |
| メールが入る | [#6](https://github.com/nao836/info_feed/issues/6) Gmail API → [#7](https://github.com/nao836/info_feed/issues/7) パーサー → [#8](https://github.com/nao836/info_feed/issues/8) 定期取り込み | [#10](https://github.com/nao836/info_feed/issues/10) Gmail API（Personal モード） |
| 本人だけが見られる | [#9](https://github.com/nao836/info_feed/issues/9) Basic 認証 | - |

## この先の展望

### フェーズ2: IT 系の情報収集

- RSS の候補は設計書4章（Zenn・Qiita・Rails 公式ブログ・はてなブックマーク）。着手時に各サービスの利用条件を確かめる
- 着手時に、設計書4章（情報源と規約の調査）を `docs/sources.md` に分ける（情報源が増えると長くなるため）
- 取得の仕組み（sources.kind = `rss`）を足すだけで済むように、フェーズ1で取得処理をソースごとに差し替えられる形にしておく

### フェーズ3: 趣味の情報収集

- ジャンルとサイトはユーザーが後で決める

### デプロイ

- フェーズ1が手元で動いてから、AWS に置くか、どのサービスにするか（EC2 / Lightsail / ECS など）を決める
- 公開する場合も Basic 認証をかける。Gmail の認証情報をサーバーに置くので、秘密情報の管理方法もそのときに決める
- ポートフォリオとして見せるときは、実際のデータではなくダミーのデータを使う
