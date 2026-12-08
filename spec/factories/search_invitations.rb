FactoryBot.define do
  factory :search_invitation do
    sequence(:email) { |n| "invited#{n}@example.com" }
    association :search
    association :invited_by, factory: :user
    expires_at { 7.days.from_now }
  end
end
