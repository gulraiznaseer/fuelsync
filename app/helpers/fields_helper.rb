module FieldsHelper
  INPUT_CLASSES = "block w-full rounded-md border border-gray-300 px-3 py-2 text-sm shadow-sm focus:border-sky-500 focus:ring-1 focus:ring-sky-500 focus:outline-none".freeze

  # Renders label + input + errors. `as:` is a FormBuilder method (text_field, number_field, select, ...).
  def form_field(form, attribute, as: :text_field, label: nil, hint: nil, choices: nil, **options)
    errors = form.object&.errors&.full_messages_for(attribute) || []
    input_options = { class: INPUT_CLASSES }.merge(options)

    input =
      case as
      when :select then form.select(attribute, choices, { include_blank: options.delete(:include_blank) }, input_options.except(:include_blank))
      when :check_box then form.check_box(attribute, class: "h-4 w-4 rounded border-gray-300 text-sky-600")
      else form.public_send(as, attribute, input_options)
      end

    tag.div(class: "space-y-1") do
      safe_join([
        form.label(attribute, label, class: "block text-sm font-medium text-gray-700"),
        input,
        (tag.p(hint, class: "text-xs text-gray-500") if hint),
        *errors.map { |msg| tag.p(msg, class: "text-xs text-red-600") }
      ].compact)
    end
  end
end
