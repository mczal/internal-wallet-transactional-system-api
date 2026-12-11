module Wallets
  class WithdrawalsController < MoneyMovementsController
    def create
      amount = scalar_param(:amount)

      respond_idempotently(status: :created, fingerprint: { amount: amount }) do
        transaction_json(wallet.withdraw(amount))
      end
    end
  end
end
