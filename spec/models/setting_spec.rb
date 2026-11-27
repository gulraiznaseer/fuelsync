require "rails_helper"

RSpec.describe Setting do
  subject { build(:setting) }

  it { is_expected.to belong_to(:company).optional }
  it { is_expected.to validate_inclusion_of(:key).in_array(Setting::DEFINITIONS.keys) }
  it { is_expected.to validate_presence_of(:value) }

  describe ".get" do
    let(:company) { create(:company) }

    it "falls back to the built-in default" do
      expect(Setting.get(:low_stock_percent, company: company)).to eq("20")
    end

    it "uses the platform default over the built-in default" do
      create(:setting, key: "low_stock_percent", value: "25")
      expect(Setting.get(:low_stock_percent, company: company)).to eq("25")
    end

    it "uses the company override over the platform default" do
      create(:setting, key: "low_stock_percent", value: "25")
      create(:setting, company: company, key: "low_stock_percent", value: "30")

      expect(Setting.get(:low_stock_percent, company: company)).to eq("30")
      expect(Setting.get(:low_stock_percent, company: create(:company))).to eq("25")
    end

    it "raises for unknown keys" do
      expect { Setting.get(:nope) }.to raise_error(ArgumentError)
    end
  end

  describe "value validation" do
    it "rejects an invalid time zone" do
      expect(build(:setting, key: "time_zone", value: "Mars/Base")).not_to be_valid
    end

    it "rejects a low stock percent outside 1..99" do
      expect(build(:setting, key: "low_stock_percent", value: "0")).not_to be_valid
      expect(build(:setting, key: "low_stock_percent", value: "abc")).not_to be_valid
    end

    it "rejects an unsupported date format" do
      expect(build(:setting, key: "date_format", value: "%m/%d/%Y")).not_to be_valid
    end
  end

  describe ".save_all" do
    let(:company) { create(:company) }

    it "creates, updates and removes overrides" do
      Setting.save_all({ "low_stock_percent" => "30", "currency_symbol" => "PKR" }, company: company)
      expect(Setting.get(:currency_symbol, company: company)).to eq("PKR")

      Setting.save_all({ "currency_symbol" => "" }, company: company)
      expect(Setting.get(:currency_symbol, company: company)).to eq("Rs")
      expect(Setting.get(:low_stock_percent, company: company)).to eq("30")
    end

    it "saves nothing when one value is invalid" do
      expect {
        Setting.save_all({ "currency_symbol" => "PKR", "low_stock_percent" => "500" }, company: company)
      }.to raise_error(ActiveRecord::RecordInvalid)
      expect(company.settings).to be_empty
    end
  end
end
