class Encounter < ApplicationRecord
  include BusinessScoped
  include TenantChild

  belongs_to :patient
  belongs_to :doctor, class_name: "User"
  belongs_to :appointment, optional: true

  validates_parent_business_for(:patient, :doctor, :appointment)

  validates :occurred_at, presence: true
  validates :pain_scale, numericality: {
    only_integer: true,
    greater_than_or_equal_to: 0,
    less_than_or_equal_to: 10
  }, allow_nil: true

  scope :intake_complete, -> {
    where(
      allergies_confirmed: true,
      medications_reviewed: true,
      vital_signs_recorded: true,
      consent_given: true
    )
  }

  scope :intake_pending, -> {
    where(
      "allergies_confirmed = false OR medications_reviewed = false OR vital_signs_recorded = false OR consent_given = false"
    )
  }

  def intake_complete?
    allergies_confirmed? && medications_reviewed? && vital_signs_recorded? && consent_given?
  end

  def intake_completion_percentage
    fields = [ allergies_confirmed?, medications_reviewed?, vital_signs_recorded?, consent_given? ]
    (fields.count(&:itself).to_f / fields.size * 100).round(1)
  end
end
