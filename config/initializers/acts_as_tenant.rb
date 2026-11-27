ActsAsTenant.configure do |config|
  # Super admins work without a tenant (read-only across companies), so a tenant is not mandatory.
  config.require_tenant = false
end
