FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password123" }

    trait :confirmed do
      confirmed_at { Time.current }
    end

    trait :google_oauth do
      provider { "google_oauth2" }
    end
  end
end
