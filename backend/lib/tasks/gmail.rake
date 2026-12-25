# Gmail API の認可と接続の確認（docs/setup/gmail-api.md）。
# トークン・認可コード・メールの件名や差出人は、画面に出さない
require "io/console"

namespace :gmail do
  desc "Gmail API を読み取り専用で認可し、トークンを保存する"
  task authorize: :environment do
    authorizer = Gmail::Authorizer.new
    code_verifier = Gmail::Authorizer.generate_code_verifier
    state = SecureRandom.hex(16)

    puts "1. 次の URL をブラウザのシークレットウィンドウで開き、Personal モードのアプリを作ったアカウントで許可してください:"
    puts authorizer.authorization_url(code_verifier:, state:)
    puts
    puts "2. 許可すると「localhost に接続できません」というページになります（正常）。"
    puts "   アドレスバーの URL をまるごとコピーして、ここに貼り付けて Enter（画面には表示されません）:"
    # 認可コードは標準入力で受け取る（引数や環境変数にすると、シェルの履歴やプロセスの一覧に残る）
    input = ($stdin.tty? ? $stdin.noecho(&:gets) : $stdin.gets).to_s.strip
    puts
    params = URI.decode_www_form(URI(input).query.to_s).to_h
    abort "URL を読み取れませんでした。もう一度実行してください" if params["code"].to_s.empty?
    abort "state が一致しません。別の認可の URL を貼っていないか確かめて、もう一度実行してください" unless params["state"] == state

    authorizer.store_credentials_from_code(code: params["code"], code_verifier:)
    puts "保存しました: #{authorizer.token_path}"
    puts "続けて bin/rails gmail:check で確かめてください"
  rescue URI::InvalidURIError
    abort "URL を読み取れませんでした。もう一度実行してください" # 例外のメッセージは貼った内容を含むので出さない
  rescue Gmail::Authorizer::Error => e
    abort e.message
  end

  desc "Gmail API に接続できるかを確かめる（件数だけを出す）"
  task check: :environment do
    authorizer = Gmail::Authorizer.new
    problems = authorizer.permission_problems
    if problems.any?
      # 権限は、読み書きの前に自動で 700・600 に直る。広かったあいだに読まれた可能性を知らせる
      puts "警告: 権限が広すぎたため、700・600 に直します。ほかのユーザーがいる PC なら、念のため認可し直してください"
      problems.each { |problem| puts "  #{problem}" }
    end

    client = Gmail::Client.build(authorizer:)
    scopes = client.granted_scopes
    puts "権限: #{scopes.join(', ')}"
    abort "読み取り専用以外の権限が付いています。Google アカウントでアクセスを削除してから、認可し直してください" unless scopes == [ Gmail::Authorizer::SCOPE ]

    count = client.messages(query: "newer_than:7d", limit: 20).size
    puts "接続できました。直近7日のメール: #{count} 件（最大20件まで数える）"
  rescue Gmail::Authorizer::Error => e
    abort e.message
  end
end
