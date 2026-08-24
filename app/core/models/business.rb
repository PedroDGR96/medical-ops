class Business < ApplicationRecord
  include SoftDelete

  has_many :users, dependent: :restrict_with_exception
  has_many :audit_logs, dependent: :delete_all

  validates :name, :currency, :timezone, presence: true
end
