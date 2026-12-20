module Api
  class EntriesController < BaseController
    # GET /api/entries?category=job&source=paiza&cursor=...
    # 知らないパラメーターは無視する
    def index
      page = Timeline.new(
        category: params[:category], source: params[:source], cursor: params[:cursor]
      ).page

      render json: {
        entries: page.entries.map { |entry| EntrySerializer.new(entry).as_json },
        next_cursor: page.next_cursor
      }
    end
  end
end
