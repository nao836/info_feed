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

    it "保存するときは、自分だけが読める権限（600）で作る" do
      allow_any_instance_of(Google::Auth::UserAuthorizer).to receive(:get_and_store_credentials_from_code)
      authorizer.store_credentials_from_code(code: "fake-code", code_verifier: described_class.generate_code_verifier)
      expect(authorizer.token_path.stat.mode & 0o777).to eq 0o600
    end

    it "権限が広すぎるファイルを見つける" do
      config_dir.chmod(0o700)
      config_dir.join("client_secret.json").chmod(0o600)
      expect(authorizer.permission_problems).to be_empty

      config_dir.join("client_secret.json").chmod(0o644)
      expect(authorizer.permission_problems).to contain_exactly(/client_secret\.json: 644/)
    end
  end

  it "inspect に秘密を出さない" do
    expect(authorizer.inspect).not_to include(fake_secret)
  end
end
