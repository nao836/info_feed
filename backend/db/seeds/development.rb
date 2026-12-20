# 画面を作るためのダミーデータ（開発環境だけ。db/seeds.rb から読み込む）
# - 会社名は「サンプル企業N」（ファクトリの連番）。実在の会社・人・メールの中身は使わない
# - external_id が dummy- で始まるものだけを消して作り直す。本物のデータは消さない

Entry.where("external_id LIKE ?", "dummy-%").destroy_all

job_titles = [
  "Rails エンジニア", "フロントエンドエンジニア（React）", "バックエンドエンジニア（Go）", "SRE",
  "テックリード", "フルスタックエンジニア", "QA エンジニア", "データエンジニア"
]

notice_titles = [
  "スカウトが3件届きました", "企業から「気になる！」が2件届いています", "スカウトが1件届きました",
  "企業から「気になる！」が5件届いています", "スカウトが4件届きました", "スカウトが2件届きました"
]

# 受信日時を直近7日に散らす（i が小さいほど新しい）
received_at = ->(i) { Time.current - (i * 5.5).hours }
index = 0

{
  "green" => ->(_n) { nil }, # Green はメールに画像がない → アイコンになる
  "paiza" => ->(n) { "/dummy/thumb-#{n % 4 + 1}.svg" },
  "findy" => ->(n) { n.zero? ? "https://example.invalid/broken.png" : "/dummy/thumb-#{(n + 2) % 4 + 1}.svg" } # 1件だけ読めない URL
}.each do |key, thumbnail|
  source = Source.find_by!(key:)

  job_titles.each_with_index do |title, n|
    FactoryBot.create(
      :entry, :job,
      source:, title:,
      external_id: "dummy-#{key}-job-#{n + 1}",
      url: "https://example.com/#{key}/jobs/#{n + 1}",
      thumbnail_url: thumbnail.call(n),
      published_at: received_at.call(index += 1)
    )
  end
end

paiza = Source.find_by!(key: "paiza")
notice_titles.each_with_index do |title, n|
  FactoryBot.create(
    :entry,
    source: paiza, title:,
    external_id: "dummy-paiza-notice-#{n + 1}",
    url: "https://example.com/paiza/messages",
    published_at: received_at.call(index += 1)
  )
end
