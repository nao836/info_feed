module Api
  class BaseController < ApplicationController
    # 間違った指定は 400。エラーは RFC 9457（Problem Details）の形で返す。
    # 受け手は type（種類）と parameter（原因）で判断する。detail は人が読む説明で、受け手は解析しない
    INVALID_PARAMETER_TYPE = "/problems/invalid-parameter"

    rescue_from Timeline::InvalidParameter do |error|
      render json: {
        type: INVALID_PARAMETER_TYPE,
        title: "パラメーターの値が正しくありません",
        status: 400,
        detail: error.message,
        parameter: error.parameter
      }, status: :bad_request, content_type: "application/problem+json"
    end
  end
end
