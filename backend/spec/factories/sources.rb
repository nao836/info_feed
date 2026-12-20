FactoryBot.define do
  factory :source do
    sequence(:key) { |n| "source#{n}" }
    sequence(:name) { |n| "ソース#{n}" }
    kind { "gmail" }
    category { "job" }
    config { {} }
    icon_url { "https://example.com/icon.png" }
  end
end
