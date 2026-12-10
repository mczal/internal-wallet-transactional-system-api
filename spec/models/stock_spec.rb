require "rails_helper"

RSpec.describe Stock, type: :model do
  it_behaves_like "a wallet owner" do
    let(:owner) { Stock.new(symbol: "AAPL", name: "Apple Inc.") }
  end

  it "is valid with a symbol and a name" do
    expect(Stock.new(symbol: "AAPL", name: "Apple Inc.")).to be_valid
  end

  it "requires a symbol and a name" do
    stock = Stock.new

    expect(stock).not_to be_valid
    expect(stock.errors.attribute_names).to contain_exactly(:symbol, :name)
  end

  it "normalizes the symbol to uppercase without surrounding spaces" do
    expect(Stock.new(symbol: " aapl ").symbol).to eq("AAPL")
  end

  it "rejects a symbol that is already taken" do
    Stock.create!(symbol: "AAPL", name: "Apple Inc.")
    duplicate = Stock.new(symbol: "aapl", name: "Apple duplicate")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:symbol]).to include("has already been taken")
  end
end
