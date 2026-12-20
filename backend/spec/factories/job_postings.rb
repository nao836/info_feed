FactoryBot.define do
  factory :job_posting do
    entry { association :entry, kind: "job" }
    sequence(:company_name) { |n| "サンプル企業#{n}" }
  end
end
