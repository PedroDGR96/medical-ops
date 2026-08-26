# frozen_string_literal: true

require "rails_helper"

RSpec.describe VitalSign do
  let(:business) { create(:business) }
  let(:patient) { Tenancy.with_business(business) { create(:patient, business: business) } }
  let(:doctor) { Tenancy.with_business(business) { create(:user, :doctor, business: business) } }
  let(:encounter) do
    Tenancy.with_business(business) do
      create(:encounter, business: business, patient: patient, doctor: doctor)
    end
  end

  describe "validations" do
    it "requires measured_at" do
      Tenancy.with_business(business) do
        vital = described_class.new(encounter: encounter, business: business)
        expect(vital).not_to be_valid
        expect(vital.errors[:measured_at]).to be_present
      end
    end

    it "validates blood pressure ranges" do
      Tenancy.with_business(business) do
        vital = described_class.new(encounter: encounter, business: business,
                                   measured_at: Time.current,
                                   blood_pressure_systolic: 301)
        expect(vital).not_to be_valid
      end
    end

    it "validates temperature range" do
      Tenancy.with_business(business) do
        vital = described_class.new(encounter: encounter, business: business,
                                   measured_at: Time.current,
                                   temperature: 50)
        expect(vital).not_to be_valid
      end
    end

    it "validates oxygen saturation range" do
      Tenancy.with_business(business) do
        vital = described_class.new(encounter: encounter, business: business,
                                   measured_at: Time.current,
                                   oxygen_saturation: 101)
        expect(vital).not_to be_valid
      end
    end

    it "allows nil values for optional fields" do
      Tenancy.with_business(business) do
        vital = described_class.create!(encounter: encounter, business: business,
                                       measured_at: Time.current)
        expect(vital).to be_valid
        expect(vital.blood_pressure).to be_nil
      end
    end
  end

  describe "#blood_pressure" do
    it "returns formatted blood pressure" do
      Tenancy.with_business(business) do
        vital = described_class.create!(
          encounter: encounter, business: business,
          measured_at: Time.current,
          blood_pressure_systolic: 120,
          blood_pressure_diastolic: 80
        )
        expect(vital.blood_pressure).to eq("120/80")
      end
    end

    it "returns nil when either value is missing" do
      Tenancy.with_business(business) do
        vital = described_class.create!(
          encounter: encounter, business: business,
          measured_at: Time.current,
          blood_pressure_systolic: 120
        )
        expect(vital.blood_pressure).to be_nil
      end
    end
  end
end
