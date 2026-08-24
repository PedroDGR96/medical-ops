require "rails_helper"

RSpec.describe "Home dashboard", type: :request do
  let(:business) { create(:business) }

  def staff(role)
    Tenancy.with_business(business) { create(:user, role, business: business) }
  end

  describe "GET /" do
    it "greets every staff role" do
      [ :owner, :admin, :receptionist, :doctor ].each do |role|
        login_as staff(role), scope: :user
        get "/"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Bem-vindo")
        logout(:user)
      end
    end
  end
end
