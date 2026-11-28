require "rails_helper"

RSpec.describe TankCosting do
  let(:tank) { create(:tank, capacity_litres: 50_000) }
  let(:supplier) { create(:supplier, company: tank.company) }
  let(:user) { create(:user, :admin, company: tank.company) }

  def move(qty, kind, unit_cost: nil, source: nil, at: Time.current)
    tank.lock!
    tank.apply_movement!(qty, kind: kind, unit_cost: unit_cost, source: source, occurred_at: at)
  end

  def purchase(litres, rate, freight: nil, received: litres, at: Time.current)
    p = Purchases::Create.build(tank_id: tank.id, supplier_id: supplier.id, invoice_litres: litres, received_litres: received,
                                rate_per_litre: rate, freight_amount: freight, purchased_on: at.to_date)
    Purchases::Create.call(purchase: p, user: user)
  end

  it "recalculates the average after every delivery" do
    move(5_000, "opening", unit_cost: 260, at: 3.days.ago)
    purchase(10_000, 266, at: 2.days.ago)
    expect(tank.costing.average_cost).to eq(264)
  end

  it "costs sales at the average at that moment" do
    move(5_000, "opening", unit_cost: 260, at: 3.days.ago)
    move(-1_000, "sale", at: 2.days.ago)
    purchase(4_000, 270, at: 1.day.ago) # (4000×260 + 4000×270) / 8000 = 265
    entries = tank.costing.entries
    expect(entries.find { |e| e.movement.kind == "sale" }.value).to eq(-260_000)
    expect(tank.costing.average_cost).to eq(265)
  end

  it "includes freight and shortage in the purchase cost" do
    # 9,000 L invoiced at 260 + 4,500 freight = 2,344,500; received 8,950 → 261.955...
    purchase(9_000, 260, freight: 4_500, received: 8_950)
    expect(tank.costing.average_cost.round(4)).to eq(BigDecimal("261.9553"))
  end

  it "values dip gains and losses at the current average" do
    move(1_000, "opening", unit_cost: 250)
    entry = TankCosting.new(tank).entries.last
    move(-10, "dip_adjustment")
    loss = tank.costing.entries.last
    expect(loss.value).to eq(-2_500)
    expect(entry.average_after).to eq(250)
  end

  it "reflects later edits to a purchase rate" do
    result = purchase(1_000, 250)
    Purchases::Update.call(purchase: result.record, attributes: { rate_per_litre: 300 }, user: user)
    expect(tank.costing.average_cost).to eq(300)
  end

  it "reports stock value" do
    move(2_000, "opening", unit_cost: 255.5)
    expect(tank.costing.stock_value).to eq(511_000)
  end
end
