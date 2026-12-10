require "rails_helper"

RSpec.describe Team, type: :model do
  it_behaves_like "a wallet owner" do
    let(:owner) { Team.new(name: "Engineering") }
  end

  it "is valid with a name" do
    expect(Team.new(name: "Engineering")).to be_valid
  end

  it "requires a name" do
    team = Team.new

    expect(team).not_to be_valid
    expect(team.errors[:name]).to include("can't be blank")
  end
end
