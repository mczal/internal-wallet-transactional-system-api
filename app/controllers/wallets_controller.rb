class WalletsController < ApplicationController
  include Paginated
  include WalletJson

  # A directory of transfer targets. Balances are private to each owner.
  def index
    wallets, pagination = paginate(Wallet.includes(:owner).order(:created_at, :id))

    render json: { wallets: wallets.map { |wallet| wallet_summary_json(wallet) }, pagination: pagination }
  end

  def show
    render json: wallet_json(Current.user.wallet)
  end
end
