require "rails_helper"

RSpec.describe "GET /api/entries", type: :request do
  # let だと1回目の値を覚えてしまうので、毎回 response から読む
  def json = response.parsed_body
  let(:green) { create(:source, key: "green", name: "Green", category: "job") }
  let(:rss) { create(:source, key: "blog", name: "ブログ", kind: "rss", category: "it") }

  def get_entries(params = {})
    get "/api/entries", params:
  end

  describe "並び順と返す項目" do
    it "新しい順に返し、受信日時が同じなら id の大きいほうを先にする" do
      now = Time.current.change(usec: 0)
      old = create(:entry, source: green, published_at: now - 1.hour)
      same_a = create(:entry, source: green, published_at: now)
      same_b = create(:entry, source: green, published_at: now)

      get_entries
      expect(response).to have_http_status(:ok)
      expect(json["entries"].pluck("id")).to eq [ same_b.id, same_a.id, old.id ]
    end

    it "求人はカードに必要な項目と会社名を返す" do
      entry = create(:entry, :job, source: green, thumbnail_url: "https://example.com/t.png")

      get_entries
      expect(json["entries"].first).to eq(
        "id" => entry.id,
        "kind" => "job",
        "title" => entry.title,
        "url" => entry.url,
        "thumbnail_url" => "https://example.com/t.png",
        "published_at" => entry.published_at.iso8601,
        "company_name" => entry.job_posting.company_name,
        "source" => { "key" => "green", "name" => "Green", "icon_url" => green.icon_url }
      )
    end

    it "お知らせの company_name は null" do
      create(:entry, source: green, kind: "notice")
      get_entries
      expect(json["entries"].first["company_name"]).to be_nil
    end
  end

  describe "ページ送り（カーソル）" do
    before do
      25.times { |i| create(:entry, source: green, published_at: i.minutes.ago) }
    end

    it "20 件ずつ返し、next_cursor で続きを読める。最後のページの next_cursor は null" do
      get_entries
      first_page = json["entries"].pluck("id")
      expect(first_page.size).to eq 20
      expect(json["next_cursor"]).to be_present

      get_entries(cursor: json["next_cursor"])
      second_page = json["entries"].pluck("id")
      expect(second_page.size).to eq 5
      expect(json["next_cursor"]).to be_nil
      expect(first_page + second_page).to eq Entry.timeline.ids
    end

    it "読んでいる途中で新しい1件が入っても、2ページ目がずれない" do
      get_entries
      cursor = json["next_cursor"]
      expected = Entry.timeline.ids.last(5)

      create(:entry, source: green, published_at: Time.current)
      get_entries(cursor:)
      expect(json["entries"].pluck("id")).to eq expected
    end

    it "ちょうど 20 件なら next_cursor は null" do
      Entry.timeline.offset(20).destroy_all
      get_entries
      expect(json["next_cursor"]).to be_nil
    end
  end

  describe "絞り込み" do
    let!(:job_entry) { create(:entry, source: green) }
    let!(:it_entry) { create(:entry, source: rss, kind: "article") }

    it "category で絞り込める" do
      get_entries(category: "it")
      expect(json["entries"].pluck("id")).to eq [ it_entry.id ]
    end

    it "source（key）で絞り込める" do
      get_entries(source: "green")
      expect(json["entries"].pluck("id")).to eq [ job_entry.id ]
    end

    it "空の値は指定なしとして扱う" do
      get_entries(category: "", source: "")
      expect(json["entries"].size).to eq 2
    end

    it "知らないパラメーターは無視する" do
      get_entries(foo: "bar")
      expect(response).to have_http_status(:ok)
      expect(json["entries"].size).to eq 2
    end
  end

  describe "間違った指定（400・Problem Details）" do
    it "category が決まった値以外" do
      get_entries(category: "news")
      expect(response).to have_http_status(:bad_request)
      expect(response.media_type).to eq "application/problem+json"
      expect(json.keys).to match_array %w[type title status detail parameter]
      expect(json).to include("type" => "/problems/invalid-parameter", "status" => 400, "parameter" => "category")
      expect(json["detail"]).to include("job / it / hobby")
    end

    it "source が存在しない" do
      get_entries(source: "unknown")
      expect(response).to have_http_status(:bad_request)
      expect(json).to include("type" => "/problems/invalid-parameter", "parameter" => "source")
    end

    it "長い source は、detail に切り詰めて入れる" do
      get_entries(source: "a" * 200)
      expect(response).to have_http_status(:bad_request)
      expect(json["detail"].length).to be < 100
    end

    it "cursor が壊れている" do
      [ "abc", "!!!", Base64.urlsafe_encode64("[1]"), Base64.urlsafe_encode64('{"p":"x","i":1}') ].each do |cursor|
        get_entries(cursor:)
        expect(response).to have_http_status(:bad_request), "cursor=#{cursor}"
        expect(json).to include("type" => "/problems/invalid-parameter", "parameter" => "cursor")
      end
    end
  end
end
