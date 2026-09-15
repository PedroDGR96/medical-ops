class Business < ApplicationRecord
  include SoftDelete

  has_many :users, dependent: :restrict_with_exception
  has_many :audit_logs, dependent: :delete_all

  has_many :consent_records, dependent: :restrict_with_exception
  has_many :data_subject_requests, dependent: :restrict_with_exception
  has_many :privacy_incidents, dependent: :restrict_with_exception
  has_many :integration_settings, dependent: :restrict_with_exception

  ADAPTER_MODES = %w[mock live].freeze

  enum :integration_adapter_mode, ADAPTER_MODES.index_with(&:itself)

  validates :name, :currency, :timezone, presence: true
  validates :integration_adapter_mode, inclusion: { in: ADAPTER_MODES }
end
