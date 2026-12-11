require "rails_helper"

RSpec.configure do |config|
  # Must match `openapi_root` in config/initializers/rswag_api.rb, which serves
  # the files that `bin/rails rswag:specs:swaggerize` writes here.
  config.openapi_root = Rails.root.join("swagger").to_s

  # Operations documented in request specs go into the first document unless
  # the example group is tagged with `openapi_spec: "<path>"`.
  # No `servers` entry: Swagger UI then targets the host it is served from.
  config.openapi_specs = {
    "v1/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "Internal Wallet Transactional System API",
        version: "v1"
      },
      paths: {},
      components: {
        securitySchemes: {
          bearer: { type: :http, scheme: :bearer, description: "Token from POST /session" }
        },
        schemas: {
          error: {
            type: :object,
            properties: { error: { type: :string } },
            required: %w[error]
          },
          validation_errors: {
            type: :object,
            properties: {
              errors: {
                type: :object,
                additionalProperties: { type: :array, items: { type: :string } },
                example: { amount: [ "exceeds the source wallet balance" ] }
              }
            },
            required: %w[errors]
          },
          amount_request: {
            type: :object,
            properties: { amount: { type: :string, example: "10.50", description: "A decimal string, never a JSON number" } },
            required: %w[amount]
          },
          amount: {
            type: :string,
            pattern: '^-?\d+\.\d{2}$',
            description: "Exact decimal amount with two places, sent as a string, never a JSON number",
            example: "105.15"
          },
          pagination: {
            type: :object,
            properties: {
              page: { type: :integer, example: 1 },
              per_page: { type: :integer, example: 25 },
              next_page: { type: :integer, nullable: true, example: 2 }
            },
            required: %w[page per_page next_page]
          },
          transaction: {
            type: :object,
            properties: {
              id: { type: :string, format: :uuid },
              type: { type: :string, enum: %w[credit debit transfer] },
              amount: { "$ref" => "#/components/schemas/amount" },
              source_wallet_id: { type: :string, format: :uuid, nullable: true },
              target_wallet_id: { type: :string, format: :uuid, nullable: true },
              created_at: { type: :string, format: "date-time" }
            },
            required: %w[id type amount source_wallet_id target_wallet_id created_at]
          },
          wallet_summary: {
            type: :object,
            properties: {
              id: { type: :string, format: :uuid },
              owner_type: { type: :string, enum: %w[User Team Stock] },
              owner_name: { type: :string }
            },
            required: %w[id owner_type owner_name]
          },
          wallet: {
            type: :object,
            properties: {
              id: { type: :string, format: :uuid },
              owner_type: { type: :string, enum: %w[User Team Stock] },
              owner_name: { type: :string },
              balance: { "$ref" => "#/components/schemas/amount" }
            },
            required: %w[id owner_type owner_name balance]
          }
        }
      }
    }
  }

  config.openapi_format = :yaml
end
