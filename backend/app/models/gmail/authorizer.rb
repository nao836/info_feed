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
    rescue Signet::AuthorizationError
      raise NotAuthorized, "Gmail のトークンが無効です。bin/rails gmail:authorize で認可し直してください"
    end

    # 認可の画面の URL。PKCE（認可コードが漏れても、この verifier を持つ処理以外では使えないようにする仕組み）と、
    # state（別の認可の結果を取り違えないための合言葉）を付ける
    def authorization_url(code_verifier:, state:)
      authorizer(code_verifier:).get_authorization_url(base_url: REDIRECT_URI, state:)
    end

    # 認可コードをトークンに換えて保存する
    def store_credentials_from_code(code:, code_verifier:)
      prepare_private_files!
      authorizer(code_verifier:).get_and_store_credentials_from_code(user_id: USER_ID, code:, base_url: REDIRECT_URI)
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

      client_id = Google::Auth::ClientId.from_file(client_secret_path.to_s)
      token_store = Google::Auth::Stores::FileTokenStore.new(file: token_path.to_s)
      Google::Auth::UserAuthorizer.new(client_id, SCOPE, token_store, callback_uri: REDIRECT_URI, code_verifier:)
    end

    # トークンの保存先（YAML::Store）は、ファイルを権限の指定なしで作る（umask が 022 なら 644 になる）。
    # 先に自分だけが読める権限で作っておく。保存は同じファイルへの上書きなので、権限はそのまま残る
    def prepare_private_files!
      FileUtils.mkdir_p(config_dir, mode: 0o700)
      File.open(token_path, File::WRONLY | File::CREAT, 0o600) { } unless token_path.exist?
    end

    # トークンを Git に入れないため、リポジトリの中のフォルダは使わない
    def ensure_outside_repository!
      repository = Rails.root.parent.expand_path
      return unless config_dir.to_s == repository.to_s || config_dir.to_s.start_with?("#{repository}/")

      raise UnsafeConfig, "GMAIL_CONFIG_DIR がリポジトリの中を指しています。リポジトリの外のフォルダにしてください"
    end
  end
end
