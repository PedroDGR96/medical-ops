# frozen_string_literal: true

require "rails_helper"

RSpec.describe EncounterPolicy do
  let(:business) { create(:business) }
  let(:patient) { Tenancy.with_business(business) { create(:patient, business: business) } }
  let(:doctor_user) { Tenancy.with_business(business) { create(:user, :doctor, business: business) } }
  let(:record) do
    Tenancy.with_business(business) do
      create(:encounter, business: business, patient: patient, doctor: doctor_user)
    end
  end

  {
    "index?" => %w[owner admin receptionist doctor],
    "show?" => %w[owner admin receptionist doctor],
    "new?" => %w[owner admin doctor],
    "create?" => %w[owner admin doctor]
  }.each do |action, allowed_roles|
    it "#{action}: #{allowed_roles.join(', ')} (receptionists never author clinical notes)" do
      %w[owner admin receptionist doctor].each do |role|
        user = Tenancy.with_business(business) { create(:user, role, business: business) }
        policy = described_class.new(user, record)
        expect(policy.public_send(action)).to be(allowed_roles.include?(role)),
                                               "#{role} #{action} expected #{allowed_roles.include?(role)}"
      end
    end
  end
end
