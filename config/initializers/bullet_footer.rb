# frozen_string_literal: true

# Hyku turns on Bullet's page footer in development. Bullet adds it after Rack::Deflater has
# compressed the page, which corrupts the response, so any page with a warning shows up blank.
# The warnings still go to the Rails log.
Rails.application.config.after_initialize do
  Bullet.add_footer = false if defined?(Bullet)
end
