require "rails_helper"

# End-to-end narrative of a receptionist's day at the front desk: a walk-in
# registers, gets booked, confirms by phone, one patient misses their slot,
# and the afternoon consult closes out. Exercises real login, routing,
# policies, controllers, RLS-guarded models and the audit trail in order.
RSpec.describe "Receptionist day flow", type: :request do
  let(:business) { create(:business) }
  let(:doctor) { Tenancy.with_business(business) { create(:user, :doctor, business: business) } }

  before do
    Tenancy.with_business(business) { create(:user, :receptionist, business: business, email: "desk@clinica.test", password: "senha-segura-123", password_confirmation: "senha-segura-123") }
    tenant = business
    page = self
    Tenancy.with_business(tenant) do
      page.post "/users/sign_in", params: { user: { email: "desk@clinica.test", password: "senha-segura-123" } }
    end
    follow_redirect!
  end

  it "runs the desk from walk-in to close of business" do
    tomorrow = Time.zone.tomorrow

    # Walk-in registration — the front desk types the CPF with punctuation.
    post patients_path, params: { patient: {
      full_name: "Ana Souza", cpf: "111.444.777-35",
      birth_date: "1990-05-12", phone: "(11) 97777-6666"
    } }
    expect(response).to redirect_to(patient_path(Tenancy.with_business(business) { Patient.last }))
    follow_redirect!
    expect(response.body).to include("Paciente Ana Souza cadastrado.")
    expect(response.body).to include("111.444.777-35")
    Tenancy.with_business(business) do
      expect(Patient.last.cpf).to eq("11144477735")
      expect(AuditLog.find_by!(action: "patient_created")).to be_present
    end

    # Books the 10:00 slot with the doctor.
    patient = Tenancy.with_business(business) { Patient.find_by!(cpf: "11144477735") }
    expect do
      post appointments_path, params: { appointment: {
        patient_id: patient.id, doctor_id: doctor.id,
        starts_at: tomorrow.in_time_zone.change(hour: 10), duration_minutes: 30,
        reason: "Dor lombar"
      } }
    end.to change { Tenancy.with_business(business) { Appointment.count } }.by(1)
    expect(response).to redirect_to(appointments_path(date: tomorrow))
    follow_redirect!
    expect(response.body).to include("Consulta marcada.")
    expect(response.body).to include("Ana Souza")
    expect(response.body).to include(status_badge_text("scheduled"))
    Tenancy.with_business(business) { expect(AuditLog.exists?(action: "appointment_created")).to be(true) }
    booking = Tenancy.with_business(business) { Appointment.order(:created_at).last }

    # Confirmation call — desk flips the appointment to confirmed.
    patch appointment_path(booking), params: { appointment: { status: "confirmed" } }
    expect(response).to redirect_to(appointments_path(date: tomorrow))
    Tenancy.with_business(business) { expect(booking.reload.status).to eq("confirmed") }

    get appointments_path(date: tomorrow)
    expect(response.body).to include(status_badge_text("confirmed"))

    # A second walk-in books 11:00; later she no-shows.
    post patients_path, params: { patient: { full_name: "Bruno Lima" } }
    # LGPD: full_name is non-deterministic encrypted — use Patient.last, not find_by!
    bruno = Tenancy.with_business(business) { Patient.last }
    post appointments_path, params: { appointment: {
      patient_id: bruno.id, doctor_id: doctor.id,
      starts_at: tomorrow.in_time_zone.change(hour: 11), duration_minutes: 30
    } }
    late_booking = Tenancy.with_business(business) do
      Appointment.where(patient: bruno).order(:created_at).last
    end

    patch appointment_path(late_booking), params: { appointment: { status: "no_show" } }
    expect(response).to redirect_to(appointments_path(date: tomorrow))
    Tenancy.with_business(business) { expect(late_booking.reload.status).to eq("no_show") }

    # The doctor finishes Ana's consult; the desk closes it out.
    patch appointment_path(booking), params: { appointment: { status: "completed" } }
    expect(response).to redirect_to(appointments_path(date: tomorrow))
    Tenancy.with_business(business) { expect(booking.reload.status).to eq("completed") }

    # Closed slots are final — no reopening after the fact.
    patch appointment_path(booking), params: { appointment: { status: "confirmed" } }
    expect(response).to have_http_status(:unprocessable_content)
    Tenancy.with_business(business) { expect(booking.reload.status).to eq("completed") }

    # End of day: the agenda tells the story, and the audit trail has every move.
    get appointments_path(date: tomorrow)
    expect(response.body).to include(status_badge_text("completed"))
    expect(response.body).to include(status_badge_text("no_show"))
    Tenancy.with_business(business) do
      expect(AuditLog.where(action: %w[patient_created appointment_created]).count).to eq(4)
    end
  end

  def status_badge_text(status)
    I18n.t("appointments.statuses.#{status}")
  end
end
