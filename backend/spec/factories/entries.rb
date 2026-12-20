FactoryBot.define do
  factory :entry do
    source
    kind { "notice" }
    sequence(:external_id) { |n| "external-#{n}" }
    title { "スカウトが3件届きました" }
    url { "https://example.com/messages" }
    published_at { Time.current }

    # 求人: job_posting も一緒に作る
    trait :job do
      kind { "job" }
      title { "Rails エンジニア" }
      job_posting { association :job_posting, entry: instance }
    end
  end
end
