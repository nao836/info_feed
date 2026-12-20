# タイムラインの1件（求人・お知らせ・記事）
class Entry < ApplicationRecord
  belongs_to :source
  has_one :job_posting, dependent: :destroy

  enum :kind, { job: "job", notice: "notice", article: "article" }, validate: true

  # 新しい順。受信日時が同じなら id の大きいほうを先にして、順番を1つに決める
  scope :timeline, -> { order(published_at: :desc, id: :desc) }
  # カーソル（前のページの最後の1件）より古いもの
  scope :older_than, ->(published_at, id) {
    where("entries.published_at < :published_at OR (entries.published_at = :published_at AND entries.id < :id)",
          published_at:, id:)
  }

  validates :external_id, presence: true, uniqueness: { scope: :source_id }
  validates :title, presence: true
  validates :url, :thumbnail_url, length: { maximum: 2048 }
  validates :published_at, presence: true
end
