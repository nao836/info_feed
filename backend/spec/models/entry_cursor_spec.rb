require "rails_helper"

RSpec.describe EntryCursor do
  it "受信日時（マイクロ秒まで）と id を戻せる" do
    entry = build_stubbed(:entry, id: 42, published_at: Time.zone.parse("2026-12-20 10:00:00.123456"))
    published_at, id = described_class.decode(described_class.encode(entry))
    expect(published_at).to eq entry.published_at
    expect(id).to eq 42
  end

  it "URL にそのまま使える文字だけでできている" do
    entry = build_stubbed(:entry, id: 1)
    expect(described_class.encode(entry)).to match(/\A[A-Za-z0-9_-]+\z/)
  end

  it "読めない文字列は Invalid" do
    expect { described_class.decode("abc") }.to raise_error(EntryCursor::Invalid)
  end
end
