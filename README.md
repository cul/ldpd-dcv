# DLC

The Digital Library Collections application at the Columbia University Libraries.

# Setup

- Clone this repository
- `cd` to the repository directory on your computer
- Check out the correct branch (`git checkout 2.x`)
- Copy template files: `./bin/copy-config-template-files`
- Make sure you have the correct version of Ruby installed and that it is active (see `.ruby-version` file)
- Make sure you have the correct version of NodeJS installed and that it is active (see `.nvmrc` file)
- `bundle install`
- `npm install`
- `bundle exec rails db:migrate`
- `bundle exec rails dlc:setup:sample_subsites`
- `bundle exec rails dlc:setup:sample_users`

# Running the app (during development)

First, start Docker on your computer.

Then start the Docker Compose services for this application (Solr, Redis, and Fedora) by running: `npm run docker-development-up`

The first time (or any time you want to reset your local data), load the fixture Solr documents into Solr: `bundle exec rails dlc:index:fixtures clear=true`
(See `spec/fixtures/solr_docs/README.md`. To load a different directory of exported documents, add `dir=/path/to/directory`.)

Then open two windows/tabs/panels:

Terminal 1: `npm run start:dev` # Run the vite server
Terminal 2: `rails s` # Run the rails server

Then visit: `http://localhost:3000`

Start the Resque workers to run background jobs: `bin/rails resque:start_workers`

The Resque web interface (`http://localhost:3000/resque`) and the admin pages (`/admin`) are only available to admin users with `is_admin` set. The `adminuser` sample user is an admin.

# Stopping the app (during development)

Stop the vite server and rails server processes, stop any Resque workers with `bin/rails resque:stop_workers`, and then stop the Docker Compose services.

You can stop the Docker Compose services by running `npm run docker-development-stop` (to stop) or `npm run docker-development-down` (to stop AND destroy the containers).

# Running the tests

Run the RSpec test suite with: `bundle exec rspec`

The specs do not need Solr or any other Docker Compose service to be running.
