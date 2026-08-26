# frozen_string_literal: true

# LGPD: ActiveRecord::Encryption key configuration.
# Keys MUST come from credentials or environment — never hardcoded.
# See docs/lgpd-backlog.md for rotation procedures.

key_base = ENV.fetch("ACTIVE_RECORD_ENCRYPTION_KEY_BASE") do
  Rails.application.secret_key_base or
    raise "ACTIVE_RECORD_ENCRYPTION_KEY_BASE not set and secret_key_base unavailable"
end

ActiveRecord::Encryption.configure(
  primary_key: ActiveSupport::KeyGenerator.new(key_base).generate_key("primary", 32),
  deterministic_key: ActiveSupport::KeyGenerator.new(key_base).generate_key("deterministic", 32),
  key_derivation_salt: ActiveSupport::KeyGenerator.new(key_base).generate_key("salt", 32)
)
