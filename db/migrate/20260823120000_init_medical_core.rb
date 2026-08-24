require Rails.root.join("lib/tenancy/tenant_rls")

# Squashed lineage init for medical-ops (forked from garage-ops/foodtruck-ops-v2
# core). Recreates the Tier-1 core schema in one migration; the clinic vertical
# evolves in its own migrations on top.
class InitMedicalCore < ActiveRecord::Migration[8.1]
  def up
    enable_extension "pgcrypto"

    create_table :businesses, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :name, null: false
      t.jsonb :settings, null: false, default: {}
      t.string :currency, null: false, default: "BRL"
      t.string :timezone, null: false, default: "America/Sao_Paulo"
      t.boolean :active, null: false, default: true
      t.datetime :discarded_at
      t.timestamps
    end

    # users is the authentication root: NO RLS here — sign-in must resolve a
    # user by email before any tenant is known. Tenant-scoping is enforced at
    # the application layer via BusinessScoped's loud default scope.
    create_table :users, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :business, null: false, type: :uuid, foreign_key: true
      t.string :name, null: false
      t.string :email, null: false
      t.string :role, null: false, default: "owner"
      t.string :encrypted_password, null: false, default: ""
      t.string :reset_password_token
      t.datetime :reset_password_sent_at
      t.integer :sign_in_count, null: false, default: 0
      t.datetime :current_sign_in_at
      t.datetime :last_sign_in_at
      t.string :current_sign_in_ip
      t.string :last_sign_in_ip
      t.integer :failed_attempts, null: false, default: 0
      t.string :unlock_token
      t.datetime :locked_at
      t.boolean :active, null: false, default: true
      t.boolean :force_password_change, null: false, default: false
      t.timestamps
    end

    add_index :users, :email, unique: true
    add_index :users, :reset_password_token, unique: true
    add_index :users, :unlock_token, unique: true
    add_check_constraint :users,
                         "role::text = ANY (ARRAY['owner'::character varying::text, 'admin'::character varying::text, 'receptionist'::character varying::text, 'doctor'::character varying::text])",
                         name: "users_role_is_valid"

    execute "GRANT SELECT, INSERT, UPDATE, DELETE ON businesses TO app"

    create_table :audit_logs, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :business, null: false, type: :uuid, foreign_key: true
      t.string :action, null: false
      t.string :resource, null: false
      t.string :resource_id
      t.uuid :actor_id
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end

    add_index :audit_logs, :action
    add_index :audit_logs, %i[business_id created_at]

    Tenancy::TenantRls.install!(self, :audit_logs)

    create_table :tokens, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :business, null: false, type: :uuid, foreign_key: true
      t.references :user, null: false, type: :uuid, foreign_key: true
      t.string :scope, null: false
      t.string :name, null: false
      t.string :token_digest, null: false
      t.datetime :expires_at
      t.datetime :last_used_at
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :tokens, :token_digest, unique: true
  end

  def down
    drop_table :tokens
    drop_table :audit_logs
    drop_table :users
    drop_table :businesses
  end
end
