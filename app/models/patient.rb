class Patient < ApplicationRecord
  include BusinessScoped
  include SoftDelete

  has_many :appointments, dependent: :destroy
  has_many :encounters, dependent: :destroy
  has_many :consent_records, dependent: :destroy

  # LGPD: field-level encryption at rest (docs/lgpd-backlog.md)
  # CPF is deterministic for uniqueness lookups; others non-deterministic.
  # full_name is non-deterministic — search filtered in Ruby (clinic-scale).
  encrypts :cpf, deterministic: true
  encrypts :full_name
  encrypts :phone
  encrypts :email
  encrypts :notes

  before_validation { self.cpf = cpf.delete("^0-9") if cpf.present? }

  validates :full_name, presence: true
  validates :cpf, allow_blank: true,
                  uniqueness: { case_sensitive: false },
                  format: { with: /\A\d{11}\z/, message: :invalid }
  validates :email, allow_blank: true, format: { with: URI::MailTo::EMAIL_REGEXP }

  def age
    return nil if birth_date.nil?

    today = Time.current.to_date
    years = today.year - birth_date.year
    years -= 1 if today < birth_date + years.years
    years
  end

  def formatted_cpf
    return nil if cpf.blank?

    cpf.gsub(/\A(\d{3})(\d{3})(\d{3})(\d{2})\z/, '\1.\2.\3-\4')
  end
end
