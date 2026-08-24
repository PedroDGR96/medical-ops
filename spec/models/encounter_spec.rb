# frozen_string_literal: true

require "rails_helper"

RSpec.describe Encounter do
  let(:business) { create(:business) }
  let(:patient) { Tenancy.with_business(business) { create(:patient, business: business) } }
  let(:doctor) { Tenancy.with_business(business) { create(:user, :doctor, business: business) } }

  it "records a walk-in encounter without an appointment" do
    encounter = Tenancy.with_business(business) do
      described_class.create!(business: business, patient: patient, doctor: doctor,
                              occurred_at: Time.current, diagnosis: "Gripe comum")
    end

    expect(encounter).to be_persisted
    expect(encounter.appointment_id).to be_nil
  end

  it "links to an appointment from the same business" do
    appointment = Tenancy.with_business(business) { create(:appointment, business: business, patient: patient, doctor: doctor) }
    encounter = Tenancy.with_business(business) do
      described_class.create!(business: business, patient: patient, doctor: doctor,
                              occurred_at: Time.current, appointment: appointment)
    end

    expect(encounter.appointment_id).to eq(appointment.id)
  end

  it "requires occurred_at" do
    Tenancy.with_business(business) do
      encounter = described_class.new(patient: patient, doctor: doctor)
      expect(encounter).not_to be_valid
    end
  end

  it "rejects cross-tenant parents" do
    other_business = create(:business)
    foreign_doctor = Tenancy.with_business(other_business) { create(:user, :doctor, business: other_business) }
    Tenancy.with_business(business) do
      encounter = described_class.new(business: business, patient: patient, doctor: foreign_doctor,
                                      occurred_at: Time.current)
      expect(encounter).not_to be_valid
    end
  end
end
