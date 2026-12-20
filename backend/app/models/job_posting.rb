# 求人だけが持つ情報
class JobPosting < ApplicationRecord
  belongs_to :entry

  validates :entry_id, uniqueness: true
  validates :company_name, presence: true
end
