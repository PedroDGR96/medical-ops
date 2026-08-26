class PatientsController < AuthenticatedController
  before_action :set_patient, only: :show

  def index
    authorize Patient
    scope = Patient.order(:full_name)
    # LGPD: full_name is encrypted — filter in Ruby, not SQL ILIKE.
    # Acceptable for clinic-scale patient lists (hundreds, not millions).
    @patients = if params[:q].present?
                  scope.select { |p| p.full_name.downcase.include?(params[:q].downcase) }
    else
                  scope
    end
  end

  def show
    authorize @patient
    @appointments = @patient.appointments.order(starts_at: :desc).limit(10)
    @encounters = @patient.encounters.order(occurred_at: :desc).limit(10)
  end

  def new
    @patient = Patient.new
    authorize @patient
  end

  def create
    @patient = Patient.new(patient_params)
    authorize @patient

    if @patient.save
      AuditLog.record!(action: "patient_created", resource: "patient", resource_id: @patient.id, actor: current_user)
      redirect_to patient_path(@patient), notice: t("patients.created", name: @patient.full_name)
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_patient
    @patient = Patient.find(params[:id])
  end

  def patient_params
    params.require(:patient).permit(:full_name, :cpf, :birth_date, :phone, :email, :notes)
  end
end
