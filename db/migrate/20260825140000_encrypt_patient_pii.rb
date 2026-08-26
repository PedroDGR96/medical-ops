# frozen_string_literal: true

# LGPD: Encrypt existing plaintext PII in patients table.
# ActiveRecord::Encryption transparently encrypts on save and decrypts on read.
# This migration touches each row to trigger encryption of existing plaintext data.
#
# See docs/lgpd-backlog.md for key rotation and backfill procedures.

class EncryptPatientPii < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    # Touch each patient to trigger AR::Encryption on existing plaintext rows.
    # Must use save! (not update_column) to go through Active Record encryption.
    Patient.unscoped.find_each do |patient|
      patient.save!(validate: false, touch: false)
    end
  end

  def down
    raise ActiveRecord::IrversibleMigration, "Cannot decrypt LGPD-encrypted patient data"
  end
end
