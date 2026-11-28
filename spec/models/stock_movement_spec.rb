require "rails_helper"

RSpec.describe StockMovement do
  it { is_expected.to belong_to(:tank) }
  it { is_expected.to belong_to(:created_by).class_name("User").optional }
  it { is_expected.to belong_to(:source).optional }

  it "rejects unknown kinds" do
    expect(build(:stock_movement, kind: "theft")).not_to be_valid
  end

  it "cannot be edited once saved" do
    movement = create(:stock_movement)
    expect { movement.update!(note: "changed") }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end
end
