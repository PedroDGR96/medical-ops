class Encounter < ApplicationRecord
  include BusinessScoped
  include TenantChild

  belongs_to :patient
  belongs_to :doctor, class_name: "User"
  belongs_to :appointment, optional: true

  validates_parent_business_for(:patient, :doctor, :appointment)

  validates :occurred_at, presence: true
end
