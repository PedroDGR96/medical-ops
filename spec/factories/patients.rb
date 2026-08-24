FactoryBot.define do
  factory :patient do
    association :business
    sequence(:full_name) { |n| "Paciente #{n}" }
    sequence(:cpf) { |n| format("%011d", n) }
    birth_date { 30.years.ago.to_date }
    phone { "11987650000" }

    to_create do |patient|
      Tenancy.with_business(patient.business) { patient.save! }
    end

    trait :discarded do
      discarded_at { Time.current }
    end

    trait :without_cpf do
      cpf { nil }
    end
  end
end
