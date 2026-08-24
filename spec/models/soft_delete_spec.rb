# frozen_string_literal: true

require "rails_helper"

RSpec.describe SoftDelete do
  let(:business) { create(:business) }

  it "hides discarded records from the default scope" do
    business.discard!

    expect(Business.find_by(id: business.id)).to be_nil
    expect(Business.with_discarded.find(business.id)).to be_present
  end

  it "reports and reverses discard state" do
    expect(business.discarded?).to be(false)

    business.discard!
    expect(business.reload.discarded?).to be(true)

    business.restore!
    expect(business.reload.discarded?).to be(false)
    expect(Business.find_by(id: business.id)).to be_present
  end
end
