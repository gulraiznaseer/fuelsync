class Current < ActiveSupport::CurrentAttributes
  attribute :session, :company
  delegate :user, to: :session, allow_nil: true
end
