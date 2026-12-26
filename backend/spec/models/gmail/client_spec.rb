require "rails_helper"

# 本物の Gmail API は呼ばない。Gmail のサービスの代わりに偽物（ダブル）を渡す
RSpec.describe Gmail::Client do
  let(:service) { instance_double(Google::Apis::GmailV1::GmailService) }
  let(:client) { described_class.new(service) }

  def list_result(ids, next_page_token: nil)
    Google::Apis::GmailV1::ListMessagesResponse.new(
      messages: ids.map { |id| Google::Apis::GmailV1::Message.new(id:) },
      next_page_token:
    )
  end

  def message(id, from:, subject:)
    headers = { "From" => from, "Subject" => subject, "Date" => "Mon, 21 Dec 2026 10:00:00 +0900" }
      .map { |name, value| Google::Apis::GmailV1::MessagePartHeader.new(name:, value:) }
    Google::Apis::GmailV1::Message.new(id:, payload: Google::Apis::GmailV1::MessagePart.new(headers:))
  end

  before do
    allow(service).to receive(:get_user_message) do |_user, id, **options|
      expect(options).to include(format: "metadata", metadata_headers: %w[From Subject Date])
      message(id, from: "求人サイト <info@example.com>", subject: "件名 #{id}")
    end
  end

  describe "#messages" do
    it "ページをまたいで、ID とヘッダーだけを取り出す" do
      allow(service).to receive(:list_user_messages)
        .with("me", q: "from:example.com", max_results: 3, page_token: nil).and_return(list_result(%w[a b], next_page_token: "p2"))
      allow(service).to receive(:list_user_messages)
        .with("me", q: "from:example.com", max_results: 1, page_token: "p2").and_return(list_result(%w[c]))

      messages = client.messages(query: "from:example.com", limit: 3)
      expect(messages.map(&:id)).to eq %w[a b c]
      expect(messages.first).to have_attributes(from: "求人サイト <info@example.com>", subject: "件名 a")
    end

    it "メールがなければ空" do
      allow(service).to receive(:list_user_messages).and_return(list_result([]))
      expect(client.messages(query: "from:none")).to eq []
    end
  end

  describe "#granted_scopes" do
    let(:credentials) { instance_double(Google::Auth::UserRefreshCredentials, granted_scopes: [ Gmail::Authorizer::SCOPE ]) }

    before { allow(service).to receive(:authorization).and_return(credentials) }

    it "トークンを更新して、実際に与えられた権限を返す" do
      allow(credentials).to receive(:fetch_access_token!)
      expect(client.granted_scopes).to eq [ Gmail::Authorizer::SCOPE ]
      expect(credentials).to have_received(:fetch_access_token!)
    end

    it "通信の失敗なら ConnectionFailed" do
      allow(credentials).to receive(:fetch_access_token!).and_raise(Signet::AuthorizationError, "Unexpected error: connection failed")
      expect { client.granted_scopes }.to raise_error(Gmail::Authorizer::ConnectionFailed, /接続できませんでした/)
    end

    it "トークンが無効なら NotAuthorized" do
      allow(credentials).to receive(:fetch_access_token!).and_raise(Signet::AuthorizationError, "invalid_grant")
      expect { client.granted_scopes }.to raise_error(Gmail::Authorizer::NotAuthorized, /認可し直して/)
    end
  end

  it "inspect に中身を出さない" do
    expect(client.inspect).to eq "#<Gmail::Client>"
  end
end
