# 何度流しても同じ状態になるように書く（bin/rails db:seed）

# 情報源。どの環境でも入れる本物のデータ
# config.query は Gmail の検索条件（差出人で絞る）。取り込むメールの種類は設計書7章
# icon_url は、本物のアイコンを決めるまでダミー画像（frontend/public/dummy/）を指す
[
  { key: "green", name: "Green", query: "from:info@green-japan.com" },
  { key: "paiza", name: "paiza", query: "from:(scout@paiza.jp OR noreply@paiza.jp)" },
  { key: "findy", name: "Findy", query: "from:(support@findy-code.io OR mailmagazine@findy.co.jp)" }
].each do |attrs|
  source = Source.find_or_initialize_by(key: attrs[:key])
  source.update!(
    name: attrs[:name],
    kind: "gmail",
    category: "job",
    config: { "query" => attrs[:query] },
    icon_url: "/dummy/icon-#{attrs[:key]}.svg"
  )
end

# 開発環境だけ、画面を作るためのダミーデータを入れる
load Rails.root.join("db/seeds/development.rb") if Rails.env.development?
