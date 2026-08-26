class VitalSign < ApplicationRecord
  include BusinessScoped
  include TenantChild

  belongs_to :encounter

  validates :measured_at, presence: true
  validates :blood_pressure_systolic, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 300 }, allow_nil: true
  validates :blood_pressure_diastolic, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 200 }, allow_nil: true
  validates :heart_rate, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 300 }, allow_nil: true
  validates :temperature, numericality: { greater_than: 30, less_than_or_equal_to: 45 }, allow_nil: true
  validates :weight, numericality: { greater_than: 0, less_than_or_equal_to: 500 }, allow_nil: true
  validates :height, numericality: { greater_than: 0, less_than_or_equal_to: 300 }, allow_nil: true
  validates :oxygen_saturation, numericality: { greater_than: 0, less_than_or_equal_to: 100 }, allow_nil: true

  def blood_pressure
    return nil if blood_pressure_systolic.nil? || blood_pressure_diastolic.nil?

    "#{blood_pressure_systolic}/#{blood_pressure_diastolic}"
  end
end
