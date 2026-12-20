module Api
  class BaseController < ApplicationController
    # 間違った指定は 400。エラーは RFC 9457（Problem Details）の形で返す
    rescue_from Timeline::InvalidParameter do |error|
      render json: {
        title: "パラメーターの値が正しくありません",
        status: 400,
        detail: error.message,
        parameter: error.parameter
      }, status: :bad_request, content_type: "application/problem+json"
    end
  end
end
