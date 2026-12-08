require "rails_helper"

RSpec.describe Search, type: :model do
  subject(:search) { create(:search) }

  describe "#open_properties_count" do
    it "returns zero when there are no properties" do
      expect(search.open_properties_count).to eq(0)
    end

    it "returns zero when all properties are closed" do
      create_list(:property, 2, :closed, search: search)

      expect(search.open_properties_count).to eq(0)
    end

    it "counts only open properties when both statuses exist" do
      create_list(:property, 2, :open, search: search)
      create_list(:property, 3, :closed, search: search)

      expect(search.open_properties_count).to eq(2)
    end

    it "does not count properties belonging to another search" do
      other_search = create(:search)
      create_list(:property, 2, :open, search: other_search)
      create_list(:property, 3, :open, search: search)

      expect(search.open_properties_count).to eq(3)
    end
  end

  describe "#closed_properties_count" do
    it "returns zero when there are no properties" do
      expect(search.closed_properties_count).to eq(0)
    end

    it "returns zero when all properties are open" do
      create_list(:property, 2, :open, search: search)

      expect(search.closed_properties_count).to eq(0)
    end

    it "counts only closed properties when both statuses exist" do
      create_list(:property, 2, :open, search: search)
      create_list(:property, 3, :closed, search: search)

      expect(search.closed_properties_count).to eq(3)
    end

    it "does not count properties belonging to another search" do
      other_search = create(:search)
      create_list(:property, 2, :closed, search: other_search)
      create_list(:property, 3, :closed, search: search)

      expect(search.closed_properties_count).to eq(3)
    end
  end

  describe "shared_users" do
    it "returns no users when there are no permissions" do
      expect(search.shared_users).to be_empty
    end

    it "returns all users with permissions for the search" do
      user1 = create(:user)
      user2 = create(:user)
      create(:search_permission, search: search, user: user1)
      create(:search_permission, search: search, user: user2)

      expect(search.shared_users).to contain_exactly(user1, user2)
    end

    it "does not include users with permissions for another search" do
      other_search = create(:search)
      user1 = create(:user)
      user2 = create(:user)
      create(:search_permission, search: other_search, user: user1)
      create(:search_permission, search: search, user: user2)

      expect(search.shared_users).to contain_exactly(user2)
    end

    it "does not automatically include the search owner" do
      owner = search.user
      shared_user = create(:user)

      create(:search_permission, search: search, user: shared_user)

      expect(search.shared_users).to contain_exactly(shared_user)
      expect(search.shared_users).not_to include(owner)
    end
  end
end
