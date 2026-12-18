# frozen_string_literal: true

# Set resque to log to a file (MonoLogger is Resque's own logger class and is safe to use in signal handlers)
Resque.logger = MonoLogger.new(Rails.root.join('log', "#{Rails.env}_resque.log"))
# Match the Rails logger level
Resque.logger.level = Rails.logger.level

redis_config = Rails.application.config_for(:redis)

# Apply the connection settings to resque. The namespace isn't a Redis connection option, so it's set below instead.
Resque.redis = redis_config.except(:namespace)
# Set the namespace
Resque.redis.namespace = "Resque:#{redis_config[:namespace]}"
