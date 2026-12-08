FactoryBot.define do
  factory :search do
    name { "Apartment search" }
    association :user
  end
end
