class Encounter < ApplicationRecord
  include BusinessScoped
  include TenantChild

  belongs_to :patient
  belongs_to :doctor, class_name: "User"
  belongs_to :appointment, optional: true
  belongs_to :discharge_signed_by, class_name: "User", optional: true
  has_many :vital_signs, dependent: :destroy
  accepts_nested_attributes_for :vital_signs, reject_if: :all_blank, allow_destroy: true

  validates_parent_business_for(:patient, :doctor, :appointment, :discharge_signed_by)

  validates :occurred_at, presence: true
  validates :pain_scale, numericality: {
    only_integer: true,
    greater_than_or_equal_to: 0,
    less_than_or_equal_to: 10
  }, allow_nil: true
  validates :discharge_type, inclusion: {
    in: %w[alta_melhorado alta_condicionada alta_pedido transferencia obito],
    allow_nil: true
  }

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

  DISCHARGE_TYPES = {
    "alta_melhorado" => "Discharged improved",
    "alta_condicionada" => "Conditional discharge",
    "alta_pedido" => "Discharged at patient request",
    "transferencia" => "Transferred",
    "obito" => "Deceased"
  }.freeze

  def intake_complete?
    allergies_confirmed? && medications_reviewed? && consent_given? && vital_signs.any?
  end

  def intake_completion_percentage
    fields = [ allergies_confirmed?, medications_reviewed?, consent_given?, vital_signs.any? ]
    (fields.count(&:itself).to_f / fields.size * 100).round(1)
  end

  def discharge_complete?
    discharge_diagnosis.present? &&
    discharge_medications.present? &&
    discharge_instructions.present? &&
    discharge_type.present? &&
    discharge_signed_at.present?
  end

  def discharge_completion_percentage
    fields = [
      discharge_diagnosis.present?,
      discharge_medications.present?,
      discharge_instructions.present?,
      discharge_type.present?,
      discharge_signed_at.present?
    ]
    (fields.count(&:itself).to_f / fields.size * 100).round(1)
  end

  def discharged?
    discharge_signed_at.present?
  end
end
