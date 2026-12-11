require "rails_helper"

RSpec.describe IdempotencyKey, type: :model do
  let(:user) { create_user }

  def claim(owner, key)
    owner.idempotency_keys.create!(key: key, request_digest: IdempotencyKey.digest("POST", "/wallet/deposits"))
  end

  it "lets a user claim a key only once" do
    claim(user, "key-1")

    expect { claim(user, "key-1") }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "scopes keys to their user" do
    claim(user, "key-1")

    expect { claim(create_user(name: "John"), "key-1") }.not_to raise_error
  end

  it "rejects a key longer than #{IdempotencyKey::MAX_LENGTH} characters" do
    key = user.idempotency_keys.new(key: "k" * 256, request_digest: "digest")

    expect(key).not_to be_valid
    expect(key.errors[:key]).to include("is too long (maximum is 255 characters)")
  end

  it "fingerprints requests by their parts" do
    digest = IdempotencyKey.digest("POST", "/a", { amount: "1.00" })

    expect(digest).to eq(IdempotencyKey.digest("POST", "/a", { amount: "1.00" }))
    expect(digest).not_to eq(IdempotencyKey.digest("POST", "/a", { amount: "2.00" }))
  end
end
