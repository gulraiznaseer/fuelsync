# Returned by every service object.
Result = Data.define(:success, :record, :errors) do
  def self.ok(record) = new(success: true, record: record, errors: [])
  def self.fail(record, errors) = new(success: false, record: record, errors: Array(errors))

  def success? = success
  def failure? = !success
end
