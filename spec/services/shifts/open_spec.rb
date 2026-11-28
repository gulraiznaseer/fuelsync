require "rails_helper"

RSpec.describe Shifts::Open do
  let!(:forecourt) { build_forecourt(price: 260) }
  let(:attendant) { forecourt.attendant }

  def call(**opts)
    described_class.call(station: forecourt.station, user: attendant, opened_by: attendant,
                         nozzle_ids: forecourt.nozzles.map(&:id), **opts)
  end

  it "opens a shift with one reading per nozzle" do
    result = call
    expect(result).to be_success
    shift = result.record
    expect(shift).to be_open
    expect(shift.price_date).to eq(Time.zone.today)
    expect(shift.nozzle_readings.size).to eq(2)
  end

  it "takes opening meters from the last closing (initial meter at first)" do
    expect(call.record.nozzle_readings.map(&:opening_meter)).to all(eq(1_000))
  end

  it "snapshots the price effective on the start date" do
    create(:fuel_price, station: forecourt.station, fuel_type: forecourt.fuel_type, price_per_litre: 300, effective_from: Time.zone.tomorrow)
    expect(call.record.nozzle_readings.map(&:rate_per_litre)).to all(eq(260))
  end

  it "fails when no price is set for the fuel" do
    FuelPrice.delete_all
    result = call
    expect(result).to be_failure
    expect(result.errors.join).to include("No price set")
  end

  it "allows only one open shift per user" do
    call
    result = call(nozzle_ids: [])
    expect(result).to be_failure
    second = described_class.call(station: forecourt.station, user: attendant, opened_by: attendant,
                                  nozzle_ids: [ create(:nozzle, station: forecourt.station, tank: forecourt.tank).id ])
    expect(second).to be_failure
    expect(second.errors.join).to include("already has an open shift")
  end

  it "does not let two shifts use the same nozzle" do
    call
    other = create(:user, :attendant, station: forecourt.station)
    result = described_class.call(station: forecourt.station, user: other, opened_by: other, nozzle_ids: [ forecourt.nozzles.first.id ])
    expect(result).to be_failure
  end

  it "rejects nozzles from another station" do
    foreign = create(:nozzle)
    result = call(nozzle_ids: [ foreign.id ])
    expect(result).to be_failure
  end

  it "ignores opening meter overrides from users without edit permission" do
    result = call(opening_meters: { forecourt.nozzles.first.id => "5" })
    expect(result.record.nozzle_readings.find_by(nozzle: forecourt.nozzles.first).opening_meter).to eq(1_000)
  end

  it "accepts opening meter overrides from users with edit permission" do
    admin = create(:user, :admin, company: forecourt.station.company)
    result = described_class.call(station: forecourt.station, user: attendant, opened_by: admin,
                                  nozzle_ids: [ forecourt.nozzles.first.id ], opening_meters: { forecourt.nozzles.first.id.to_s => "1005.5" })
    expect(result.record.nozzle_readings.first.opening_meter).to eq(BigDecimal("1005.5"))
  end

  it "is idempotent on client_uuid" do
    uuid = SecureRandom.uuid
    first = call(client_uuid: uuid)
    second = call(client_uuid: uuid)
    expect(second).to be_success
    expect(second.record).to eq(first.record)
    expect(Shift.count).to eq(1)
  end
end
