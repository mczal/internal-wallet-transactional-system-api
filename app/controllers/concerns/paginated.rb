# Offset pagination with a fixed page size, driven by `?page=` (default 1).
# Loads one row beyond the page to tell whether another page exists, so no
# COUNT(*) runs. The scope must be ordered deterministically.
module Paginated
  extend ActiveSupport::Concern

  PAGE_SIZE = 25

  class InvalidPage < StandardError; end

  included do
    rescue_from InvalidPage do
      render json: { error: "page must be a positive integer" }, status: :bad_request
    end
  end

  private

  def paginate(scope)
    page = Integer(params.fetch(:page, 1), exception: false)
    raise InvalidPage unless page&.positive?

    rows = scope.offset((page - 1) * PAGE_SIZE).limit(PAGE_SIZE + 1).to_a
    next_page = page + 1 if rows.size > PAGE_SIZE

    [ rows.first(PAGE_SIZE), { page: page, per_page: PAGE_SIZE, next_page: next_page } ]
  end
end
