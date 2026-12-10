# Gives the including model exactly one wallet, created in the same database
# transaction as the record itself so an owner never exists without one.
# Owners cannot be destroyed: their wallet anchors financial history.
module HasWallet
  extend ActiveSupport::Concern

  included do
    has_one :wallet, as: :owner, dependent: :restrict_with_exception
    after_create :create_wallet!

    delegate :balance, to: :wallet
  end
end
