require "rails_helper"

# 本物の認証情報は使わない。一時フォルダに、形だけの値のクライアントの JSON を置く
RSpec.describe Gmail::Authorizer do
  let(:config_dir) { Pathname(Dir.mktmpdir("gmail-test")) }
  let(:fake_secret) { "fake-secret-for-test" }
  let(:authorizer) { described_class.new(config_dir: config_dir.to_s) }

  before do
    config_dir.join("client_secret.json").write(
      { installed: { client_id: "fake-client-id.example", client_secret: fake_secret } }.to_json
    )
  end

  after { FileUtils.remove_entry(config_dir) }

  it "リポジトリの中のフォルダは使えない" do
    expect { described_class.new(config_dir: Rails.root.join("tmp").to_s) }
      .to raise_error(Gmail::Authorizer::UnsafeConfig, /リポジトリの中/)
  end

  it "シンボリックリンクを通してリポジトリの中を指しても、使えない" do
    link = config_dir.join("link-to-repo")
    File.symlink(Rails.root.join("tmp"), link)
    expect { described_class.new(config_dir: link.join("gmail").to_s) }
      .to raise_error(Gmail::Authorizer::UnsafeConfig, /リポジトリの中/)
  end

  it "まだ認可していなければ NotAuthorized" do
    expect { authorizer.credentials }.to raise_error(Gmail::Authorizer::NotAuthorized, /gmail:authorize/)
  end

  it "クライアントの JSON がなければ UnsafeConfig" do
    config_dir.join("client_secret.json").delete
    expect { authorizer.credentials }.to raise_error(Gmail::Authorizer::UnsafeConfig)
  end

  describe "認可の URL" do
    let(:code_verifier) { described_class.generate_code_verifier }
    let(:params) do
      url = authorizer.authorization_url(code_verifier:, state: "state-123")
      URI.decode_www_form(URI(url).query).to_h
    end

    it "読み取り専用の権限だけを求め、PKCE（S256）と state を付ける" do
      expect(params).to include(
        "scope" => "https://www.googleapis.com/auth/gmail.readonly",
        "code_challenge_method" => "S256",
        "state" => "state-123",
        "redirect_uri" => "http://localhost",
        "access_type" => "offline"
      )
      expect(params["code_challenge"]).to be_present
      expect(params.values.join).not_to include(code_verifier)
    end
  end

  it "code_verifier は仕様（RFC 7636）の長さと文字だけでできている" do
    verifier = described_class.generate_code_verifier
    expect(verifier.length).to be_between(43, 128)
    expect(verifier).to match(/\A[A-Za-z0-9\-._~]+\z/)
  end

  describe "トークンのファイルの権限" do
    around do |example|
      original = File.umask(0o022) # 新しいファイルが 644 になる、よくある設定
      example.run
    ensure
      File.umask(original)
    end

    def mode(path) = path.stat.mode & 0o777

    it "認可の前に読んでも、フォルダは 700、トークンのファイルは 600 で作る" do
      config_dir.chmod(0o755)
      expect { authorizer.credentials }.to raise_error(Gmail::Authorizer::NotAuthorized)
      expect(mode(config_dir)).to eq 0o700
      expect(mode(authorizer.token_path)).to eq 0o600
    end

    it "すでにある、権限の広いファイルも 600 に直す" do
      authorizer.token_path.write("")
      authorizer.token_path.chmod(0o644)
      config_dir.join("client_secret.json").chmod(0o644)
      authorizer.credentials rescue Gmail::Authorizer::NotAuthorized
      expect(mode(authorizer.token_path)).to eq 0o600
      expect(mode(config_dir.join("client_secret.json"))).to eq 0o600
    end

    it "権限が広すぎるファイルを見つける" do
      config_dir.chmod(0o700)
      config_dir.join("client_secret.json").chmod(0o600)
      expect(authorizer.permission_problems).to be_empty

      config_dir.join("client_secret.json").chmod(0o644)
      expect(authorizer.permission_problems).to contain_exactly(/client_secret\.json: 644/)
    end
  end

  describe "認可コードの交換" do
    let(:credentials) { instance_double(Google::Auth::UserRefreshCredentials, granted_scopes: scopes) }

    before do
      allow_any_instance_of(Google::Auth::UserAuthorizer).to receive(:get_credentials_from_code).and_return(credentials)
      allow_any_instance_of(Google::Auth::UserAuthorizer).to receive(:store_credentials)
    end

    def exchange = authorizer.store_credentials_from_code(code: "fake-code", code_verifier: described_class.generate_code_verifier)

    context "読み取り専用の権限だけのとき" do
      let(:scopes) { [ Gmail::Authorizer::SCOPE ] }

      it "保存する" do
        expect_any_instance_of(Google::Auth::UserAuthorizer).to receive(:store_credentials).with("info_feed", credentials)
        exchange
      end
    end

    context "ほかの権限も付いているとき" do
      let(:scopes) { [ Gmail::Authorizer::SCOPE, "https://mail.google.com/" ] }

      it "保存せずに止める" do
        expect_any_instance_of(Google::Auth::UserAuthorizer).not_to receive(:store_credentials)
        expect { exchange }.to raise_error(Gmail::Authorizer::TooBroadScope, /保存しませんでした/)
      end
    end
  end

  describe ".token_error" do
    it "通信の失敗は ConnectionFailed（認可し直しには誘導しない）" do
      error = Signet::AuthorizationError.new("Unexpected error: #<Faraday::ConnectionFailed>")
      expect(described_class.token_error(error)).to be_a(Gmail::Authorizer::ConnectionFailed)
    end

    it "それ以外は NotAuthorized。元のメッセージは出さない" do
      error = Signet::AuthorizationError.new("invalid_grant secret-like-detail")
      result = described_class.token_error(error)
      expect(result).to be_a(Gmail::Authorizer::NotAuthorized)
      expect(result.message).not_to include("secret-like-detail")
    end
  end

  it "inspect に秘密を出さない" do
    expect(authorizer.inspect).not_to include(fake_secret)
  end
end
