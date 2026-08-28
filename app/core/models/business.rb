class Business < ApplicationRecord
  include SoftDelete

  has_many :users, dependent: :restrict_with_exception
  has_many :audit_logs, dependent: :delete_all

  has_many :consent_records, dependent: :restrict_with_exception
  has_many :data_subject_requests, dependent: :restrict_with_exception
  has_many :privacy_incidents, dependent: :restrict_with_exception

  validates :name, :currency, :timezone, presence: true
end
