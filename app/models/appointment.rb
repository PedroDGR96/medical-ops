class Appointment < ApplicationRecord
  include BusinessScoped
  include SoftDelete
  include TenantChild

  STATUSES = %w[scheduled confirmed checked_in completed cancelled no_show].freeze

  ALLOWED_TRANSITIONS = {
    "scheduled" => %w[confirmed checked_in completed cancelled no_show],
    "confirmed" => %w[completed cancelled no_show],
    "checked_in" => %w[completed cancelled no_show],
    "completed" => [],
    "cancelled" => [],
    "no_show" => []
  }.freeze

  enum :status, STATUSES.index_with(&:itself)

  belongs_to :patient
  belongs_to :doctor, class_name: "User"

  validates_parent_business_for(:patient, :doctor)

  validates :starts_at, presence: true
  validates :duration_minutes, numericality: { only_integer: true, greater_than: 0 }
  validates :status, presence: true
  validate :doctor_must_be_a_doctor
  validate :status_transition_allowed, on: :update, if: :will_save_change_to_status?

  scope :on_date, ->(date) { where(starts_at: date.beginning_of_day..date.end_of_day).order(:starts_at) }

  def end_time
    starts_at + duration_minutes.minutes
  end

  private

  def doctor_must_be_a_doctor
    return if doctor.nil? || doctor.doctor?

    errors.add(:doctor, :invalid)
  end

  def status_transition_allowed
    return if ALLOWED_TRANSITIONS.fetch(status_was, []).include?(status)

    errors.add(:status, :invalid_transition, from: status_was, to: status)
  end
end
