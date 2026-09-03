require "rails_helper"

RSpec.describe "Privacy Policy", type: :request do
  describe "GET /privacy" do
    it "renders the privacy policy" do
      get "/privacy"
      expect(response).to have_http_status(:ok)
    end

    it "shows the business name when a business is set" do
      business = create(:business)
      user = Tenancy.with_business(business) { create(:user, :owner, business: business) }
      login_as user, scope: :user
      get "/privacy"
      expect(response.body).to include(business.name)
    end
  end
end
