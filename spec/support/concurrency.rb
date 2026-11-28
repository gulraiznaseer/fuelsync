# For specs that need real commits across threads (row-locking tests).
# Tag a group with `concurrency: true`: it runs outside the test transaction and
# truncates all tables afterwards.
RSpec.configure do |config|
  config.around(:each, :concurrency) do |example|
    self.use_transactional_tests = false
    example.run
  ensure
    tables = ActiveRecord::Base.connection.tables - %w[schema_migrations ar_internal_metadata]
    ActiveRecord::Base.connection.execute("TRUNCATE #{tables.join(', ')} RESTART IDENTITY CASCADE")
  end
end

module ConcurrencyHelpers
  # Runs the block in `count` threads that start at the same moment; returns their results.
  def run_in_parallel(count)
    gate = Queue.new
    threads = Array.new(count) do |i|
      Thread.new do
        gate.pop
        ActiveRecord::Base.connection_pool.with_connection { yield(i) }
      end
    end
    count.times { gate << true }
    threads.map(&:value)
  end
end

RSpec.configure { |c| c.include ConcurrencyHelpers }
