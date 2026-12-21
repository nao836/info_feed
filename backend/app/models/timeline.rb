# タイムラインの1ページ分を取り出す（絞り込み・カーソルでのページ送り）
class Timeline
  PER_PAGE = 20

  # 間違った指定。parameter はどのクエリが原因か
  class InvalidParameter < StandardError
    attr_reader :parameter

    def initialize(parameter, message)
      @parameter = parameter
      super(message)
    end
  end

  Page = Data.define(:entries, :next_cursor)

  def initialize(category: nil, source: nil, cursor: nil)
    @category = category.presence
    @source_key = source.presence
    @cursor = cursor.presence
  end

  def page
    scope = Entry.includes(:source, :job_posting).timeline
    scope = scope.where(source: Source.where(category: valid_category)) if @category
    scope = scope.where(source: find_source) if @source_key
    scope = scope.older_than(*decode_cursor) if @cursor

    # 1件多く読み、次のページがあるかを確かめる
    records = scope.limit(PER_PAGE + 1).to_a
    entries = records.first(PER_PAGE)
    Page.new(entries:, next_cursor: records.size > PER_PAGE ? EntryCursor.encode(entries.last) : nil)
  end

  private

  def valid_category
    return @category if Source.categories.key?(@category)

    raise InvalidParameter.new("category", "category は #{Source.categories.keys.join(' / ')} のいずれかです")
  end

  def find_source
    Source.find_by(key: @source_key) or
      # 入力値をそのまま返すので、長い値は切り詰める
      raise InvalidParameter.new("source", "source「#{@source_key.truncate(50)}」は見つかりません")
  end

  def decode_cursor
    EntryCursor.decode(@cursor)
  rescue EntryCursor::Invalid
    raise InvalidParameter.new("cursor", "cursor が正しくありません。前のレスポンスの next_cursor をそのまま渡してください")
  end
end
