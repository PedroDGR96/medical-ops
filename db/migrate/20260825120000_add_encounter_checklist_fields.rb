require Rails.root.join("lib/tenancy/tenant_rls")

# Adds structured checklist fields to encounters for clinical intake verification.
# Based on Brazilian ANVISA protocols and international patient intake best practices.
class AddEncounterChecklistFields < ActiveRecord::Migration[8.1]
  def change
    change_table :encounters do |t|
      t.integer :pain_scale, limit: 2
      t.boolean :allergies_confirmed, default: false, null: false
      t.boolean :medications_reviewed, default: false, null: false
      t.boolean :vital_signs_recorded, default: false, null: false
      t.boolean :consent_given, default: false, null: false
      t.string :symptoms_onset
    end

    add_check_constraint :encounters,
                         "pain_scale IS NULL OR (pain_scale >= 0 AND pain_scale <= 10)",
                         name: "encounters_pain_scale_range"
  end
end
