require "rails_helper"

RSpec.describe "seed" do
  let(:load_development_seed) { -> { load Rails.root.join("db/seeds/development.rb") } }

  it "情報源を3件入れ、2回流しても増えない" do
    2.times { Rails.application.load_seed }
    expect(Source.pluck(:key)).to contain_exactly("green", "paiza", "findy")
  end

  describe "開発用のダミーデータ" do
    before { Rails.application.load_seed }

    it "求人 24 件・お知らせ 6 件を入れ、2回流しても増えない" do
      2.times { load_development_seed.call }
      expect(Entry.job.count).to eq 24
      expect(Entry.notice.count).to eq 6
      expect(JobPosting.count).to eq 24
    end

    it "ダミー以外のデータは消さない" do
      real = create(:entry, source: Source.find_by!(key: "green"), external_id: "real-1")
      load_development_seed.call
      expect(Entry.exists?(real.id)).to be true
    end

    it "会社名はすべて「サンプル企業」で始まる" do
      load_development_seed.call
      expect(JobPosting.pluck(:company_name)).to all(start_with("サンプル企業"))
    end
  end
end
