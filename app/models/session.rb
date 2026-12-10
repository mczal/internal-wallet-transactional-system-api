# A signed-in client. Its bearer token is the session id signed with the
# app's secret_key_base: it cannot be forged, it expires on its own, and
# destroying the session revokes it. No token is stored, so a database
# leak exposes nothing that can be used to sign in.
class Session < ApplicationRecord
  LIFETIME = 30.days
  TOKEN_PURPOSE = :api_session

  belongs_to :user

  def self.find_by_token(token)
    find_signed(token, purpose: TOKEN_PURPOSE)
  end

  def token
    signed_id(purpose: TOKEN_PURPOSE, expires_in: LIFETIME)
  end
end
