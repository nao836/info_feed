# タイムラインの1件（求人・お知らせ・記事）
class Entry < ApplicationRecord
  belongs_to :source
  has_one :job_posting, dependent: :destroy

  enum :kind, { job: "job", notice: "notice", article: "article" }, validate: true

  validates :external_id, presence: true, uniqueness: { scope: :source_id }
  validates :title, presence: true
  validates :url, :thumbnail_url, length: { maximum: 2048 }
  validates :published_at, presence: true
end
