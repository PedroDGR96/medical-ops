class AppointmentsController < AuthenticatedController
  before_action :set_appointment, only: %i[edit update]
  before_action :set_form_options, only: %i[new create edit update]

  def index
    authorize Appointment
    @date = parse_date
    @appointments = Appointment.includes(:patient, :doctor).on_date(@date)
  end

  def new
    @appointment = Appointment.new(starts_at: default_start)
    authorize @appointment
  end

  def create
    @appointment = Appointment.new(appointment_params)
    authorize @appointment

    if @appointment.save
      AuditLog.record!(action: "appointment_created", resource: "appointment", resource_id: @appointment.id, actor: current_user)
      redirect_to appointments_path(date: @appointment.starts_at.to_date), notice: t("appointments.created")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @appointment
  end

  def update
    authorize @appointment

    if @appointment.update(appointment_params)
      AuditLog.record!(action: "appointment_updated", resource: "appointment", resource_id: @appointment.id, actor: current_user)
      redirect_to appointments_path(date: @appointment.starts_at.to_date), notice: t("appointments.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_appointment
    @appointment = Appointment.find(params[:id])
  end

  def set_form_options
    @patients = Patient.order(:full_name)
    @doctors = User.doctor.order(:name)
  end

  def parse_date
    Date.parse(params[:date])
  rescue ArgumentError, TypeError
    Date.current
  end

  def default_start
    Time.current.change(hour: 9, min: 0)
  end

  def appointment_params
    params.require(:appointment).permit(:patient_id, :doctor_id, :starts_at, :duration_minutes, :status, :reason, :notes)
  end
end
