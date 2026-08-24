# frozen_string_literal: true

require "rails_helper"

RSpec.describe PatientPolicy do
  let(:business) { create(:business) }
  let(:record) { Tenancy.with_business(business) { create(:patient, business: business) } }

  {
    "index?" => %w[owner admin receptionist doctor],
    "show?" => %w[owner admin receptionist doctor],
    "new?" => %w[owner admin receptionist],
    "create?" => %w[owner admin receptionist]
  }.each do |action, allowed_roles|
    it "#{action}: #{allowed_roles.join(', ')}" do
      %w[owner admin receptionist doctor].each do |role|
        user = Tenancy.with_business(business) { create(:user, role, business: business) }
        policy = described_class.new(user, record)
        expect(policy.public_send(action)).to be(allowed_roles.include?(role)),
                                               "#{role} #{action} expected #{allowed_roles.include?(role)}"
      end
    end
  end
end

RSpec.describe AppointmentPolicy do
  let(:business) { create(:business) }
  let(:record) { Tenancy.with_business(business) { create(:appointment, business: business) } }

  {
    "index?" => %w[owner admin receptionist doctor],
    "show?" => %w[owner admin receptionist doctor],
    "new?" => %w[owner admin receptionist],
    "create?" => %w[owner admin receptionist],
    "edit?" => %w[owner admin receptionist],
    "update?" => %w[owner admin receptionist]
  }.each do |action, allowed_roles|
    it "#{action}: #{allowed_roles.join(', ')} (doctors consult, the desk schedules)" do
      %w[owner admin receptionist doctor].each do |role|
        user = Tenancy.with_business(business) { create(:user, role, business: business) }
        policy = described_class.new(user, record)
        expect(policy.public_send(action)).to be(allowed_roles.include?(role)),
                                               "#{role} #{action} expected #{allowed_roles.include?(role)}"
      end
    end
  end
end
