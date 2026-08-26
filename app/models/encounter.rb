class Encounter < ApplicationRecord
  include BusinessScoped
  include TenantChild

  belongs_to :patient
  belongs_to :doctor, class_name: "User"
  belongs_to :appointment, optional: true
  has_many :vital_signs, dependent: :destroy
  accepts_nested_attributes_for :vital_signs, reject_if: :all_blank, allow_destroy: true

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
      consent_given: true
    ).where(id: VitalSign.select(:encounter_id))
  }

  scope :intake_pending, -> {
    where(
      "allergies_confirmed = false OR medications_reviewed = false OR consent_given = false"
    ).or(where.not(id: VitalSign.select(:encounter_id)))
  }

  def intake_complete?
    allergies_confirmed? && medications_reviewed? && consent_given? && vital_signs.any?
  end

  def intake_completion_percentage
    fields = [ allergies_confirmed?, medications_reviewed?, consent_given?, vital_signs.any? ]
    (fields.count(&:itself).to_f / fields.size * 100).round(1)
  end
end
