FactoryBot.define do
  factory :search_permission do
    association :search
    association :user
  end
end
