require "rails_helper"

RSpec.describe "Statistics API", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:token) { ApiKey.issue!(name: "Test API key") }

  let(:api_key) do
    ApiKey.find_by!(token_digest: ApiKey.digest(token))
  end

  let(:headers) do
    { "Authorization" => "Bearer #{token}" }
  end

  describe "GET /api/statistics" do
    context "when the API key is missing" do
      it "returns unauthorized with an error message" do
        get api_statistics_path

        expect(response).to have_http_status(:unauthorized)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("API key is required")
      end
    end

    context "when the API key is invalid" do
      it "returns unauthorized with an error message" do
        get api_statistics_path, headers: {
          "Authorization" => "Bearer invalid_token"
        }

        expect(response).to have_http_status(:unauthorized)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("Invalid API key")
      end
    end

    context "when the API key is inactive" do
      it "returns unauthorized with an error message" do
        api_key.update!(active: false)

        get api_statistics_path, headers: headers

        expect(response).to have_http_status(:unauthorized)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("Invalid API key")
      end

      it "does not update the last_used_at timestamp" do
        fixed_time = Time.zone.local(2026, 12, 3, 12, 0, 0)

        api_key.update!(
          active: false,
          last_used_at: fixed_time - 1.day
        )

        travel_to fixed_time do
          expect {
            get api_statistics_path, headers: headers
          }.not_to change { api_key.reload.last_used_at }
          expect(response).to have_http_status(:unauthorized)
        end
      end
    end

    context "when the authorization format is invalid" do
      it "returns unauthorized with an error message" do
        get api_statistics_path, headers: {
          "Authorization" => "Basic #{token}"
        }

        expect(response).to have_http_status(:unauthorized)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("API key is required")
      end
    end

    context "when the API key is valid" do
      it "returns statistics as JSON" do
        get api_statistics_path, headers: headers

        expect(response).to have_http_status(:ok)
        expect(response.media_type).to eq("application/json")
      end

      it "updates the last_used_at timestamp" do
        fixed_time = Time.zone.local(2026, 12, 3, 12, 0, 0)

        api_key.update!(last_used_at: fixed_time - 1.day)

        travel_to fixed_time do
          get api_statistics_path, headers: headers

          expect(api_key.reload.last_used_at).to eq(Time.current)
          expect(response).to have_http_status(:ok)
        end
      end

      it "returns correct statistics totals" do
        users = create_list(:user, 3)
        search = create(:search, user: users.first)

        properties = create_list(:property, 5, search: search)

        create_list(
          :property_event,
          2,
          property: properties.first,
          creator: users.first
        )

        get api_statistics_path, headers: headers

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["total_users"]).to eq(3)
        expect(json["total_properties"]).to eq(5)
        expect(json["total_notes"]).to eq(2)
      end

      it "returns the correct number of Google OAuth users" do
        puts "Users before: #{User.count}"
        pp User.pluck(:id, :email, :provider)

        create_list(:user, 3)
        create_list(:user, 2, :google_oauth)

        get api_statistics_path, headers: headers

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["total_users"]).to eq(5)
        expect(json["total_signed_in_via_google"]).to eq(2)
      end

      it "returns the last 10 registration emails in descending order" do
        fixed_time = Time.zone.local(2026, 12, 3, 12, 0, 0)

        days = [ 5, 0, 8, 2, 11, 4, 1, 9, 3, 10, 6, 7 ]

        users = days.map do |day|
          create(:user, created_at: fixed_time - day.days)
        end

        expected_emails = users
          .sort_by(&:created_at)
          .reverse
          .first(10)
          .map(&:email)

        get api_statistics_path, headers: headers

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["last_10_registration_emails"]).to eq(expected_emails)
      end

      it "returns statistics filtered by date" do
        date = Date.new(2026, 12, 3)

        start_time = date.in_time_zone.beginning_of_day
        end_time = date.in_time_zone.end_of_day

        previous_user = create(:user, :google_oauth, created_at: start_time - 2.days)

        first_user = create(:user, created_at: start_time)
        last_user = create(:user, :google_oauth, created_at: end_time)

        create(:user, created_at: start_time + 1.day)

        search = create(:search, user: previous_user)

        previous_property = create(:property,
          search: search,
          created_at: start_time - 2.seconds
        )

        current_property = create(:property,
          search: search,
          created_at: start_time
        )

        next_property = create(:property,
          search: search,
          created_at: start_time + 1.day
        )

        create(:property_event,
          property: previous_property,
          creator: previous_user,
          created_at: start_time - 1.second
        )

        create(:property_event,
          property: current_property,
          creator: previous_user,
          created_at: start_time + 1.second
        )

        create(:property_event,
          property: next_property,
          creator: previous_user,
          created_at: start_time + 1.day + 1.second
        )

        get api_statistics_path,
          params: { date: "2026-12-03" },
          headers: headers

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["total_users"]).to eq(2)
        expect(json["total_properties"]).to eq(1)
        expect(json["total_notes"]).to eq(1)
        expect(json["total_signed_in_via_google"]).to eq(1)
        expect(json["last_10_registration_emails"]).to eq([ last_user.email, first_user.email ])
      end

      it "returns bad request when the date is invalid" do
        get api_statistics_path,
          params: { date: "03-12-2026" },
          headers: headers

        json = JSON.parse(response.body)

        expect(response).to have_http_status(:bad_request)
        expect(json["error"]).to eq("Invalid date format. Use YYYY-MM-DD")
      end
    end

    context "when the token digest is used as the API key" do
      it "rejects authentication using the stored digest" do
        get api_statistics_path, headers: {
          "Authorization" => "Bearer #{api_key.token_digest}"
        }

        expect(response).to have_http_status(:unauthorized)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("Invalid API key")
      end
    end
  end
end
