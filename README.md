# Property Companion

[![CI](https://github.com/eswan21/PropertyCompanion/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/eswan21/PropertyCompanion/actions/workflows/ci.yml)

Property Companion is a Ruby on Rails app for organising a rental search. Save listings from different sites, compare rent and council tax bands, and keep viewing notes and photos alongside each property. Share a search when you’re looking with someone else.

## What you can do

- Create separate searches and filter listings by status, monthly rent, date added, or date of the latest event.
- Record viewings, notes and photos, and see when a listing was closed or reopened.
- Invite a collaborator by email. Collaborators can add and edit listings and log events. The search owner manages invitations, removes collaborators, and deletes listings or the search.

## Screenshots

![Manchester rental shortlist showing monthly rent, council tax bands, viewing status and priorities](docs/screenshots/property-shortlist.png)

<details>
<summary>See more of the app</summary>

### My searches

![Search dashboard with private and shared searches and counts of open and closed listings](docs/screenshots/my-searches.png)

### Search filters

![Listing filters for status, monthly rent, date added and latest event date](docs/screenshots/search-filters.png)

### Property details

![Northern Quarter Loft details, including monthly rent, council tax band and EPC rating](docs/screenshots/property-details.png)

### Notes and event timeline

![Property notes and a dated timeline of viewings and status changes recorded by two collaborators](docs/screenshots/event-timeline.png)

### Share a search

![Share Search dialog with an email invite field and the current collaborator](docs/screenshots/share-search.png)

</details>

## Try a shared search

1. Sign up as an owner and create a search such as **Manchester two-bed rentals**. Add a listing with a monthly rent and a link.
2. Open the app in another browser profile, create a second account, and confirm it through the local inbox at `/letters`.
3. Invite the second account from the owner’s search. Open the invitation link from the inbox in the second browser profile, then record a viewing and attach a photo.
4. Copy the photo’s direct URL while signed in as the collaborator. Remove the collaborator from the owner’s account and reload that URL in the second browser profile. The photo should no longer be accessible.

## Implementation

- **Application structure.** A service object handles invitation creation and queues email delivery. A query object handles property filtering.
- **Access control.** Pundit scopes searches to their owners and collaborators. Photo requests check the current search permissions before Rails streams the file from Active Storage.
- **Collaboration.** Invitations expire after seven days. Solid Queue delivers invitation emails in the background.
- **Optional Google sign-in.** Set `google_oauth2.client_id` and `google_oauth2.client_secret` in Rails credentials. For local development, edit them with `bin/rails credentials:edit --environment development` and register `http://localhost:3000/users/auth/google_oauth2/callback` as the OAuth redirect URI. The app identifies linked accounts by provider and Google UID, so an email address change preserves the link.
- **Statistics API.** The API-key-protected `GET /api/statistics` endpoint returns JSON statistics and accepts an optional `date` filter in `YYYY-MM-DD` format.
- **Stack.** Rails 8.1, PostgreSQL, Devise, Pundit, Hotwire (Turbo and Stimulus), Tailwind CSS, Active Storage, Solid Queue and Avo for administration.

## Run locally

You’ll need **Ruby 3.3.14**, Bundler, **libvips** for image processing, and access to an existing PostgreSQL server.

```sh
git clone https://github.com/eswan21/PropertyCompanion.git
cd PropertyCompanion
```

### Database connection

Create a `.env.local` file in the project root with the connection details for your PostgreSQL server. Git ignores this file.

```dotenv
PGHOST=127.0.0.1
PGPORT=5432
PGUSER=your_postgres_user
PGPASSWORD='your_postgres_password'
```

Rails loads `.env.local` in development and uses the database names in [`config/database.yml`](config/database.yml). If those databases need to be created, the configured PostgreSQL user needs permission to create them.

### Start the app

Install the gems, prepare the databases, and start Rails with the Tailwind watcher. `bin/dev` installs Foreman if it is missing.

```sh
bin/setup --skip-server
bin/dev
```

In a second terminal, start the worker that delivers invitation emails.

```sh
bin/jobs --mode=async
```

Open the app at `http://localhost:3000` and sign up with an email address. Confirmation messages and invitations appear in the [local inbox](http://localhost:3000/letters).

## Testing

RSpec covers models, authorisation policies, HTTP endpoints, service objects, email delivery, background jobs and browser workflows. The system specs use Capybara and Selenium with Google Chrome in headless mode by default.

Before running the suite, create a `.env.test.local` file in the project root. Set `PGHOST`, `PGPORT`, `PGUSER`, and `PGPASSWORD` for the PostgreSQL server you use for testing. Dotenv loads this file automatically in the test environment, and Rails uses the `property_companion_test` database.

Run these commands from the project root.

```sh
RAILS_ENV=test bin/rails db:test:prepare
RAILS_ENV=test bin/rails tailwindcss:build
bundle exec rspec
```

To watch the system specs run in Chrome:

```sh
SHOW_BROWSER=1 bundle exec rspec spec/system
```

To run the suite without the browser tests:

```sh
bundle exec rspec --exclude-pattern "spec/system/**/*_spec.rb"
```

GitHub Actions runs automated tests, RuboCop, Brakeman, Bundler Audit and Importmap Audit on pull requests and pushes to `main`.
