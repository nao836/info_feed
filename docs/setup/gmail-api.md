# Gmail API の設定手順

info_feed が Gmail の求人通知メールを読むための設定。Google Cloud の **Personal モード**で OAuth クライアント（アプリが Google アカウントの許可を得るための ID と秘密の組）を作る。

- 確認日: 2026-12-20（Google の公式ヘルプ。画面の名前は変わることがある）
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
mkdir -p ~/.config/info_feed
mv /mnt/c/Users/<名前>/Downloads/client_secret_*.json ~/.config/info_feed/client_secret.json
chmod 600 ~/.config/info_feed/client_secret.json   # 自分だけが読めるようにする
```

- **この JSON の中身を、チャットや Issue、リポジトリに貼らない**。置き場所はリポジトリの外の `~/.config/info_feed/` に限る（リポジトリの .gitignore でも `client_secret*.json` を除外している）

### 4. 終わったら

Claude に「設定できた」と伝える。次の作業（API で求人メールを取得する）で、初回だけブラウザに許可の画面が出るので、同じ Google アカウントで許可する。許可で得たトークンも `~/.config/info_feed/` に保存する。

## うまくいかないとき

| 症状 | 原因と対処 |
|---|---|
| 許可の画面で「エラー 403: client_user_mismatch」 | Personal モードのアプリを作ったのと別のアカウントで許可しようとしている。ブラウザで複数のアカウントにログインしていると起きやすい。URL を**シークレットウィンドウ**で開き、作ったアカウントでログインする。作ったアカウントが求人メールの届くアカウントでなければ、届くアカウントで手順1からやり直す（2026-12-20 に実際に発生） |
| 権限（スコープ）に関するエラー | 推測: 「Google Auth Platform」→「Data Access」→「ADD OR REMOVE SCOPES」で `https://www.googleapis.com/auth/gmail.readonly` を足すと解決する可能性がある（Personal モードで必要かは公式ヘルプで確認できていない） |
| 以前は動いていたのに認可エラーになった | Google アカウントのパスワードを変えた、または6か月使っていないと、トークンが無効になる。許可をやり直す |

## 参考（公式ヘルプ）

- Personal モードの開始手順: https://support.google.com/cloud/answer/15544987
- 利用者の種類（Personal / External / Internal）: https://support.google.com/cloud/answer/15549945
- 審査が要らない場合: https://support.google.com/cloud/answer/13464323
- Gmail API の利用上限と料金: https://developers.google.com/workspace/gmail/api/reference/quota
