# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Patients", type: :request do
  let(:business) { create(:business) }

  def valid_params
    {
      patient: {
        full_name: "Maria da Silva",
        cpf: "52998224725",
        birth_date: "1990-05-10",
        phone: "11987651234",
        email: "maria@example.test"
      }
    }
  end

  it "requires sign-in" do
    get patients_path
    expect(response).to redirect_to(new_user_session_path)
  end

  describe "GET /patients" do
    it "renders the index in Portuguese" do
      owner = Tenancy.with_business(business) { create(:user, :owner, business: business) }
      login_as owner, scope: :user

      get patients_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Pacientes")
    end

    it "filters by name search" do
      Tenancy.with_business(business) { create(:patient, business: business, full_name: "Ana Ribeiro") }
      Tenancy.with_business(business) { create(:patient, business: business, full_name: "Bruno Costa") }
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      get patients_path, params: { q: "Ana" }

      expect(response.body).to include("Ana Ribeiro")
      expect(response.body).not_to include("Bruno Costa")
    end

    it "hides discarded patients" do
      Tenancy.with_business(business) { create(:patient, :discarded, business: business, full_name: "Arquivado Silva") }
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      get patients_path

      expect(response.body).to include("Nenhum paciente")
    end
  end

  describe "GET /patients/new" do
    it "renders the registration form" do
      owner = Tenancy.with_business(business) { create(:user, :owner, business: business) }
      login_as owner, scope: :user

      get new_patient_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Novo paciente")
    end
  end

  describe "POST /patients" do
    it "lets the front desk register a patient and writes the audit trail" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      expect do
        post patients_path, params: valid_params
      end.to change { Tenancy.with_business(business) { Patient.count } }.by(1)

      expect(response).to redirect_to(patient_path(Tenancy.with_business(business) { Patient.last }))
      follow_redirect!
      expect(response.body).to include("Paciente Maria da Silva cadastrado.")
      Tenancy.with_business(business) { expect(AuditLog.last.action).to eq("patient_created") }
    end

    it "rejects doctors at the policy layer" do
      doctor = Tenancy.with_business(business) { create(:user, :doctor, business: business) }
      login_as doctor, scope: :user

      post patients_path, params: valid_params

      expect(response).to have_http_status(:forbidden)
      Tenancy.with_business(business) { expect(Patient.count).to eq(0) }
    end

    it "rerenders the form when validation fails" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      post patients_path, params: valid_params.merge(patient: valid_params[:patient].merge(full_name: ""))

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "GET /patients/:id" do
    it "shows the patient with recent appointments" do
      owner = Tenancy.with_business(business) { create(:user, :owner, business: business) }
      doctor_user = Tenancy.with_business(business) { create(:user, :doctor, business: business) }
      patient_record = Tenancy.with_business(business) { create(:patient, business: business, full_name: "Carlos Prado") }
      Tenancy.with_business(business) do
        create(:appointment, business: business, patient: patient_record, doctor: doctor_user)
      end
      login_as owner, scope: :user

      get patient_path(patient_record)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Carlos Prado")
      expect(response.body).to include("Consultas recentes")
    end

    it "404s another business's patient" do
      other_business = create(:business)
      foreign = Tenancy.with_business(other_business) { create(:patient, business: other_business) }
      owner = Tenancy.with_business(business) { create(:user, :owner, business: business) }
      login_as owner, scope: :user

      get patient_path(foreign)

      expect(response).to have_http_status(:not_found)
    end

    it "404s a discarded patient" do
      owner = Tenancy.with_business(business) { create(:user, :owner, business: business) }
      ghost = Tenancy.with_business(business) { create(:patient, :discarded, business: business) }
      login_as owner, scope: :user

      get patient_path(ghost)

      expect(response).to have_http_status(:not_found)
    end
  end
end
