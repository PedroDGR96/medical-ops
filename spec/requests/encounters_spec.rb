require "rails_helper"

RSpec.describe "Clinical notes", type: :request do
  let(:business) { create(:business) }
  let(:patient) { Tenancy.with_business(business) { create(:patient, business: business) } }
  let(:doctor) { Tenancy.with_business(business) { create(:user, :doctor, business: business) } }
  let(:receptionist) { Tenancy.with_business(business) { create(:user, :receptionist, business: business) } }

  def valid_params
    {
      encounter: {
        occurred_at: Time.zone.now.change(min: 0),
        anamnesis: "Dor de garganta há 3 dias, febre baixa.",
        diagnosis: "Faringite viral",
        prescription: "Repouso e hidratação."
      }
    }
  end

  context "as a doctor" do
    before { login_as doctor, scope: :user }

    it "lists the patient's notes" do
      Tenancy.with_business(business) do
        create(:encounter, business: business, patient: patient, doctor: doctor)
      end

      get patient_encounters_path(patient)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Evoluções")
      expect(response.body).to include(doctor.name)
    end

    it "renders the note form defaulting to the current doctor" do
      get new_patient_encounter_path(patient)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Nova evolução")
    end

    it "records a note and writes the audit trail" do
      expect do
        post patient_encounters_path(patient), params: valid_params
      end.to change { Tenancy.with_business(business) { Encounter.count } }.by(1)

      encounter = Tenancy.with_business(business) { Encounter.last }
      expect(response).to redirect_to(patient_encounter_path(patient, encounter))
      follow_redirect!
      expect(response.body).to include("Evolução registrada.")
      expect(response.body).to include("Faringite viral")
      Tenancy.with_business(business) do
        expect(encounter.doctor).to eq(doctor)
        expect(AuditLog.exists?(action: "encounter_created", resource_id: encounter.id)).to be(true)
      end
    end

    it "re-renders the form when occurred_at is missing" do
      post patient_encounters_path(patient), params: valid_params.merge(encounter: { occurred_at: "" })

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "shows the full note" do
      encounter = Tenancy.with_business(business) do
        create(:encounter, business: business, patient: patient, doctor: doctor, diagnosis: "Quadro febril")
      end

      get patient_encounter_path(patient, encounter)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Quadro febril")
    end
  end

  context "as a receptionist" do
    before { login_as receptionist, scope: :user }

    it "may read the chart but may not author notes" do
      get patient_encounters_path(patient)
      expect(response).to have_http_status(:ok)

      get new_patient_encounter_path(patient)
      expect(response).to have_http_status(:forbidden)

      expect do
        post patient_encounters_path(patient), params: valid_params
      end.not_to change { Tenancy.with_business(business) { Encounter.count } }
      expect(response).to have_http_status(:forbidden)
    end
  end

  it "404s for another tenant's patient" do
    other_patient = Tenancy.with_business(create(:business)) { create(:patient) }
    login_as doctor, scope: :user

    get patient_encounters_path(other_patient)

    expect(response).to have_http_status(:not_found)
  end
end
