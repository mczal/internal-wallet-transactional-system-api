# Each endpoint is a document listed in Swagger UI's selector. Paths are the
# URLs Rswag::Api serves for the files under openapi_root.
Rswag::Ui.configure do |config|
  config.openapi_endpoint "/api-docs/v1/swagger.yaml", "API V1 Docs"
end
