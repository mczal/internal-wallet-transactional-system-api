require "rails_helper"

RSpec.describe User, type: :model do
  def build_user(email: "jane@example.com")
    User.new(name: "Jane", email: email)
  end

  it_behaves_like "a wallet owner" do
    let(:owner) { build_user }
  end

  it "is valid with a name and an email" do
    expect(build_user).to be_valid
  end

  it "uses a UUID primary key" do
    user = User.create!(name: "Jane", email: "jane@example.com")

    expect(user.id).to match(/\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/)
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
