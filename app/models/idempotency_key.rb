# A money request already carried out for a user, remembered by the
# client's Idempotency-Key so a retry replays the original response
# instead of moving money again. See the Idempotent controller concern.
class IdempotencyKey < ApplicationRecord
  MAX_LENGTH = 255

  belongs_to :user

  validates :key, presence: true, length: { maximum: MAX_LENGTH }
  validates :request_digest, presence: true

  def self.digest(*request_parts)
    Digest::SHA256.hexdigest(request_parts.to_json)
  end

  def matches?(request_digest)
    self.request_digest == request_digest
  end

  def record_response(status, body)
    update!(response_status: status, response_body: body)
  end
end
