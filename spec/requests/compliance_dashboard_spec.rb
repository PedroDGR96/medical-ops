require "rails_helper"

RSpec.describe "Compliance Dashboard", type: :request do
  let(:business) { create(:business) }
  let(:owner) { Tenancy.with_business(business) { create(:user, :owner, business: business) } }
  let(:cashier) { Tenancy.with_business(business) { create(:user, :receptionist, business: business) } }

  describe "GET /compliance" do
    it "allows the owner to view the compliance dashboard" do
      Tenancy.with_business(business) do
        login_as owner, scope: :user
        get "/compliance"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Conformidade LGPD")
      end
    end

    it "forbids cashier from viewing the compliance dashboard" do
      Tenancy.with_business(business) do
        login_as cashier, scope: :user
        get "/compliance"
        expect(response).to have_http_status(:forbidden)
      end
    end

    it "displays consent stats" do
      Tenancy.with_business(business) do
        create(:consent_record, business: business)
        create(:consent_record, :withdrawn, business: business)

        login_as owner, scope: :user
        get "/compliance"

        expect(response.body).to include("Consentimentos")
      end
    end

    it "displays DSAR stats" do
      Tenancy.with_business(business) do
        create(:data_subject_request, business: business)

        login_as owner, scope: :user
        get "/compliance"

        expect(response.body).to include("Solicitações")
      end
    end

    it "displays incident stats" do
      Tenancy.with_business(business) do
        create(:privacy_incident, business: business)

        login_as owner, scope: :user
        get "/compliance"

        expect(response.body).to include("Incidentes")
      end
    end

    it "exercises every stat branch once so the controller stays fully covered" do
      Tenancy.with_business(business) do
        create(:consent_record, business: business)
        create(:consent_record, :withdrawn, business: business)
        create(:data_subject_request, :overdue, business: business)
        create(:data_subject_request, :due_soon, business: business)
        create(:data_subject_request, :completed, business: business)
        create(:privacy_incident, :critical, business: business)
        create(:privacy_incident, :anpd_overdue, business: business)

        login_as owner, scope: :user
        get "/compliance"

        expect(response).to have_http_status(:ok)
      end
    end
  end
end
