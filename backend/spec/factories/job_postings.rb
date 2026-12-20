FactoryBot.define do
  factory :job_posting do
    entry { association :entry, kind: "job" }
    company_name { "架空株式会社" }
  end
end
