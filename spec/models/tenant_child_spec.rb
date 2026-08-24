# frozen_string_literal: true

require "rails_helper"

RSpec.describe TenantChild do
  let(:business) { create(:business) }
  let(:other_business) { create(:business) }
  let(:user) { Tenancy.with_business(business) { create(:user, :owner, business: business) } }
  let(:outsider) { Tenancy.with_business(other_business) { create(:user, :owner, business: other_business) } }

  it "accepts a parent from the same business" do
    token = Token.issue!(user: user, scope: "reader", name: "same-business").first
    expect(token).to be_valid
  end

  it "rejects attaching a parent from another business" do
    token = Token.issue!(user: user, scope: "reader", name: "cross-business").first
    token.user = outsider

    expect(token).not_to be_valid
    expect(token.errors[:user]).to be_present
  end
end
