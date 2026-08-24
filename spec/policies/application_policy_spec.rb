# frozen_string_literal: true

require "rails_helper"

RSpec.describe ApplicationPolicy do
  let(:business) { create(:business) }
  let(:record) { OpenStruct.new }

  def policy_for(role)
    user = Tenancy.with_business(business) { create(:user, role, business: business) }
    described_class.new(user, record)
  end

  %w[owner admin receptionist doctor].each do |role|
    it "exposes the #{role} predicate" do
      policy = policy_for(role)
      expect(policy.send(:"#{role}?")).to be(true)
      other = %w[owner admin receptionist doctor].reject { |r| r == role }
      expect(other.any? { |r| policy.send(:"#{r}?") }).to be(false)
    end
  end

  it "treats every valid role as staff" do
    %w[owner admin receptionist doctor].each do |role|
      expect(policy_for(role).send(:staff?)).to be(true)
    end
  end

  it "keeps the record accessible" do
    policy = policy_for(:owner)
    expect(policy.record).to eq(record)
    expect(policy.user.role).to eq("owner")
  end
end
