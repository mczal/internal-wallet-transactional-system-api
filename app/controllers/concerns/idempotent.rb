# Makes a money-moving action safe to retry. Clients send a unique
# Idempotency-Key header per intended operation, and the key is claimed in
# the same database transaction that moves the money, so both commit or
# neither does:
#
# - A retry with the same key and request replays the original response.
# - Reusing a key for a different request is refused with 422.
# - A failed attempt rolls back its claim too, so it can be retried.
#
# The key is claimed before the money moves. When two identical requests
# race, the unique index on (user, key) holds the second claim until the
# first transaction ends; if the first committed, the second fails before
# touching any wallet and replays the first response.
module Idempotent
  extend ActiveSupport::Concern

  HEADER = "Idempotency-Key"

  private

  # Runs the block at most once per key for the current user and renders
  # its result. `fingerprint` is everything in the request that affects
  # the outcome, used to detect a key reused for a different request.
  def respond_idempotently(status:, fingerprint:)
    key = request.headers[HEADER].to_s
    return render_invalid_key if key.empty? || key.length > IdempotencyKey::MAX_LENGTH

    digest = IdempotencyKey.digest(request.method, request.path, fingerprint)
    stored = Current.user.idempotency_keys.find_by(key: key)
    return replay(stored, digest) if stored

    body = ApplicationRecord.transaction do
      claim = Current.user.idempotency_keys.create!(key: key, request_digest: digest)
      yield.tap { |result| claim.record_response(Rack::Utils.status_code(status), result) }
    end
    render json: body, status: status
  rescue ActiveRecord::RecordNotUnique => error
    stored = Current.user.idempotency_keys.find_by(key: key)
    raise error unless stored

    replay(stored, digest)
  end

  def replay(stored, digest)
    unless stored.matches?(digest)
      return render json: { error: "#{HEADER} was already used for a different request" },
        status: :unprocessable_content
    end

    response.headers["Idempotent-Replayed"] = "true"
    render json: stored.response_body, status: stored.response_status
  end

  def render_invalid_key
    render json: { error: "#{HEADER} header is required, at most #{IdempotencyKey::MAX_LENGTH} characters" },
      status: :bad_request
  end
end
