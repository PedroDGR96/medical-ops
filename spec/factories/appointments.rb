FactoryBot.define do
  factory :appointment do
    business
    patient { create(:patient, business: business) }
    doctor { create(:user, :doctor, business: business) }
    starts_at { Time.current.next_day.change(hour: 9, min: 0, sec: 0) }
    duration_minutes { 30 }
    status { "scheduled" }

    to_create do |appointment|
      Tenancy.with_business(appointment.business) { appointment.save! }
    end

    trait :confirmed do
      status { "confirmed" }
    end

    trait :completed do
      status { "completed" }
    end
  end
end
