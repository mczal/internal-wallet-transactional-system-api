class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # Primary keys are random UUIDs, so ordering by id is meaningless.
  # `first`, `last` and other implicitly ordered queries use creation time.
  self.implicit_order_column = "created_at"
end
