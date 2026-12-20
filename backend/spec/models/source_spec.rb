require "rails_helper"

RSpec.describe Source, type: :model do
  it "ファクトリの値で保存できる" do
    expect(build(:source)).to be_valid
  end

  it "取得するかどうか（enabled）の初期値は true" do
    expect(Source.new.enabled).to be true
  end

  describe "バリデーション" do
    %i[key name kind category].each do |attr|
      it "#{attr} がないと無効" do
        source = build(:source, attr => nil)
        expect(source).not_to be_valid
        expect(source.errors[attr]).to be_present
      end
    end

    it "key が重複すると無効" do
      create(:source, key: "green")
      expect(build(:source, key: "green")).not_to be_valid
    end

    it "kind は gmail / rss 以外だと無効" do
      expect(build(:source, kind: "imap")).not_to be_valid
    end

    it "category は job / it / hobby 以外だと無効" do
      expect(build(:source, category: "news")).not_to be_valid
    end
  end

  describe "関連" do
    it "削除すると entries も消える" do
      source = create(:source)
      create(:entry, source:)
      expect { source.destroy }.to change(Entry, :count).by(-1)
    end
  end
end
