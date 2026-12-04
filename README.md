# DLC

The Digital Library Collections application at the Columbia University Libraries.

# Setup

- `bundle install`
- `npm install`
- `npm run docker-setup`
- `bundle exec rails db:migrate`
- `bundle exec rails db:seed`

# Running the app (for development)

First, start Docker on your computer.

Then start the Docker services for this application (Solr, Redis, and Fedora) by running: `npm run docker-development`

Then open two windows/tabs/panels:

Terminal 1: `npm run start:dev` # Run the vite server
Terminal 2: `rails s` # Run the rails server

Then visit: `http://localhost:3000`
