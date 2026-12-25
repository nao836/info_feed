# Gmail API の設定手順

info_feed が Gmail の求人通知メールを読むための設定。Google Cloud の **Personal モード**で OAuth クライアント（アプリが Google アカウントの許可を得るための ID と秘密の組）を作る。

- 確認日: 2026-12-20（Google の公式ヘルプ。画面の名前は変わることがある）。手順4・5とトークンの扱いは 2026-12-21 に追加
- 所要時間の目安: 10〜15分（推測）
- 料金: Gmail API は何も申し込まなければ請求は発生しない。**支払い情報（クレジットカード）は登録しない**。登録を求められたら、そこで止める

## 始める前に

- info_feed で読みたい Gmail の Google アカウントでログインしておく。Personal モードのアプリは、**作った本人のアカウントしか使えず、読めるのもそのアカウントの Gmail だけ**。ブラウザで複数のアカウントにログインしている場合は、シークレットウィンドウで作業すると取り違えを防げる
- Personal モードは作成時の一度きりの選択で、あとから他の人と共有するモードには変えられない。すでにある外部向けのプロジェクトを Personal モードに変えることもできない
- 推測・未確認: 公式ヘルプは個人の @gmail.com アカウントについて明記していない。Google Workspace（会社や学校の）アカウントの場合は、管理者の設定が要ることがあると書かれている

## 手順

### 1. Personal モードで OAuth クライアントを作る

1. ブラウザで Personal モードの開始ページを開く: https://console.cloud.google.com/auth/overview/personal
2. 「Select or create a Personal mode project」でプロジェクトを決める
   - 「Create a new project」を選び、名前を `info-feed` などにする（何もしないと `personal-mode-app` という名前で作られる）
3. 「Select an Application type」で **Desktop app** を選ぶ
4. 「Use this client for an AI-powered agent」のチェックは**付けない**
5. 利用規約に同意するチェックを付け、「Continue」を押す
6. 「OAuth client created」のダイアログが出たら、**その場で「Download JSON」を押す**
   - このダイアログを閉じると、秘密の値（client secret）は二度と表示もダウンロードもできない。閉じてしまった場合は、クライアントを作り直す

### 2. Gmail API を有効にする

1. https://console.cloud.google.com/apis/enableflow;apiid=gmail.googleapis.com を開く
2. 画面上部のプロジェクトが手順1で作ったものになっているか確かめ、有効にする
   - 手順1の途中で「Some requested APIs could not be auto-enabled」と出た場合も、ここで有効にすればよい
   - 支払い情報の登録を求められたら、進まずに止める

### 3. ダウンロードした JSON を WSL に移す

ダウンロードした JSON は Windows の「ダウンロード」フォルダに入る。WSL のターミナルで次を実行する（`<名前>` は Windows のユーザー名）。

```bash
mkdir -m 700 -p ~/.config/info_feed   # 自分だけが開けるフォルダにする
mv /mnt/c/Users/<名前>/Downloads/client_secret_*.json ~/.config/info_feed/client_secret.json
chmod 600 ~/.config/info_feed/client_secret.json   # 自分だけが読めるようにする
```

- **この JSON の中身を、チャットや Issue、リポジトリに貼らない**。置き場所はリポジトリの外の `~/.config/info_feed/` に限る（リポジトリの .gitignore でも `client_secret*.json` を除外している）

### 4. 許可してトークンを保存する（初回だけ）

```bash
cd ~/projects/info_feed/backend
bin/rails gmail:authorize
```

1. 表示された URL を、ブラウザの**シークレットウィンドウ**で開き、手順1のアカウントで許可する
2. 「localhost に接続できません」というページになる（正常）。アドレスバーの URL をまるごとコピーし、ターミナルに貼り付けて Enter（貼った内容は画面に出ない）
3. トークンが `~/.config/info_feed/tokens.yaml`（権限 600）に保存される。読み取り専用以外の権限が付いていたら、保存せずに止まる（下の「トークンが漏れたとき」の1でアクセスを削除してから、やり直す）

- 認可コードは一度しか使えず、PKCE（認可コードが漏れても、この処理以外では使えないようにする仕組み）で守られている。それでも、貼り付けた URL はチャットや Issue に貼らない
- フォルダの場所は環境変数 `GMAIL_CONFIG_DIR` で変えられる（既定は `~/.config/info_feed`）。**リポジトリの中は指定できない**（Rails が止める）

### 5. 接続を確かめる

```bash
bin/rails gmail:check
```

- 「権限: …gmail.readonly」と「接続できました。直近7日のメール: N 件」が出れば成功。件名や差出人は出さない
- 権限が広すぎるファイル（600・700 より広い）があると警告が出て、自動で 700・600 に直る。ほかのユーザーもいる PC なら、広かったあいだに読まれた可能性があるので、認可し直す
- 「Google に接続できませんでした」は通信の失敗。認可し直す必要はなく、時間をおいてもう一度実行する
- 読み取り専用以外の権限が付いていたら止まる。下の「トークンが漏れたとき」の手順でアクセスを削除し、許可し直す

## トークンの扱い

- トークン（特にリフレッシュトークン）があれば、パスワードなしで Gmail を読める。**表示しない・貼らない・コミットしない**
- Rails のコンソールで認証情報やクライアントを `p` しない（ライブラリは秘密を伏せずに表示する。info_feed のクラスは `inspect` を伏せている）
- Google API のライブラリのログは WARN にしてある（debug にするとメールの本文がログに入る）。`Google::Apis.logger.level` を下げない

## トークンが漏れたとき

1. Google アカウントの、外部のアプリとの接続の一覧（https://myaccount.google.com/connections 。画面の名前は変わることがある）で、info_feed のアプリを選んで**アクセスを削除**する（トークンが無効になる）
2. `rm ~/.config/info_feed/tokens.yaml`
3. 手順4で許可し直す
- クライアントの JSON も漏れたときは、Google Cloud のコンソールでクライアントを削除し、手順1から作り直す

## うまくいかないとき

| 症状 | 原因と対処 |
|---|---|
| 許可の画面で「エラー 403: client_user_mismatch」 | Personal モードのアプリを作ったのと別のアカウントで許可しようとしている。ブラウザで複数のアカウントにログインしていると起きやすい。URL を**シークレットウィンドウ**で開き、作ったアカウントでログインする。作ったアカウントが求人メールの届くアカウントでなければ、届くアカウントで手順1からやり直す（2026-12-20 に実際に発生） |
| 権限（スコープ）に関するエラー | 推測: 「Google Auth Platform」→「Data Access」→「ADD OR REMOVE SCOPES」で `https://www.googleapis.com/auth/gmail.readonly` を足すと解決する可能性がある（Personal モードで必要かは公式ヘルプで確認できていない） |
| 以前は動いていたのに認可エラーになった | Google アカウントのパスワードを変えた、または6か月使っていないと、トークンが無効になる。手順4で許可をやり直す |
| 「state が一致しません」 | 前に表示した別の URL で許可した。もう一度 `bin/rails gmail:authorize` を実行し、そのとき出た URL で許可する |

## 参考（公式ヘルプ）

- Personal モードの開始手順: https://support.google.com/cloud/answer/15544987
- 利用者の種類（Personal / External / Internal）: https://support.google.com/cloud/answer/15549945
- 審査が要らない場合: https://support.google.com/cloud/answer/13464323
- Gmail API の利用上限と料金: https://developers.google.com/workspace/gmail/api/reference/quota
