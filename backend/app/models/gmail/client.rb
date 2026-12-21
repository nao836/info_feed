module Gmail
  # Gmail のメールを読む（読み取り専用）。本文の解析は求人メールのパーサー（#7）で行う
  class Client
    # 一覧で使うヘッダーだけを持つ。本文は持たない
    Message = Data.define(:id, :from, :subject, :date)

    HEADERS = %w[From Subject Date].freeze

    def self.build(authorizer: Authorizer.new)
      service = Google::Apis::GmailV1::GmailService.new
      service.authorization = authorizer.credentials
      new(service)
    end

    def initialize(service)
      @service = service
    end

    # 検索条件（Gmail の検索窓と同じ書き方）に合うメールを、新しい順に最大 limit 件
    def messages(query:, limit: 50)
      message_ids(query:, limit:).map { |id| fetch_headers(id) }
    end

    # Google が実際に与えた権限の一覧（秘密ではない）。保存済みのトークンには要求した権限しか入っていないので、
    # トークンを更新して、その応答に入っている権限を見る。リフレッシュトークンが有効かの確かめにもなる
    def granted_scopes
      credentials = @service.authorization
      credentials.fetch_access_token!
      Array(credentials.granted_scopes)
    rescue Signet::AuthorizationError
      raise Authorizer::NotAuthorized, "Gmail のトークンが無効です。bin/rails gmail:authorize で認可し直してください"
    end

    # 認証情報を持つので、中身を表示しない
    def inspect = "#<#{self.class.name}>"

    private

    def message_ids(query:, limit:)
      ids = []
      page_token = nil
      loop do
        result = @service.list_user_messages("me", q: query, max_results: [ limit - ids.size, 500 ].min, page_token:)
        ids.concat(Array(result.messages).map(&:id))
        page_token = result.next_page_token
        break if page_token.nil? || ids.size >= limit
      end
      ids.first(limit)
    end

    def fetch_headers(id)
      message = @service.get_user_message("me", id, format: "metadata", metadata_headers: HEADERS)
      headers = Array(message.payload&.headers).to_h { |header| [ header.name, header.value ] }
      Message.new(id:, from: headers["From"], subject: headers["Subject"], date: headers["Date"])
    end
  end
end
