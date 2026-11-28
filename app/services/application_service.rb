class ApplicationService
  # Raise inside a transaction to roll back and return a failed Result with this message.
  class Failure < StandardError; end

  def self.call(...) = new(...).call

  private

  # Runs the block in a transaction and turns expected failures into a failed Result.
  def with_transaction(record)
    ApplicationRecord.transaction { yield }
  rescue Tank::StockError, Failure => e
    record.errors.add(:base, e.message)
    Result.fail(record, record.errors.full_messages)
  rescue ActiveRecord::RecordInvalid => e
    Result.fail(record, e.record.errors.full_messages)
  rescue ActiveRecord::RecordNotUnique
    record.errors.add(:base, "This record already exists")
    Result.fail(record, record.errors.full_messages)
  end
end
