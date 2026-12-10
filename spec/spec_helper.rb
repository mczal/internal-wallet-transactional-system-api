# Loaded for every spec via `.rspec`, so keep it free of Rails and other
# heavyweight requires. Rails-dependent setup belongs in rails_helper.rb.
# See https://rubydoc.info/gems/rspec-core/RSpec/Core/Configuration
RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups

  # Random order surfaces hidden dependencies between examples. Reproduce a
  # failing order with `--seed <n>`, using the seed printed after the run.
  config.order = :random
  Kernel.srand config.seed
end
