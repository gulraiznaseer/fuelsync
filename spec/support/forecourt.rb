# Builds a working station: tank with stock, a priced fuel, a pump with nozzles, and an attendant.
module ForecourtHelpers
  def build_forecourt(stock: 10_000, capacity: 20_000, price: 260, nozzles: 2, initial_meter: 1_000)
    station = create(:station)
    fuel_type = create(:fuel_type, name: "Petrol #{SecureRandom.hex(2)}")
    tank = create(:tank, station: station, fuel_type: fuel_type, capacity_litres: capacity, stock: stock)
    create(:fuel_price, station: station, fuel_type: fuel_type, price_per_litre: price, effective_from: 1.week.ago.to_date)
    pump = create(:pump, station: station)
    nozzle_list = Array.new(nozzles) { |i| create(:nozzle, pump: pump, tank: tank, label: "N#{i + 1}", initial_meter: initial_meter) }
    attendant = create(:user, :attendant, station: station)
    manager = create(:user, :manager, station: station)
    Struct.new(:station, :fuel_type, :tank, :pump, :nozzles, :attendant, :manager, keyword_init: true)
          .new(station:, fuel_type:, tank:, pump:, nozzles: nozzle_list, attendant:, manager:)
  end

  def open_shift(forecourt, user: forecourt.attendant, nozzles: forecourt.nozzles)
    result = Shifts::Open.call(station: forecourt.station, user: user, opened_by: user, nozzle_ids: nozzles.map(&:id))
    raise "Could not open shift: #{result.errors.to_sentence}" unless result.success?

    result.record
  end
end

RSpec.configure { |c| c.include ForecourtHelpers }
