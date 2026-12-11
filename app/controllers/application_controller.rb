class ApplicationController < ActionController::API
  include Authentication

  rescue_from ActiveRecord::RecordInvalid do |error|
    render json: { errors: error.record.errors.to_hash }, status: :unprocessable_content
  end

  rescue_from ActiveRecord::RecordNotFound do |error|
    render json: { error: "#{error.model || "Record"} not found" }, status: :not_found
  end
end
