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

  describe "checklist fields" do
    it "validates pain_scale range" do
      Tenancy.with_business(business) do
        encounter = described_class.new(business: business, patient: patient, doctor: doctor,
                                        occurred_at: Time.current, pain_scale: 11)
        expect(encounter).not_to be_valid
        expect(encounter.errors[:pain_scale]).to be_present
      end
    end

    it "allows nil pain_scale" do
      Tenancy.with_business(business) do
        encounter = described_class.create!(business: business, patient: patient, doctor: doctor,
                                           occurred_at: Time.current, pain_scale: nil)
        expect(encounter).to be_valid
      end
    end

    it "tracks intake completion" do
      Tenancy.with_business(business) do
        encounter = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current,
          allergies_confirmed: true, medications_reviewed: true,
          consent_given: true
        )
        encounter.vital_signs.create!(
          business: business, measured_at: Time.current,
          heart_rate: 72, temperature: 36.5
        )
        expect(encounter).to be_intake_complete
        expect(encounter.intake_completion_percentage).to eq(100.0)
      end
    end

    it "calculates partial intake completion" do
      Tenancy.with_business(business) do
        encounter = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current,
          allergies_confirmed: true, medications_reviewed: true,
          consent_given: false
        )
        expect(encounter).not_to be_intake_complete
        expect(encounter.intake_completion_percentage).to eq(50.0)
      end
    end

    it "scopes intake_complete to fully checked encounters" do
      Tenancy.with_business(business) do
        complete = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current,
          allergies_confirmed: true, medications_reviewed: true,
          consent_given: true
        )
        complete.vital_signs.create!(business: business, measured_at: Time.current, heart_rate: 72)
        incomplete = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current,
          allergies_confirmed: true, medications_reviewed: false,
          consent_given: false
        )

        expect(described_class.intake_complete.pluck(:id)).to include(complete.id)
        expect(described_class.intake_complete.pluck(:id)).not_to include(incomplete.id)
      end
    end

    it "scopes intake_pending to partially checked encounters" do
      Tenancy.with_business(business) do
        complete = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current,
          allergies_confirmed: true, medications_reviewed: true,
          consent_given: true
        )
        complete.vital_signs.create!(business: business, measured_at: Time.current, heart_rate: 72)
        incomplete = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current,
          allergies_confirmed: true, medications_reviewed: true,
          consent_given: true
        )

        expect(described_class.intake_pending.pluck(:id)).to include(incomplete.id)
        expect(described_class.intake_pending.pluck(:id)).not_to include(complete.id)
      end
    end
  end

  describe "discharge fields" do
    it "validates discharge_type inclusion" do
      Tenancy.with_business(business) do
        encounter = described_class.new(business: business, patient: patient, doctor: doctor,
                                        occurred_at: Time.current, discharge_type: "invalid")
        expect(encounter).not_to be_valid
        expect(encounter.errors[:discharge_type]).to be_present
      end
    end

    it "allows valid discharge_type" do
      Tenancy.with_business(business) do
        encounter = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current, discharge_type: "alta_melhorado"
        )
        expect(encounter).to be_valid
      end
    end

    it "allows nil discharge_type" do
      Tenancy.with_business(business) do
        encounter = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current, discharge_type: nil
        )
        expect(encounter).to be_valid
      end
    end

    it "tracks discharge completion" do
      Tenancy.with_business(business) do
        encounter = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current,
          discharge_diagnosis: "Pneumonia",
          discharge_medications: "Amoxicilina 500mg 8/8h por 7 dias",
          discharge_instructions: "Repouso por 5 dias, retornar se piorar",
          discharge_type: "alta_melhorado",
          discharge_signed_at: Time.current
        )
        expect(encounter).to be_discharge_complete
        expect(encounter.discharge_completion_percentage).to eq(100.0)
        expect(encounter).to be_discharged
      end
    end

    it "calculates partial discharge completion" do
      Tenancy.with_business(business) do
        encounter = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current,
          discharge_diagnosis: "Pneumonia",
          discharge_medications: "Amoxicilina",
          discharge_type: "alta_melhorado"
        )
        expect(encounter).not_to be_discharge_complete
        expect(encounter.discharge_completion_percentage).to eq(60.0)
      end
    end

    it "returns not discharged when no signed_at" do
      Tenancy.with_business(business) do
        encounter = described_class.create!(
          business: business, patient: patient, doctor: doctor,
          occurred_at: Time.current
        )
        expect(encounter).not_to be_discharged
      end
    end
  end
end
