# frozen_string_literal: true

# config valid for current version and patch releases of Capistrano
lock '~> 3.20.1'

set :rbenv_path, '~/.rbenv'
# Use the version from this repo's .ruby-version file. This version must be installed on the server.
set :rbenv_ruby_version, File.read(File.expand_path('../.ruby-version', __dir__)).strip

# Default value for default_env is {}
set :default_env, NODE_ENV: 'production', RBENV_VERSION: fetch(:rbenv_ruby_version)

set :remote_user, 'ldpdserv'
set :application, 'dlc'
set :repo_url, 'git@github.com:cul/ldpd-dcv.git'
set :deploy_name, "#{fetch(:application)}_#{fetch(:stage)}"
# used to run rake db:migrate, etc
set :rails_env, fetch(:deploy_name)

# Default deploy_to directory is /var/www/my_app_name
set :deploy_to, "/opt/passenger/#{fetch(:deploy_name)}"

# Default value for :linked_files is []
append  :linked_files,
        'config/dlc.yml',
        'config/master.key',
        'config/database.yml',
        'config/solr.yml',
        'config/fedora.yml',
        'config/redis.yml',
        'config/resque.yml'

# Default value for linked_dirs is []
append :linked_dirs, 'log', 'tmp/pids'

set :passenger_restart_with_touch, true

# Default value for keep_releases is 5
set :keep_releases, 3

# Set default log level (which can be overridden by other environments)
set :log_level, :info

# NVM Setup, for selecting the correct node version
# NOTE: This NVM configuration MUST be configured before the rbenv setup steps so that the
# resulting command is: nvm exec <alias> ~/.rbenv/bin/rbenv exec <command>
set :nvm_node_version, fetch(:deploy_name) # This NVM alias must exist on the server
[:rake, :node, :npm, :yarn].each do |command_to_prefix|
  SSHKit.config.command_map.prefix[command_to_prefix].push("nvm exec #{fetch(:nvm_node_version)}")
end

# rbenv setup, for selecting the correct ruby version
[:rake, :gem, :bundle, :ruby].each do |command_to_prefix|
  SSHKit.config.command_map.prefix[command_to_prefix].push("#{fetch(:rbenv_path)}/bin/rbenv exec")
end

# Default branch is :master
# ask :branch, `git rev-parse --abbrev-ref HEAD`.chomp

# Default value for :scm is :git
# set :scm, :git

# Default value for :format is :airbrussh
# set :format, :airbrussh

# You can configure the Airbrussh format using :format_options.
# These are the defaults.
# set :format_options, command_output: true, log_file: "log/capistrano.log", color: :auto, truncate: :auto

# Default value for :pty is false
# set :pty, true

# Default value for local_user is ENV['USER']
# set :local_user, -> { `git config user.name`.chomp }

# Uncomment the following to require manually verifying the host key before first deploy.
# set :ssh_options, verify_host_key: :secure

# after 'deploy:finished', 'dlc:restart_resque_workers'

# namespace :dlc do
#   desc 'Restart the resque workers'
#   task :restart_resque_workers do
#     on roles(:web) do
#       within release_path do
#         with rails_env: fetch(:rails_env) do
#           resque_restart_err_and_out_log = './log/resque_restart_err_and_out.log'
#           # With Ruby > 3.0, we need to redirect stdout and stderr to a file, otherwise
#           # capistrano hangs on this task (waiting for more output).
#           execute :rake, 'resque:restart_workers', '>', resque_restart_err_and_out_log, '2>&1'
#           # Show the restart log output
#           execute :cat, resque_restart_err_and_out_log
#         end
#       end
#     end
#   end
# end
