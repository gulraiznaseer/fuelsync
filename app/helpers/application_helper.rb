module ApplicationHelper
  include Pagy::Frontend

  def money(amount)
    return "—" if amount.nil?

    "#{Setting.get(:currency_symbol)} #{number_with_delimiter(format('%.2f', amount))}"
  end

  def litres(amount)
    return "—" if amount.nil?

    "#{number_with_delimiter(format('%.2f', amount))} L"
  end

  def fmt_date(value)
    value&.strftime(Setting.get(:date_format))
  end

  def fmt_time(value)
    value && "#{fmt_date(value)} #{value.strftime('%I:%M %p')}"
  end

  def status_badge(active, on: "Active", off: "Inactive")
    classes = active ? "bg-emerald-100 text-emerald-800" : "bg-gray-200 text-gray-700"
    tag.span(active ? on : off, class: "inline-flex rounded-full px-2 py-0.5 text-xs font-medium #{classes}")
  end

  def nav_link(label, path)
    active = current_page?(path) || (path != root_path && request.path.start_with?(path))
    classes = active ? "bg-slate-800 text-white" : "text-slate-300 hover:bg-slate-800 hover:text-white"
    link_to label, path, class: "block rounded-md px-3 py-2 text-sm font-medium #{classes}"
  end

  def role_label(role)
    role.to_s.humanize.titleize
  end
end
