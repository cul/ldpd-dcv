# frozen_string_literal: true

# A basic job for checking that Resque is working. It logs a message, waits one second and then finishes.
class ExampleJob < ApplicationJob
  queue_as :example

  def perform
    Rails.logger.info('ExampleJob: running')
    sleep 1
  end
end
