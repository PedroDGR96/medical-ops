require Rails.root.join("lib/tenancy/tenant_rls")

# Clinic vertical M2: patients, agenda and clinical encounters.
class CreateClinicVertical < ActiveRecord::Migration[8.1]
  def up
    create_table :patients, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :business, null: false, type: :uuid, foreign_key: true
      t.string :full_name, null: false
      t.string :cpf
      t.date :birth_date
      t.string :phone
      t.string :email
      t.text :notes
      t.datetime :discarded_at
      t.timestamps
    end

    add_index :patients, %i[business_id full_name]
    # CPF identity is per business; uniqueness only applies to live records so
    # a discarded patient's document never blocks a re-registration.
    add_index :patients, %i[business_id cpf], unique: true,
              where: "discarded_at IS NULL", name: "index_patients_on_business_and_cpf_live"

    Tenancy::TenantRls.install!(self, :patients)

    create_table :appointments, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :business, null: false, type: :uuid, foreign_key: true
      t.references :patient, null: false, type: :uuid, foreign_key: true
      t.references :doctor, null: false, type: :uuid, foreign_key: { to_table: :users }
      t.datetime :starts_at, null: false
      t.integer :duration_minutes, null: false, default: 30
      t.string :status, null: false, default: "scheduled"
      t.string :reason
      t.text :notes
      t.datetime :cancelled_at
      t.datetime :discarded_at
      t.timestamps
    end

    add_check_constraint :appointments,
                         "status::text = ANY (ARRAY['scheduled'::character varying::text, 'confirmed'::character varying::text, 'completed'::character varying::text, 'cancelled'::character varying::text, 'no_show'::character varying::text])",
                         name: "appointments_status_is_valid"
    add_check_constraint :appointments, "duration_minutes > 0",
                         name: "appointments_duration_is_positive"
    add_index :appointments, %i[business_id starts_at]
    add_index :appointments, %i[doctor_id starts_at],
              name: "index_appointments_on_doctor_and_starts_at"

    Tenancy::TenantRls.install!(self, :appointments)

    create_table :encounters, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :business, null: false, type: :uuid, foreign_key: true
      t.references :patient, null: false, type: :uuid, foreign_key: true
      t.references :doctor, null: false, type: :uuid, foreign_key: { to_table: :users }
      t.references :appointment, type: :uuid, foreign_key: true
      t.datetime :occurred_at, null: false
      t.text :anamnesis
      t.text :diagnosis
      t.text :prescription
      t.timestamps
    end

    add_index :encounters, %i[business_id occurred_at]
    add_index :encounters, %i[patient_id occurred_at]

    Tenancy::TenantRls.install!(self, :encounters)
  end

  def down
    drop_table :encounters
    drop_table :appointments
    drop_table :patients
  end
end
