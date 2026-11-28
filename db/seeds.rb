# Demo data for local testing. Safe to run more than once (skips if the demo company exists).
#   bin/rails db:seed
#
# Builds a week of history through the real service objects, so stock, the ledger,
# shift reconciliations and reports all agree.
require "active_support/testing/time_helpers"
include ActiveSupport::Testing::TimeHelpers

PASSWORD = "password123".freeze

# Every service call must succeed; stop with a clear message otherwise.
def ok!(result, what)
  raise "Seed failed (#{what}): #{result.errors.to_sentence}" unless result.success?

  result.record
end

if Company.exists?(name: "Demo Fuels")
  puts "Demo data already present — skipping. (Run bin/rails db:reset to start fresh.)"
  return
end

ActiveRecord::Base.transaction do
  puts "Seeding demo data..."

  super_admin = User.create!(name: "Platform Owner", email_address: "super@fuelsync.test", password: PASSWORD, role: "super_admin")

  petrol, hi_octane, diesel = [ "Petrol", "Hi-Octane", "Diesel" ].map { |name| FuelType.find_or_create_by!(name: name) }

  company = Company.create!(name: "Demo Fuels", phone: "042-35761234", address: "Lahore", max_stations: 3)

  ActsAsTenant.with_tenant(company) do
    station = Station.create!(name: "Ravi Road", city: "Lahore", address: "Ravi Road, near Data Darbar", phone: "042-37654321")

    admin = User.create!(name: "Usman (Owner)", email_address: "admin@fuelsync.test", password: PASSWORD, role: "admin", company: company)
    manager = User.create!(name: "Bilal Manager", email_address: "manager@fuelsync.test", password: PASSWORD, role: "manager",
                           company: company, station: station)
    attendant = User.create!(name: "Ali Attendant", email_address: "attendant@fuelsync.test", password: PASSWORD, role: "attendant",
                             company: company, station: station)
    attendant2 = User.create!(name: "Hamza Attendant", email_address: "attendant2@fuelsync.test", password: PASSWORD, role: "attendant",
                              company: company, station: station)

    start = 7.days.ago.beginning_of_day + 7.hours

    travel_to(start) do
      # Tanks with opening stock
      @tanks = {
        petrol => [ "Tank 1", 25_000, 9_000, 258.40 ],
        hi_octane => [ "Tank 2", 15_000, 6_000, 279.90 ],
        diesel => [ "Tank 3", 25_000, 12_000, 264.70 ]
      }.to_h do |fuel, (label, capacity, opening, cost)|
        tank = Tank.new(station: station, fuel_type: fuel, label: label, capacity_litres: capacity)
        ok!(Tanks::Create.call(tank: tank, opening_stock: opening, opening_cost: cost, user: admin), "tank #{label}")
        [ fuel, tank ]
      end

      # Prices (Petrol changes 3 days ago)
      { petrol => 265.50, hi_octane => 289.00, diesel => 272.80 }.each do |fuel, price|
        FuelPrice.create!(station: station, fuel_type: fuel, price_per_litre: price, effective_from: Time.zone.today, created_by: admin)
      end
      FuelPrice.create!(station: station, fuel_type: petrol, price_per_litre: 268.00, effective_from: 4.days.from_now.to_date, created_by: admin)

      # Nozzles (meter readings as found on the day the system went live)
      @nozzles = {
        n1: Nozzle.create!(station: station, tank: @tanks[petrol], label: "Nozzle 1", initial_meter: 125_430),
        n2: Nozzle.create!(station: station, tank: @tanks[hi_octane], label: "Nozzle 2", initial_meter: 48_210),
        n3: Nozzle.create!(station: station, tank: @tanks[diesel], label: "Nozzle 3", initial_meter: 98_765),
        n4: Nozzle.create!(station: station, tank: @tanks[petrol], label: "Nozzle 4", initial_meter: 110_002)
      }

      @pso = Supplier.create!(name: "PSO", phone: "0800-03000")
      @shell = Supplier.create!(name: "Shell Pakistan", phone: "0800-74355")
      @hbl = CardMachine.create!(station: station, bank_name: "HBL", terminal_id: "HBL-77812")
      @categories = ExpenseCategory.all.index_by(&:name)
      @customers = [
        Customer.create!(station: station, name: "Ali Transport", phone: "0300-1112233"),
        Customer.create!(station: station, name: "City Taxi Service", phone: "0321-4445566")
      ]
    end

    # A week of shifts: Ali on Nozzles 1–2, Hamza on Nozzles 3–4, 8am–8pm.
    random = Random.new(42)
    invoice = 5000

    6.downto(1) do |days_ago|
      day = days_ago.days.ago.beginning_of_day

      # Deliveries on two days
      if [ 5, 2 ].include?(days_ago)
        travel_to(day + 7.hours) do
          [ [ @tanks[petrol], @pso, 8_000, 262.10 ], [ @tanks[diesel], @shell, 6_000, 269.40 ] ].each do |tank, supplier, litres, rate|
            purchase = Purchases::Create.build(tank_id: tank.id, supplier_id: supplier.id, invoice_number: "INV-#{invoice += 1}",
                                               invoice_litres: litres, received_litres: litres - random.rand(0..25),
                                               rate_per_litre: rate, freight_amount: 4_500, purchased_on: Time.zone.today)
            ok!(Purchases::Create.call(purchase: purchase, user: manager), "purchase")
          end
        end
      end

      [ [ attendant, %i[n1 n2] ], [ attendant2, %i[n3 n4] ] ].each do |person, nozzle_keys|
        shift = travel_to(day + 8.hours) do
          ok!(Shifts::Open.call(station: station, user: person, opened_by: manager, nozzle_ids: nozzle_keys.map { |k| @nozzles[k].id }), "open shift")
        end

        travel_to(day + 13.hours) do
          reading = shift.nozzle_readings.first
          record = ->(attrs) { ok!(Sales::Record.call(shift: shift, user: person, attributes: attrs.merge(nozzle_id: reading.nozzle_id)), "sale") }
          record.call(payment_method: "credit", customer_id: @customers.sample(random: random).id,
                      litres: random.rand(20..60), vehicle_number: "LEA-#{random.rand(1000..9999)}")
          record.call(payment_method: "card", card_machine_id: @hbl.id, invoice_number: (invoice += 1).to_s,
                      batch_number: "B#{days_ago}", amount: random.rand(20..80) * 100)
          record.call(payment_method: "credit", customer_id: Customer.tank_return_for(station).id, litres: 5) if days_ago == 3
          # Tea paid from the attendant's cash drawer
          ok!(Expenses::Record.call(expense: Expense.new(shift: shift, station: station, expense_category: @categories["Tea & food"],
                                                         amount: random.rand(3..8) * 100, description: "Tea for staff"), user: person), "shift expense")
        end

        travel_to(day + 20.hours) do
          closing = shift.nozzle_readings.to_h { |r| [ r.id, r.opening_meter + random.rand(250..700) ] }
          meter_amount = shift.nozzle_readings.sum { |r| ((closing[r.id] - r.opening_meter) * r.rate_per_litre).round(2) }
          expected = meter_amount - shift.sales.sum(:amount) - shift.expenses.sum(:amount)
          shortage = [ 0, 0, 0, 500, 0, 1_200 ].sample(random: random)
          ok!(Shifts::Close.call(shift: shift.reload, closing_meters: closing, cash_submitted: expected - shortage, user: person), "close shift")
        end
      end
    end

    # Yesterday evening dip, a customer payment and a supplier payment
    travel_to(1.day.ago.beginning_of_day + 21.hours) do
      tank = @tanks[petrol].reload
      ok!(TankReadings::Record.call(reading: TankReading.new(tank: tank, dip_litres: tank.current_stock_litres - 18), user: manager), "dip")
      ok! Payments::Record.call(payment: @customers.first.payments.build(amount: 15_000, paid_on: Time.zone.today, payment_method: "bank_transfer",
                                                                      reference: "IBFT-55120"), user: manager), "payment"
      SupplierPayment.create!(supplier: @pso, amount: 2_000_000, paid_on: Time.zone.today, bank_reference: "HBL-TRX-90021", recorded_by: admin)
    end

    # Office expenses paid by the owner/manager
    [ [ 6, "Electricity", 48_500, "LESCO bill (October)" ], [ 5, "Driver tips", 1_000, "PSO tanker driver" ],
      [ 4, "Repairs", 6_500, "Nozzle 3 hose replaced" ], [ 2, "Driver tips", 1_000, "Shell tanker driver" ],
      [ 1, "Salaries & wages", 120_000, "November salaries (4 staff)" ] ].each do |days_ago, category, amount, note|
      travel_to(days_ago.days.ago.beginning_of_day + 11.hours) do
        ok!(Expenses::Record.call(expense: Expense.new(station: station, expense_category: @categories[category], amount: amount,
                                                       spent_on: Time.zone.today, description: note), user: manager), "expense")
      end
    end

    # Today: one shift open right now
    travel_to(Time.zone.today.beginning_of_day + 8.hours) do
      ok!(Shifts::Open.call(station: station, user: attendant, opened_by: manager, nozzle_ids: [ @nozzles[:n1].id, @nozzles[:n2].id ]), "today's shift")
    end
  end

  puts "Done."
  puts
  puts "Demo logins (password: #{PASSWORD})"
  puts "  Super admin : super@fuelsync.test"
  puts "  Admin       : admin@fuelsync.test"
  puts "  Manager     : manager@fuelsync.test"
  puts "  Attendant   : attendant@fuelsync.test   (has an open shift today)"
  puts "  Attendant 2 : attendant2@fuelsync.test"
end
