# frozen_string_literal: true

require "rails_helper"

RSpec.describe Patient do
  let(:business) { create(:business) }

  describe "validations" do
    it "requires a full name" do
      Tenancy.with_business(business) do
        patient = described_class.new
        expect(patient).not_to be_valid
        expect(patient.errors[:full_name]).to be_present
      end
    end

    it "accepts a blank CPF" do
      Tenancy.with_business(business) do
        patient = create(:patient, :without_cpf, business: business)
        expect(patient).to be_valid
      end
    end

    it "rejects malformed CPFs" do
      Tenancy.with_business(business) do
        patient = build(:patient, business: business, cpf: "123abc45678")
        expect(patient).not_to be_valid
      end
    end

    it "normalizes formatted CPF input before validation" do
      Tenancy.with_business(business) do
        patient = build(:patient, business: business, cpf: "111.222.333-44")
        expect(patient).to be_valid
        expect(patient.cpf).to eq("11122233344")
      end
    end

    it "renders the CPF formatted for the chart" do
      Tenancy.with_business(business) do
        patient = build(:patient, business: business, cpf: "11122233344")
        expect(patient.formatted_cpf).to eq("111.222.333-44")
        expect(build(:patient, :without_cpf, business: business).formatted_cpf).to be_nil
      end
    end

    it "rejects duplicate CPFs within the same business" do
      Tenancy.with_business(business) do
        create(:patient, business: business, cpf: "11122233344")
        dup = build(:patient, business: business, cpf: "11122233344")
        expect(dup).not_to be_valid
      end
    end

    it "allows the same CPF in another business" do
      Tenancy.with_business(business) { create(:patient, business: business, cpf: "11122233344") }
      other_business = create(:business)
      Tenancy.with_business(other_business) do
        foreign = build(:patient, business: other_business, cpf: "11122233344")
        expect(foreign).to be_valid
      end
    end

    it "rejects malformed emails" do
      Tenancy.with_business(business) do
        patient = build(:patient, business: business, email: "nope@")
        expect(patient).not_to be_valid
      end
    end
  end

  describe "#age" do
    it "is nil without a birth date" do
      patient = Tenancy.with_business(business) { create(:patient, business: business, birth_date: nil) }
      expect(patient.age).to be_nil
    end

    it "counts full years since birth" do
      born = (Date.current - 30.years) + 1.day
      patient = Tenancy.with_business(business) { create(:patient, business: business, birth_date: born) }
      expect(patient.age).to eq(29)
    end
  end

  describe "soft delete" do
    it "hides discarded patients from the default scope until restored" do
      patient = Tenancy.with_business(business) { create(:patient, business: business) }

      Tenancy.with_business(business) { patient.discard! }

      Tenancy.with_business(business) do
        expect(described_class.count).to eq(0)
        expect(described_class.with_discarded.find(patient.id)).to eq(patient)
        patient.restore!
        expect(described_class.count).to eq(1)
      end
    end
  end
end
