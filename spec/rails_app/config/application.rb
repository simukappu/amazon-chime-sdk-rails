require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module RailsApp
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    if Rails.version.to_f >= 5.1
      config.load_defaults Rails.version.to_f
    end


    # Configure CORS for public API
    if defined?(Rack::Cors)
      config.middleware.insert_before 0, Rack::Cors do
        allow do
          origins '*'
          resource '/api/v1/public/*', methods: [:get, :delete], headers: :any
        end
      end
    end
  end
end
