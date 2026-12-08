require "rails_helper"

RSpec.describe "Properties", type: :request do
  let(:user) { create(:user, :confirmed) }
  let(:owned_search) { create(:search, user: user) }
  let(:other_search) { create(:search) }

  let(:owned_property) do
    create(:property, search: owned_search)
  end

  let(:other_property) do
    create(:property, search: other_search)
  end

  describe "DELETE /searches/:search_id/properties/:id" do
    context "when the user is not authenticated" do
      it "declines for guests deleting a property and redirects to the sign-in page" do
        owned_property

        expect {
          delete search_property_path(owned_search, owned_property)
        }.not_to change(Property, :count)

        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "when the user is authenticated" do
      before do
        sign_in user
      end

      it "allows the owner to delete a property" do
        owned_property

        expect {
          delete search_property_path(owned_search, owned_property)
        }.to change(Property, :count).by(-1)

        expect(Property).not_to exist(owned_property.id)
        expect(response).to redirect_to(search_path(owned_search))
      end

      it "does not allow a collaborator to delete the property" do
        create(:search_permission, search: other_search, user: user)
        other_property

        expect {
          delete search_property_path(other_search, other_property)
        }.not_to change(Property, :count)

        expect(Property).to exist(other_property.id)
        expect(response).to redirect_to(root_path)
      end

      it "returns not found and does not delete an inaccessible property" do
        other_property

        expect {
          delete search_property_path(other_search, other_property)
        }.not_to change(Property, :count)

        expect(Property).to exist(other_property.id)
        expect(response).to have_http_status(:not_found)
      end

      it "returns not found when the property belongs to a different search" do
        owned_property
        other_property

        expect {
          delete search_property_path(owned_search, other_property)
        }.not_to change(Property, :count)

        expect(Property).to exist(owned_property.id)
        expect(Property).to exist(other_property.id)
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
