module Wallets
  # Base for the endpoints that move money in or out of your wallet. Every
  # one of them is idempotent: see the Idempotent concern.
  class MoneyMovementsController < ApplicationController
    include Idempotent
    include WalletJson

    private

    def wallet
      Current.user.wallet
    end

    # Nested objects and arrays become nil and fail validation, instead of
    # being coerced into an amount or an id.
    def scalar_param(name)
      value = params[name]
      value unless value.is_a?(ActionController::Parameters) || value.is_a?(Array)
    end
  end
end
