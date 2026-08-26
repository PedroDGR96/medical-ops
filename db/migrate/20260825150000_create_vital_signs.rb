# frozen_string_literal: true

require Rails.root.join("lib/tenancy/tenant_rls")

class CreateVitalSigns < ActiveRecord::Migration[8.1]
  def change
    create_table :vital_signs, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :business, null: false, type: :uuid, foreign_key: true
      t.references :encounter, null: false, type: :uuid, foreign_key: true
      t.datetime :measured_at, null: false
      t.integer :blood_pressure_systolic
      t.integer :blood_pressure_diastolic
      t.integer :heart_rate
      t.decimal :temperature, precision: 4, scale: 1
      t.decimal :weight, precision: 5, scale: 1
      t.decimal :height, precision: 5, scale: 1
      t.integer :oxygen_saturation
      t.timestamps
    end

    add_index :vital_signs, %i[business_id encounter_id measured_at]
    Tenancy::TenantRls.install!(self, :vital_signs)
  end
end
