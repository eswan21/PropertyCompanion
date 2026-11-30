FactoryBot.define do
  factory :property do
    title { "Apartment in Manchester" }
    association :search
  end
end
