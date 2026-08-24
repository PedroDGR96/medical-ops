# frozen_string_literal: true

require "rails_helper"

# Clinic vertical M2: the three new tenant tables must refuse cross-tenant
# reads/writes at the DATABASE level, and the app layer must refuse a spoofed
# business_id before anything reaches the database.
RSpec.describe "Clinic vertical RLS isolation", type: :model do
  let(:business_a) { create(:business) }
  let(:business_b) { create(:business) }

  def doctor_for(business)
    Tenancy.with_business(business) { create(:user, :doctor, business: business) }
  end

  def attributes_for(model, business)
    case model.name
    when "Patient"
      { full_name: "Isolamento #{SecureRandom.hex(2)}" }
    when "Appointment"
      patient = Tenancy.with_business(business) { create(:patient, business: business) }
      { patient: patient, doctor: doctor_for(business), starts_at: 1.day.from_now }
    else
      patient = Tenancy.with_business(business) { create(:patient, business: business) }
      { patient: patient, doctor: doctor_for(business), occurred_at: Time.current }
    end
  end

  [ Patient, Appointment, Encounter ].each do |model|
    describe model.name do
      it "hides other tenants' rows and refuses to touch them" do
        record = Tenancy.with_business(business_a) { model.create!(attributes_for(model, business_a)) }

        Tenancy.with_business(business_b) do
          expect(model.count).to eq(0)
          expect(model.where(id: record.id).update_all(updated_at: Time.current)).to eq(0)
          expect { model.find(record.id) }.to raise_error(ActiveRecord::RecordNotFound)
        end
      end

      it "refuses a spoofed cross-tenant business_id at the model layer" do
        Tenancy.with_business(business_a) do
          record = model.new(attributes_for(model, business_a))
          record.business_id = business_b.id
          expect { record.save! }.to raise_error(ActiveRecord::RecordInvalid)
        end
      end
    end
  end
end
