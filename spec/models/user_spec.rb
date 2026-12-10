require "rails_helper"

RSpec.describe User, type: :model do
  def build_user(email: "jane@example.com")
    User.new(name: "Jane", email: email, password: UserHelpers::USER_PASSWORD)
  end

  it_behaves_like "a wallet owner" do
    let(:owner) { build_user }
  end

  it "is valid with a name, an email and a password" do
    expect(build_user).to be_valid
  end

  it "uses a UUID primary key" do
    expect(create_user.id).to match(/\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/)
  end

  describe "password" do
    it "is required" do
      user = User.new(name: "Jane", email: "jane@example.com")

      expect(user).not_to be_valid
      expect(user.errors[:password]).to include("can't be blank")
    end

    it "is stored only as a bcrypt digest" do
      user = create_user

      expect(user.password_digest).to start_with("$2a$")
      expect(user.password_digest).not_to include(UserHelpers::USER_PASSWORD)
    end
  end

  describe ".authenticate_by" do
    before { create_user }

    it "returns the user for a matching email and password" do
      expect(User.authenticate_by(email: "JANE@example.com", password: UserHelpers::USER_PASSWORD)).to be_a(User)
    end

    it "returns nil for a wrong password or an unknown email" do
      expect(User.authenticate_by(email: "jane@example.com", password: "wrong")).to be_nil
      expect(User.authenticate_by(email: "nobody@example.com", password: UserHelpers::USER_PASSWORD)).to be_nil
    end
  end

  it "requires a name" do
    user = User.new(email: "jane@example.com")

    expect(user).not_to be_valid
    expect(user.errors[:name]).to include("can't be blank")
  end

  it "rejects a malformed email" do
    user = build_user(email: "not-an-email")

    expect(user).not_to be_valid
    expect(user.errors[:email]).to include("is invalid")
  end

  it "normalizes the email to lowercase without surrounding spaces" do
    expect(build_user(email: "  Jane@Example.COM ").email).to eq("jane@example.com")
  end

  it "rejects an email that differs from an existing one only in case" do
    build_user.save!
    duplicate = build_user(email: "JANE@example.com")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:email]).to include("has already been taken")
  end
end
