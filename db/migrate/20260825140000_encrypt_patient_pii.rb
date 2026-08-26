# frozen_string_literal: true

# LGPD: Encrypt existing plaintext PII in patients table.
# ActiveRecord::Encryption transparently encrypts on save and decrypts on read.
# This migration touches each row to trigger encryption of existing plaintext data.
#
# See docs/lgpd-backlog.md for key rotation and backfill procedures.

class EncryptPatientPii < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    # Need to set RLS GUC before querying tenant tables.
    Business.find_each do |business|
      Tenancy.with_business(business) do
        Patient.where(business: business).find_each do |patient|
          patient.save!(validate: false, touch: false)
        end
      end
    end
  end

  def down
    raise ActiveRecord::IrversibleMigration, "Cannot decrypt LGPD-encrypted patient data"
  end
end
