module Wallets
  class TransactionsController < ApplicationController
    include Paginated
    include WalletJson

    def index
      history = Current.user.wallet.transactions.order(created_at: :desc, id: :desc)
      transactions, pagination = paginate(history)

      render json: { transactions: transactions.map { |transaction| transaction_json(transaction) }, pagination: pagination }
    end
  end
end
