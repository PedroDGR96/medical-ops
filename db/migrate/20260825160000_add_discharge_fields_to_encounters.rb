# frozen_string_literal: true

class AddDischargeFieldsToEncounters < ActiveRecord::Migration[8.1]
  def change
    change_table :encounters do |t|
      t.text :discharge_diagnosis
      t.text :discharge_medications
      t.text :discharge_instructions
      t.date :follow_up_date
      t.string :discharge_type # alta_melhorado/alta_condicionada/alta_pedido/transferencia/obito
      t.datetime :discharge_signed_at
      t.uuid :discharge_signed_by_id
    end
  end
end
