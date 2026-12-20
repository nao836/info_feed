# 情報源（Green・paiza などのサイトや RSS フィード）
class Source < ApplicationRecord
  has_many :entries, dependent: :destroy

  enum :kind, { gmail: "gmail", rss: "rss" }, validate: true
  enum :category, { job: "job", it: "it", hobby: "hobby" }, prefix: true, validate: true

  validates :key, presence: true, uniqueness: true
  validates :name, presence: true
end
