FactoryBot.define do
  factory :property do
    title { "Apartment in Manchester" }
    association :search
    trait :open do
      open { true }
    end

    trait :closed do
      open { false }
    end
  end
end
