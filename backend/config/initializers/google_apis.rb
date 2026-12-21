# Google API のクライアントは、Rails の中では Rails.logger を使い、debug ではレスポンス（メールの本文）まで
# ログに書く。個人情報をログに残さないため、自分のロガーを WARN で使わせる。
# googleauth のロガーは既定で無効（debug ではリフレッシュトークンまで出す）なので、設定しない
require "google/apis"

Google::Apis.logger = ActiveSupport::Logger.new($stdout, level: Logger::WARN)
