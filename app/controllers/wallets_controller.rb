class WalletsController < ApplicationController
  include WalletJson

  def show
    render json: wallet_json(Current.user.wallet)
  end
end
