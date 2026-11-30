FactoryBot.define do
  factory :property_event do
    event_type { "other" }
    association :property
    association :creator, factory: :user
  end
end
