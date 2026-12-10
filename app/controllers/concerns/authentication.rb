# Requires `Authorization: Bearer <token>` on every action unless the
# controller opts out with allow_unauthenticated_access. Tokens are issued
# by POST /session.
module Authentication
  extend ActiveSupport::Concern
  include ActionController::HttpAuthentication::Token::ControllerMethods

  included do
    before_action :require_authentication
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private

  def require_authentication
    Current.session = authenticate_with_http_token { |token, _options| Session.find_by_token(token) }
    render_unauthorized unless Current.session
  end

  def render_unauthorized
    headers["WWW-Authenticate"] = %(Bearer realm="Application")
    render json: { error: "Missing, invalid or expired bearer token" }, status: :unauthorized
  end
end
