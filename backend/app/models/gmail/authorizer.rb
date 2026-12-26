require "googleauth"
require "googleauth/stores/file_token_store"
require "google/apis/gmail_v1"

module Gmail
  # Gmail API の認可とトークンの読み書き（docs/design.md 7章、docs/setup/gmail-api.md）。
  #
  # - 権限は読み取り専用（gmail.readonly）だけ
  # - クライアントの JSON とトークンは、リポジトリの外のフォルダに置く（既定は ~/.config/info_feed、
  #   環境変数 GMAIL_CONFIG_DIR で変えられる）。フォルダは 700、ファイルは 600
  # - トークンや認証情報を、画面・ログ・例外のメッセージに出さない（inspect も伏せる）
  class Authorizer
    SCOPE = Google::Apis::GmailV1::AUTH_GMAIL_READONLY
    USER_ID = "info_feed" # トークンの保存先の中での名前
    REDIRECT_URI = "http://localhost" # Personal モードのデスクトップアプリに登録済みのリダイレクト先
    DEFAULT_CONFIG_DIR = "~/.config/info_feed"

    class Error < StandardError; end
    # まだ認可していない・トークンが失効した
    class NotAuthorized < Error; end
    # 設定のフォルダの場所や権限が危ない
    class UnsafeConfig < Error; end
    # 読み取り専用以外の権限が付いている
    class TooBroadScope < Error; end
    # Google に接続できない（通信の失敗など。認可し直す必要はない）
    class ConnectionFailed < Error; end

    attr_reader :config_dir

    def initialize(config_dir: ENV.fetch("GMAIL_CONFIG_DIR", DEFAULT_CONFIG_DIR))
      @config_dir = Pathname(File.expand_path(config_dir))
      ensure_outside_repository!
    end

    def client_secret_path = config_dir.join("client_secret.json")
    def token_path = config_dir.join("tokens.yaml")

    # 保存済みのトークンから認証情報を作る。アクセストークンが切れていれば、使うときに自動で更新される
    def credentials
      authorizer.get_credentials(USER_ID) or
        raise NotAuthorized, "Gmail の認可がまだです。bin/rails gmail:authorize を実行してください"
    rescue Signet::AuthorizationError => e
      raise self.class.token_error(e)
    end

    # トークンの更新の失敗を、原因ごとの例外にする。元の例外のメッセージは出さない（中身を確かめていないため）。
    # googleauth は、通信の失敗をやり直したあと "Unexpected error" で始まる AuthorizationError にして投げる
    def self.token_error(error)
      if error.message.start_with?("Unexpected error")
        ConnectionFailed.new("Google に接続できませんでした。時間をおいて、もう一度実行してください")
      else
        NotAuthorized.new("Gmail のトークンが無効です。bin/rails gmail:authorize で認可し直してください")
      end
    end

    # 認可の画面の URL。PKCE（認可コードが漏れても、この verifier を持つ処理以外では使えないようにする仕組み）と、
    # state（別の認可の結果を取り違えないための合言葉）を付ける
    def authorization_url(code_verifier:, state:)
      authorizer(code_verifier:).get_authorization_url(base_url: REDIRECT_URI, state:)
    end

    # 認可コードをトークンに換えて保存する。前に広い権限を許可していると、それも付いてくることがある
    # （googleauth は include_granted_scopes を付ける）ので、読み取り専用だけのときに限って保存する
    def store_credentials_from_code(code:, code_verifier:)
      user_authorizer = authorizer(code_verifier:)
      credentials = user_authorizer.get_credentials_from_code(user_id: USER_ID, code:, base_url: REDIRECT_URI)
      unless Array(credentials.granted_scopes) == [ SCOPE ]
        raise TooBroadScope, "読み取り専用以外の権限が付いているため、保存しませんでした。" \
                             "Google アカウントでアクセスを削除してから、認可し直してください（docs/setup/gmail-api.md）"
      end

      user_authorizer.store_credentials(USER_ID, credentials)
    rescue Signet::AuthorizationError => e
      raise self.class.token_error(e)
    end

    # 権限が広すぎるファイル・フォルダの一覧（空なら問題なし）
    def permission_problems
      { config_dir => 0o700, client_secret_path => 0o600, token_path => 0o600 }.filter_map do |path, expected|
        next unless path.exist?

        actual = path.stat.mode & 0o777
        "#{path}: #{format('%o', actual)}（#{format('%o', expected)} にする）" if actual & ~expected != 0
      end
    end

    # PKCE の code_verifier を作る。仕様（RFC 7636）は 43〜128 文字。
    # googleauth の generate_code_verifier は 32 文字のこともあるので使わない
    def self.generate_code_verifier = SecureRandom.urlsafe_base64(48) # 64 文字

    # 認証情報を持つので、中身を表示しない
    def inspect = "#<#{self.class.name} config_dir=#{config_dir}>"

    private

    def authorizer(code_verifier: nil)
      raise UnsafeConfig, "#{client_secret_path} がありません（docs/setup/gmail-api.md）" unless client_secret_path.exist?

      prepare_private_files!
      client_id = Google::Auth::ClientId.from_file(client_secret_path.to_s)
      token_store = Google::Auth::Stores::FileTokenStore.new(file: token_path.to_s)
      Google::Auth::UserAuthorizer.new(client_id, SCOPE, token_store, callback_uri: REDIRECT_URI, code_verifier:)
    end

    # トークンの保存先（YAML::Store）は、読むだけのときもファイルを権限の指定なしで作る（umask が 022 なら 644 になる）。
    # 読み書きの前に毎回、フォルダは 700、ファイルは 600 にそろえる（なければ 600 で作る）。
    # 保存は同じファイルへの上書きなので、権限はそのまま残る
    def prepare_private_files!
      FileUtils.mkdir_p(config_dir, mode: 0o700)
      config_dir.chmod(0o700)
      File.open(token_path, File::WRONLY | File::CREAT, 0o600) { }
      [ client_secret_path, token_path ].each { |path| path.chmod(0o600) }
    end

    # トークンを Git に入れないため、リポジトリの中のフォルダは使わない。
    # シンボリックリンクを通して中を指していないかも見るため、本当の場所どうしで比べる
    def ensure_outside_repository!
      repository = Rails.root.parent.realpath.to_s
      target = real_path(config_dir).to_s
      return unless target == repository || target.start_with?("#{repository}/")

      raise UnsafeConfig, "GMAIL_CONFIG_DIR がリポジトリの中を指しています。リポジトリの外のフォルダにしてください"
    end

    # まだないフォルダは、あるところまでさかのぼって本当の場所に直す
    def real_path(path)
      existing = path.ascend.find(&:exist?)
      existing.realpath.join(path.relative_path_from(existing))
    end
  end
end
