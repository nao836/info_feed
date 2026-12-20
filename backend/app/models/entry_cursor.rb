# タイムラインのページ送りの目印（前のページの最後の1件の「受信日時と id」）
# 利用者から見て意味のない文字列にするため、JSON を URL で使える Base64 にする
module EntryCursor
  class Invalid < StandardError; end

  def self.encode(entry)
    json = { p: entry.published_at.iso8601(6), i: entry.id }.to_json
    Base64.urlsafe_encode64(json, padding: false)
  end

  # [受信日時, id] を返す。読めない文字列なら Invalid
  def self.decode(cursor)
    data = JSON.parse(Base64.urlsafe_decode64(cursor))
    [ Time.iso8601(data.fetch("p")), Integer(data.fetch("i")) ]
  rescue ArgumentError, TypeError, KeyError, NoMethodError, JSON::ParserError
    raise Invalid
  end
end
