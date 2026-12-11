module Wallets
  class TransfersController < MoneyMovementsController
    def create
      amount = scalar_param(:amount)
      target_wallet_id = scalar_param(:target_wallet_id)

      respond_idempotently(status: :created, fingerprint: { amount: amount, target_wallet_id: target_wallet_id }) do
        target_wallet = Wallet.find(target_wallet_id) if target_wallet_id.present?
        transaction_json(wallet.transfer_to(target_wallet, amount))
      end
    end
  end
end
