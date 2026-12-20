require "rails_helper"

RSpec.describe Entry, type: :model do
  it "ファクトリの値で保存できる" do
    expect(build(:entry)).to be_valid
  end

  it "求人は job_posting と一緒に作れる" do
    entry = create(:entry, :job)
    expect(entry.job_posting.company_name).to start_with "サンプル企業"
  end

  describe "バリデーション" do
    %i[kind external_id title published_at].each do |attr|
      it "#{attr} がないと無効" do
        entry = build(:entry, attr => nil)
        expect(entry).not_to be_valid
        expect(entry.errors[attr]).to be_present
      end
    end

    it "source がないと無効" do
      expect(build(:entry, source: nil)).not_to be_valid
    end

    it "kind は job / notice / article 以外だと無効" do
      expect(build(:entry, kind: "event")).not_to be_valid
    end

    it "同じ source で external_id が重複すると無効" do
      source = create(:source)
      create(:entry, source:, external_id: "job-1")
      expect(build(:entry, source:, external_id: "job-1")).not_to be_valid
    end

    it "source が違えば同じ external_id でも有効" do
      create(:entry, external_id: "job-1")
      expect(build(:entry, external_id: "job-1")).to be_valid
    end

    it "url は 2048 文字まで" do
      base = "https://example.com/"
      expect(build(:entry, url: base + "a" * (2048 - base.size))).to be_valid
      expect(build(:entry, url: base + "a" * (2049 - base.size))).not_to be_valid
    end

    it "長い URL（2048 文字）を保存できる" do
      long_url = "https://example.com/" + "a" * 2028
      entry = create(:entry, url: long_url, thumbnail_url: long_url)
      expect(entry.reload.url.size).to eq 2048
    end
  end

  describe "関連" do
    it "削除すると job_posting も消える" do
      entry = create(:entry, :job)
      expect { entry.destroy }.to change(JobPosting, :count).by(-1)
    end
  end

  describe "DB の制約" do
    it "同じ source と external_id の組は DB でも二重に入らない" do
      entry = create(:entry)
      duplicate = build(:entry, source: entry.source, external_id: entry.external_id)
      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end
end
