FactoryBot.define do
  factory :supplier_payment do
    supplier
    company { supplier.company }
    recorded_by { association :user, :admin, company: supplier.company }
    amount { 100_000 }
    paid_on { Time.zone.today }
    bank_reference { "HBL-TRX-001" }
  end
end
