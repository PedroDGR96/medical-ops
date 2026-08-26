class EncountersController < AuthenticatedController
  before_action :set_patient

  def index
    authorize Encounter
    @encounters = @patient.encounters.includes(:doctor).order(occurred_at: :desc)
  end

  def show
    @encounter = @patient.encounters.find(params[:id])
    authorize @encounter
  end

  def new
    @encounter = @patient.encounters.new(doctor: current_user, occurred_at: Time.current)
    authorize @encounter
  end

  def create
    @encounter = @patient.encounters.new(encounter_params)
    @encounter.doctor ||= current_user
    authorize @encounter

    if @encounter.save
      AuditLog.record!(action: "encounter_created", resource: "encounter", resource_id: @encounter.id, actor: current_user)
      redirect_to patient_encounter_path(@patient, @encounter), notice: t("encounters.created")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @encounter = @patient.encounters.find(params[:id])
    authorize @encounter
  end

  def update
    @encounter = @patient.encounters.find(params[:id])
    authorize @encounter

    if @encounter.update(encounter_params)
      AuditLog.record!(action: "encounter_updated", resource: "encounter", resource_id: @encounter.id, actor: current_user)
      redirect_to patient_encounter_path(@patient, @encounter), notice: t("encounters.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_patient
    @patient = Patient.find(params[:patient_id])
  end

  def encounter_params
    params.require(:encounter).permit(
      :anamnesis, :diagnosis, :prescription, :occurred_at, :appointment_id,
      :pain_scale, :symptoms_onset,
      :allergies_confirmed, :medications_reviewed, :consent_given,
      :discharge_diagnosis, :discharge_medications, :discharge_instructions,
      :follow_up_date, :discharge_type, :discharge_signed_at, :discharge_signed_by_id,
      vital_signs_attributes: %i[
        id measured_at blood_pressure_systolic blood_pressure_diastolic
        heart_rate temperature weight height oxygen_saturation _destroy
      ]
    )
  end
end
