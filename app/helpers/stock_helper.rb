module StockHelper
  # Tanks the user can use, grouped by station, for <select>.
  def tank_choices(selected = nil)
    tanks = Tank.accessible_by(current_ability).active.includes(:station, :fuel_type).order("stations.name", :label).references(:station)
    grouped_options_for_select(tanks.group_by { |t| t.station.name }.transform_values { |list| list.map { |t| [ t.name, t.id ] } }, selected)
  end

  def station_choices
    Station.accessible_by(current_ability).active.ordered.pluck(:name, :id)
  end

  def multi_station?
    station_choices.size > 1
  end

  def stock_bar(tank)
    low = tank.low_stock?
    color = low ? "bg-red-500" : "bg-emerald-500"
    tag.div(class: "w-full") do
      tag.div(class: "h-2 w-full rounded-full bg-gray-200") do
        tag.div(class: "h-2 rounded-full #{color}", style: "width: #{tank.fill_percent.clamp(0, 100)}%")
      end +
        tag.div(class: "mt-1 flex justify-between text-xs #{low ? 'text-red-700 font-medium' : 'text-gray-500'}") do
          tag.span("#{tank.fill_percent}%#{' · Low stock' if low}") + tag.span("#{litres(tank.current_stock_litres)} / #{litres(tank.capacity_litres)}")
        end
    end
  end

  def signed_litres(value)
    value = value.to_d
    css = value.negative? ? "text-red-700" : (value.positive? ? "text-emerald-700" : "text-gray-500")
    tag.span("#{'+' if value.positive?}#{litres(value)}", class: css)
  end

  def movement_kind_label(kind)
    { "dip_adjustment" => "Dip adjustment", "tank_return" => "Tank return" }.fetch(kind, kind.humanize)
  end

  def date_filter(path, extra: nil)
    render "shared/date_filter", path: path, extra: extra
  end
end
