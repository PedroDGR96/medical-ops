FactoryBot.define do
  factory :encounter do
    business
    patient { create(:patient, business: business) }
    doctor { create(:user, :doctor, business: business) }
    occurred_at { Time.current }

    to_create do |encounter|
      Tenancy.with_business(encounter.business) { encounter.save! }
    end

    trait :with_appointment do
      appointment { create(:appointment, business: business) }
    end
  end
end
