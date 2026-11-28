module ShiftsHelper
  def shift_status_badge(shift)
    shift.open? ? status_badge(true, on: "Open") : status_badge(false, off: "Closed")
  end

  def cash_difference_label(difference)
    difference = difference.to_d
    return tag.span("Matched", class: "text-emerald-700") if difference.zero?
    return tag.span("Short #{money(-difference)}", class: "font-semibold text-red-700") if difference.negative?

    tag.span("Excess #{money(difference)} (kept by attendant)", class: "font-semibold text-amber-700")
  end

  def nozzle_choices_for(shift)
    shift.nozzle_readings.includes(nozzle: [ :pump, { tank: :fuel_type } ]).sort_by { |r| r.nozzle.name }.map do |reading|
      [ "#{reading.nozzle.name} · #{money(reading.rate_per_litre)}/L", reading.nozzle_id, { data: { rate: reading.rate_per_litre.to_s } } ]
    end
  end
end
