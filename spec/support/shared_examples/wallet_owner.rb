# Usage: it_behaves_like "a wallet owner" do
#          let(:owner) { <unsaved, valid record> }
#        end
RSpec.shared_examples "a wallet owner" do
  it "gets its own wallet when created" do
    owner.save!

    expect(owner.wallet).to be_persisted
    expect(owner.wallet.owner).to eq(owner)
  end

  it "is not saved when its wallet cannot be created" do
    owner.id = SecureRandom.uuid
    Wallet.insert!({ owner_type: owner.class.name, owner_id: owner.id })

    expect { owner.save! }.to raise_error(ActiveRecord::RecordNotUnique)
    expect(owner.class.exists?(owner.id)).to be(false)
  end

  it "cannot be destroyed once it has a wallet" do
    owner.save!

    expect { owner.destroy }.to raise_error(ActiveRecord::DeleteRestrictionError)
    expect(owner.class.exists?(owner.id)).to be(true)
  end
end
