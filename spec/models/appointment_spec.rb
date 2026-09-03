# frozen_string_literal: true

require "rails_helper"

RSpec.describe Appointment do
  context "with business" do
    let(:business) { create(:business) }
    let(:patient) { Tenancy.with_business(business) { create(:patient, business: business) } }
    let(:doctor) { Tenancy.with_business(business) { create(:user, :doctor, business: business) } }

    describe "validations" do
      describe "required fields" do
        it "requires starts_at, a patient and a doctor" do
          Tenancy.with_business(business) do
            appointment = described_class.new
            expect(appointment).not_to be_valid
            expect(appointment.errors[:starts_at]).to be_present
          end
        end
      end

      describe "rejects non-positive durations" do
        it "duration must be positive" do
          Tenancy.with_business(business) do
            appointment = build(:appointment, business: business, patient: patient, doctor: doctor, duration_minutes: 0)
            expect(appointment).not_to be_valid
          end
        end
      end

      describe "rejects a doctor without the doctor role" do
        it "doctor must have the doctor role" do
          receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
          Tenancy.with_business(business) do
            appointment = build(:appointment, business: business, patient: patient, doctor: receptionist)
            expect(appointment).not_to be_valid
            expect(appointment.errors[:doctor]).to be_present
          end
        end
      end

      describe "refuses a patient from another business" do
        it "patient must belong to the same business" do
          other_patient = Tenancy.with_business(create(:business)) { create(:patient) }
          Tenancy.with_business(business) do
            appointment = build(:appointment, business: business, patient: other_patient, doctor: doctor)
            expect(appointment).not_to be_valid
          end
        end
      end
    end

    describe "status transitions" do
      %w[confirmed completed cancelled no_show].each do |status|
        it "allows scheduled to #{status}" do
          appointment = Tenancy.with_business(business) { create(:appointment, business: business) }
          Tenancy.with_business(business) { appointment.update!(status: status) }
          expect(appointment.status).to eq(status)
        end
      end

      it "blocks reopening a completed appointment" do
        appointment = Tenancy.with_business(business) { create(:appointment, :completed, business: business) }
        Tenancy.with_business(business) do
          appointment.status = "scheduled"
          expect(appointment).not_to be_valid
          expect(appointment.errors[:status]).to be_present
        end
      end

      it "keeps terminal statuses terminal" do
        appointment = Tenancy.with_business(business) { create(:appointment, :confirmed, business: business) }
        Tenancy.with_business(business) { appointment.update!(status: "no_show") }
        Tenancy.with_business(business) do
          appointment.status = "confirmed"
          expect(appointment).not_to be_valid
        end
      end
    end

    describe ".on_date" do
      it "returns only that day's appointments in start order" do
        morning = Time.zone.local(2026, 9, 1, 8)
        evening = Time.zone.local(2026, 9, 1, 18)
        first = Tenancy.with_business(business) do
          create(:appointment, business: business, starts_at: evening)
        end
        second = Tenancy.with_business(business) do
          create(:appointment, business: business, starts_at: morning)
        end
        Tenancy.with_business(business) do
          create(:appointment, business: business, starts_at: Time.zone.local(2026, 9, 2, 8))
        end

        result = Tenancy.with_business(business) { described_class.on_date(Date.new(2026, 9, 1)).to_a }
        expect(result).to eq([ second, first ])
      end
    end

    describe "#end_time" do
      it "adds the duration to starts_at" do
        appointment = Tenancy.with_business(business) do
          build(:appointment, business: business, starts_at: Time.zone.local(2026, 9, 1, 9), duration_minutes: 45)
        end

        expect(appointment.end_time).to eq(Time.zone.local(2026, 9, 1, 9, 45))
      end
    end
  end

  context "minimal valid block" do
  end
end
