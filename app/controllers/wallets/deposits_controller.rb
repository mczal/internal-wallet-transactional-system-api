module Wallets
  class DepositsController < MoneyMovementsController
    def create
      amount = scalar_param(:amount)

      respond_idempotently(status: :created, fingerprint: { amount: amount }) do
        transaction_json(wallet.deposit(amount))
      end
    end
  end
end
