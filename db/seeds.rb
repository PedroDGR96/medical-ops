# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
business = Business.find_or_create_by!(name: "Clínica") do |record|
  record.currency = "BRL"
  record.timezone = "America/Sao_Paulo"
  record.active = true
end

Tenancy.with_business(business) do
  owner_password = ENV.fetch("OWNER_PASSWORD", "password123")

  {
    "owner@clinic.local" => { name: "Clínica Owner", role: "owner" },
    "receptionist@clinic.local" => { name: "Recepção", role: "receptionist" },
    "doctor@clinic.local" => { name: "Dr. Silva", role: "doctor" },
    "doctor2@clinic.local" => { name: "Dra. Souza", role: "doctor" },
    "admin@clinic.local" => { name: "Clínica Admin", role: "admin" }
  }.each do |email, attributes|
    user = User.find_or_initialize_by(email: email)
    user.name = attributes[:name]
    user.role = attributes[:role]
    if user.encrypted_password.blank?
      user.password = owner_password
      user.password_confirmation = owner_password
    end
    user.save!
  end

  doctor = User.find_by!(email: "doctor@clinic.local")
  receptionist = User.find_by!(email: "receptionist@clinic.local")

  # ---- Demo patients (LGPD-safe fictional names + synthetic CPFs) ----
  patient_defs = [
    { full_name: "Maria Oliveira", birth_date: 34.years.ago.to_date, phone: "11987650101", email: "maria@example.test" },
    { full_name: "João Pereira", birth_date: 28.years.ago.to_date, phone: "11987650102", email: "joao@example.test" },
    { full_name: "Ana Costa", birth_date: 41.years.ago.to_date, phone: "11987650103", email: "ana@example.test" },
    { full_name: "Carlos Santos", birth_date: 55.years.ago.to_date, phone: "11987650104", email: "carlos@example.test" },
    { full_name: "Beatriz Lima", birth_date: 22.years.ago.to_date, phone: "11987650105", email: "beatriz@example.test" }
  ]

  patients = patient_defs.map do |attrs|
    Patient.find_or_create_by!(full_name: attrs[:full_name]) do |p|
      p.cpf = format("%011d", rand(10**9..10**10))
      p.birth_date = attrs[:birth_date]
      p.phone = attrs[:phone]
      p.email = attrs[:email]
    end
  end

  # ---- Appointments over the coming week ----
  base = Time.current.beginning_of_day
  appointment_defs = [
    { patient: patients[0], doctor: doctor, day: 1, hour: 9, min: 0, status: "confirmed", reason: "Consulta de rotina" },
    { patient: patients[1], doctor: doctor, day: 1, hour: 10, min: 30, status: "scheduled", reason: "Dor de cabeça recorrente" },
    { patient: patients[2], doctor: doctor, day: 2, hour: 9, min: 0, status: "confirmed", reason: "Retorno de hipertensão" },
    { patient: patients[3], doctor: doctor, day: 3, hour: 14, min: 0, status: "scheduled", reason: "Exame de rotina" },
    { patient: patients[4], doctor: doctor, day: 4, hour: 11, min: 0, status: "confirmed", reason: "Acompanhamento" }
  ]

  appointment_defs.each do |attrs|
    starts_at = base + attrs[:day].days + attrs[:hour].hours + attrs[:min].minutes
    Appointment.find_or_create_by!(patient: attrs[:patient], starts_at: starts_at) do |ap|
      ap.doctor = attrs[:doctor]
      ap.duration_minutes = 30
      ap.status = attrs[:status]
      ap.reason = attrs[:reason]
    end
  end

  # ---- A few completed encounters with vitals + discharge (historical) ----
  encounter_defs = [
    { patient: patients[0], doctor: doctor, days_ago: 15, diagnosis: "Hipertensão arterial controlada", type: "alta_melhorado" },
    { patient: patients[2], doctor: doctor, days_ago: 30, diagnosis: "Diabetes tipo 2", type: "alta_condicionada" }
  ]

  encounter_defs.each do |attrs|
    occurred_at = Time.current - attrs[:days_ago].days
    encounter = Encounter.find_or_create_by!(patient: attrs[:patient], occurred_at: occurred_at) do |enc|
      enc.doctor = attrs[:doctor]
      enc.anamnesis = "Paciente relata evolução satisfatória do quadro."
      enc.diagnosis = attrs[:diagnosis]
      enc.pain_scale = 2
      enc.allergies_confirmed = true
      enc.medications_reviewed = true
      enc.vital_signs_recorded = true
      enc.consent_given = true
      enc.symptoms_onset = "crônico"
      enc.discharge_diagnosis = attrs[:diagnosis]
      enc.discharge_medications = "Manter medicação prescrita."
      enc.discharge_instructions = "Retorno em 30 dias."
      enc.discharge_type = attrs[:type]
      enc.discharge_signed_at = occurred_at + 1.hour
      enc.discharge_signed_by = doctor
    end

    encounter.vital_signs.find_or_create_by!(measured_at: occurred_at + 10.minutes) do |vs|
      vs.blood_pressure_systolic = 120
      vs.blood_pressure_diastolic = 80
      vs.heart_rate = 72
      vs.temperature = 36.5
      vs.weight = 70.0
      vs.height = 170.0
      vs.oxygen_saturation = 98
    end
  end

  puts "Medical demo data ready: #{patients.size} patients, #{Appointment.count} appointments, #{Encounter.count} encounters."

  # ---- Integration settings (mock adapter mode by default) ----
  IntegrationSetting::PROVIDER_KEYS.each do |provider_key|
    business.integration_settings.find_or_create_by!(provider_key: provider_key) do |setting|
      setting.enabled = true
      setting.credentials = {}
    end
  end

  puts "Integration settings ready for #{business.name}."
end
