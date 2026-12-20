require "rails_helper"

RSpec.describe JobPosting, type: :model do
  it "ファクトリの値で保存できる" do
    expect(build(:job_posting)).to be_valid
  end

  describe "バリデーション" do
    it "company_name がないと無効" do
      expect(build(:job_posting, company_name: nil)).not_to be_valid
    end

    it "entry がないと無効" do
      expect(build(:job_posting, entry: nil)).not_to be_valid
    end

    it "1つの entry に2つ目は作れない" do
      first = create(:job_posting)
      expect(build(:job_posting, entry: first.entry)).not_to be_valid
    end
  end
end
