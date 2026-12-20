# タイムラインの1件を、画面のカードに必要な項目だけの JSON にする
class EntrySerializer
  def initialize(entry)
    @entry = entry
  end

  def as_json(*)
    {
      id: @entry.id,
      kind: @entry.kind,
      title: @entry.title,
      url: @entry.url,
      thumbnail_url: @entry.thumbnail_url,
      published_at: @entry.published_at.iso8601,
      company_name: @entry.job_posting&.company_name, # 求人以外は null
      source: {
        key: @entry.source.key,
        name: @entry.source.name,
        icon_url: @entry.source.icon_url
      }
    }
  end
end
