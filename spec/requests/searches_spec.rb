require "rails_helper"

RSpec.describe "Searches", type: :request do
  let(:user) { create(:user, :confirmed) }

  let(:owned_search) do
    create(:search, user: user, name: "Manchester apartments")
  end

  let(:other_search) do
    create(:search, name: "London apartments")
  end

  describe "GET /searches" do
    context "when the user is not authenticated" do
      it "redirects to the sign-in page" do
        get searches_path

        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "when the user is authenticated" do
      before do
        sign_in user
      end

      it "returns a successful response" do
        get searches_path

        expect(response).to have_http_status(:ok)
      end

      it "displays searches owned by the user" do
        owned_search

        get searches_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(owned_search.name)
      end

      it "displays searches shared with the user" do
        create(:search_permission, search: other_search, user: user)

        get searches_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(other_search.name)
      end

      it "does not display inaccessible searches" do
        owned_search
        other_search

        get searches_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(owned_search.name)
        expect(response.body).not_to include(other_search.name)
      end
    end
  end

  describe "POST /searches" do
    let(:valid_params) do
      { search: { name: "New apartment search" } }
    end

    let(:invalid_params) do
      { search: { name: "" } }
    end

    context "when the user is not authenticated" do
      it "does not create a search and redirects to the sign-in page" do
        expect {
          post searches_path, params: valid_params
        }.not_to change(Search, :count)

        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "when the user is authenticated" do
      before do
        sign_in user
      end

      context "when params are valid" do
        it "creates a new search with valid parameters" do
          expect {
            post searches_path, params: valid_params
          }.to change(Search, :count).by(1)

          expect(response).to have_http_status(:found)
        end

        it "creates a new search with correct name and user" do
          post searches_path, params: valid_params

          created_search = Search.last

          expect(created_search.name).to eq(valid_params[:search][:name])
          expect(created_search.user).to eq(user)
        end

        it "redirects to the searches page after creation" do
          post searches_path, params: valid_params

          expect(response).to redirect_to(searches_path)
        end
      end

      context "when params are invalid" do
        it "does not create a new search with invalid parameters" do
          expect {
            post searches_path, params: invalid_params
          }.not_to change(Search, :count)

          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context "when params contain an unpermitted user_id" do
        it "assigns ownership to the current user despite the supplied user_id" do
          another_user = create(:user, :confirmed)

          expect {
            post searches_path, params: {
              search: {
                name: "New apartment search",
                user_id: another_user.id
              }
            }
          }.to change(Search, :count).by(1)

          created_search = Search.last

          expect(created_search.user).to eq(user)
          expect(created_search.name).to eq("New apartment search")
          expect(response).to redirect_to(searches_path)
        end
      end
    end
  end

  describe "PATCH /searches/:id" do
    let(:valid_params) do
      { search: { name: "Updated search" } }
    end

    let(:invalid_params) do
      { search: { name: "" } }
    end

    context "when the user is not authenticated" do
      it "does not update the search and redirects to the sign-in page" do
        owned_search

        expect {
          patch search_path(owned_search), params: valid_params
        }.not_to change { owned_search.reload.name }

        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "when the user is authenticated" do
      before do
        sign_in user
      end

      context "when the user owns the search" do
        it "updates the search with valid parameters" do
          owned_search

          expect {
            patch search_path(owned_search), params: valid_params
          }.to change { owned_search.reload.name }
            .from(owned_search.name)
            .to(valid_params[:search][:name])

          expect(response).to redirect_to(searches_path)
        end

        it "does not update the search with invalid parameters" do
          owned_search

          expect {
            patch search_path(owned_search), params: invalid_params
          }.not_to change { owned_search.reload.name }

          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context "when the user is a collaborator on the search" do
        it "does not update the search and redirects to the root path" do
          create(:search_permission, search: other_search, user: user)

          expect {
            patch search_path(other_search), params: valid_params
          }.not_to change { other_search.reload.name }

          expect(response).to redirect_to(root_path)
        end
      end

      context "when the user has no access to the search" do
        it "returns not found and does not update the search" do
          other_search

          expect {
            patch search_path(other_search), params: valid_params
          }.not_to change { other_search.reload.name }
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end
end
