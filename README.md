# Property Companion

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

## Run locally

You’ll need **Ruby 3.3.14**, Bundler, and PostgreSQL. Run the commands from the directory containing `Gemfile`.

If you already have a local PostgreSQL server, make sure your database user can create databases. For a fresh setup with Docker, start PostgreSQL 16 on a loopback port and use the following development credentials in the same terminal as Rails.

```sh
docker run -d --name property-companion-postgres \
  -e POSTGRES_PASSWORD=local-dev-password \
  -p 127.0.0.1:5453:5432 \
  postgres:16

until docker exec property-companion-postgres pg_isready -h 127.0.0.1 -U postgres; do sleep 1; done

export PGHOST=127.0.0.1 PGPORT=5453 PGUSER=postgres PGPASSWORD=local-dev-password
```

Install the gems, prepare the databases, and start Rails with the Tailwind watcher. `bin/dev` installs Foreman if it is missing.

```sh
bin/setup --skip-server
bin/dev
```

In a second terminal, use the same PostgreSQL environment variables if you chose Docker, then start the worker that delivers invitation emails.

```sh
bin/jobs --mode=async
```

Open [the app](http://localhost:3000), sign up with an email address, and open the confirmation message in [the local inbox](http://localhost:3000/letters). Invitations appear in the same inbox. Email and password sign-in works with the local setup above.

### Optional Google sign-in

Register `http://localhost:3000/users/auth/google_oauth2/callback` as the OAuth redirect URI for a Google web application client. Use `bin/rails credentials:edit --environment development` to add your own credentials.

```yaml
google_oauth2:
  client_id: your-client-id
  client_secret: your-client-secret
```

Keep the development credentials key out of Git.

## Try a shared search

1. Sign up as an owner and create a search such as **Manchester two-bed rentals**. Add a listing with a monthly rent and a link.
2. Open the app in another browser profile, create a second account, and confirm it through the local inbox.
3. Invite the second account from the owner’s search. Open the invitation link from the inbox in the second browser profile, then record a viewing and attach a photo.
4. Copy the photo’s direct URL while signed in as the collaborator. Remove the collaborator from the owner’s account and reload that URL in the second browser profile. The photo should no longer be accessible.

## Implementation

- **Access control.** Pundit scopes searches to their owners and collaborators. Photo requests check the current search permissions before Rails streams the file from Active Storage.
- **Collaboration.** Invitations expire after seven days. Solid Queue delivers invitation emails in the background.
- **Google sign-in.** Linked accounts are looked up by provider and Google UID, so changing a Google email address does not break an existing link.
- **Stack.** Rails 8.1, PostgreSQL, Devise, Pundit, Hotwire (Turbo and Stimulus), Tailwind CSS, Active Storage, Solid Queue and Avo for administration.
