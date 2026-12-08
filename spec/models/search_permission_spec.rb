require "rails_helper"

RSpec.describe SearchPermission, type: :model do
  describe "validations" do
    describe "uniqueness" do
      let(:search_permission) { create(:search_permission) }
      it "is not valid with a duplicate user and search combination" do
        duplicate_search_permission = build(
          :search_permission,
          user: search_permission.user,
          search: search_permission.search
        )

        expect(duplicate_search_permission).not_to be_valid
        expect(duplicate_search_permission.errors.of_kind?(:user_id, :taken)).to be true
      end

      it "allows the same user to have permissions for different searches" do
        other_search = create(:search)
        other_search_permission = build(
          :search_permission,
          user: search_permission.user,
          search: other_search
        )

        expect(other_search_permission).to be_valid
      end

      it "allows different users to have permissions for the same search" do
        other_user = create(:user)
        other_search_permission = build(
          :search_permission,
          user: other_user,
          search: search_permission.search
        )

        expect(other_search_permission).to be_valid
      end
    end
  end
end
