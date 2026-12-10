# A ledger entry moving money into, out of, or between wallets. Only the STI
# subclasses Credit, Debit and Transfer are stored; each defines which
# wallets it requires. Entries are immutable once saved: a mistake is
# corrected by recording a new entry, never by editing an old one.
class Transaction < ApplicationRecord
  belongs_to :source_wallet, class_name: "Wallet", optional: true
  belongs_to :target_wallet, class_name: "Wallet", optional: true

  validates :type, presence: true
  validates :amount, numericality: { greater_than: 0 }
  validate :amount_fits_in_cents
  validate :source_wallet_covers_amount, if: -> { source_wallet && amount&.positive? }

  def readonly?
    persisted? || super
  end

  private

  # The decimal column rounds to two places on assignment, so this checks
  # the raw input: excess precision is rejected, never silently rounded.
  def amount_fits_in_cents
    raw_amount = BigDecimal(amount_before_type_cast.to_s, exception: false)
    return if raw_amount.nil? || raw_amount.round(2) == raw_amount

    errors.add(:amount, "must have at most 2 decimal places")
  end

  # Only race-free while the source wallet is locked, which is why money
  # should leave a wallet through Wallet#withdraw and Wallet#transfer_to.
  def source_wallet_covers_amount
    return if source_wallet.balance >= amount

    errors.add(:amount, "exceeds the source wallet balance")
  end
end
