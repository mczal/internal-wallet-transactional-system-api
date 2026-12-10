require "rails_helper"

RSpec.describe Session, type: :model do
  let(:user) { create_user }
  let(:session) { user.sessions.create! }

  describe ".find_by_token" do
    it "finds the session its token was issued for" do
      expect(Session.find_by_token(session.token)).to eq(session)
    end

    it "rejects a tampered token" do
      expect(Session.find_by_token("#{session.token}x")).to be_nil
    end

    it "rejects a token signed for another purpose" do
      expect(Session.find_by_token(session.signed_id(purpose: :password_reset))).to be_nil
    end

    it "rejects a token once it has expired" do
      token = session.token

      travel Session::LIFETIME + 1.second do
        expect(Session.find_by_token(token)).to be_nil
      end
    end

    it "rejects a token whose session was destroyed" do
      token = session.token
      session.destroy!

      expect(Session.find_by_token(token)).to be_nil
    end

    it "rejects a missing or empty token" do
      expect(Session.find_by_token(nil)).to be_nil
      expect(Session.find_by_token("")).to be_nil
    end
  end
end
