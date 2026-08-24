# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Appointments agenda", type: :request do
  let(:business) { create(:business) }
  let(:patient) { Tenancy.with_business(business) { create(:patient, business: business) } }
  let(:doctor_user) { Tenancy.with_business(business) { create(:user, :doctor, business: business) } }

  def valid_params
    {
      appointment: {
        patient_id: patient.id,
        doctor_id: doctor_user.id,
        starts_at: Time.current.next_day.change(hour: 10, min: 0).strftime("%Y-%m-%dT%H:%M"),
        duration_minutes: "30",
        status: "scheduled",
        reason: "Rotina"
      }
    }
  end

  it "requires sign-in" do
    get appointments_path
    expect(response).to redirect_to(new_user_session_path)
  end

  describe "GET /appointments" do
    it "renders the agenda in Portuguese for the front desk" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      get appointments_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Agenda")
      expect(response.body).to include("Nova consulta")
    end

    it "lists the day's appointments with patient and status" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      appointment = Tenancy.with_business(business) do
        create(:appointment, business: business, patient: patient, doctor: doctor_user)
      end
      login_as receptionist, scope: :user

      get appointments_path(date: appointment.starts_at.to_date.iso8601)

      expect(response.body).to include(patient.full_name)
      expect(response.body).to include("Agendada")
    end

    it "shows an empty state on a free day" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      get appointments_path(date: "2030-01-01")

      expect(response.body).to include("Agenda livre")
    end

    it "falls back to today on garbage dates" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      get appointments_path(date: "not-a-date")

      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET /appointments/new" do
    it "renders the booking form pre-filled for tomorrow morning" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      get new_appointment_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Nova consulta")
    end
  end

  describe "POST /appointments" do
    it "lets the front desk book an appointment and writes the audit trail" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      expect do
        post appointments_path, params: valid_params
      end.to change { Tenancy.with_business(business) { Appointment.count } }.by(1)

      expect(response).to redirect_to(appointments_path(date: Date.tomorrow))
      follow_redirect!
      expect(response.body).to include("Consulta marcada.")
      Tenancy.with_business(business) { expect(AuditLog.last.action).to eq("appointment_created") }
    end

    it "rejects doctors at the policy layer" do
      doctor = Tenancy.with_business(business) { create(:user, :doctor, business: business) }
      login_as doctor, scope: :user

      post appointments_path, params: valid_params

      expect(response).to have_http_status(:forbidden)
      Tenancy.with_business(business) { expect(Appointment.count).to eq(0) }
    end

    it "rerenders the form when validation fails" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      login_as receptionist, scope: :user

      post appointments_path, params: valid_params.merge(appointment: valid_params[:appointment].merge(doctor_id: ""))

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH /appointments/:id" do
    it "updates through the desk" do
      receptionist = Tenancy.with_business(business) { create(:user, :receptionist, business: business) }
      appointment = Tenancy.with_business(business) do
        create(:appointment, business: business, patient: patient, doctor: doctor_user)
      end
      login_as receptionist, scope: :user

      patch appointment_path(appointment), params: valid_params.merge(appointment: valid_params[:appointment].merge(status: "confirmed"))

      expect(response).to redirect_to(appointments_path(date: Date.tomorrow))
      Tenancy.with_business(business) { expect(appointment.reload.status).to eq("confirmed") }
    end

    it "refuses terminal transitions with the form rerendered" do
      owner = Tenancy.with_business(business) { create(:user, :owner, business: business) }
      appointment = Tenancy.with_business(business) { create(:appointment, :completed, business: business, patient: patient, doctor: doctor_user) }
      login_as owner, scope: :user

      patch appointment_path(appointment), params: valid_params.merge(appointment: valid_params[:appointment].merge(status: "scheduled"))

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "tenant isolation over HTTP" do
    it "404s another business's appointment" do
      other_business = create(:business)
      foreign = Tenancy.with_business(other_business) { create(:appointment, business: other_business) }
      owner = Tenancy.with_business(business) { create(:user, :owner, business: business) }
      login_as owner, scope: :user

      get edit_appointment_path(foreign)

      expect(response).to have_http_status(:not_found)
    end
  end
end
