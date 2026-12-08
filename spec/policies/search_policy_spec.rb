require "rails_helper"

RSpec.describe SearchPolicy, type: :policy do
  let(:owner) { create(:user) }
  let(:collaborator) { create(:user) }
  let(:stranger) { create(:user) }

  let(:search) { create(:search, user: owner) }
  subject(:policy) { described_class.new(user, search) }

  shared_examples "owner-only action" do |action|
    context "when the user is the owner" do
      let(:user) { owner }

      it "allows access" do
        expect(policy.public_send(action)).to be true
      end
    end

    context "when the user is a collaborator" do
      let(:user) { collaborator }

      it "denies access" do
        create(:search_permission, search: search, user: collaborator)

        expect(policy.public_send(action)).to be false
      end
    end

    context "when the user is a stranger" do
      let(:user) { stranger }

      it "denies access" do
        expect(policy.public_send(action)).to be false
      end
    end

    context "when the user is a guest" do
      let(:user) { nil }

      it "denies access" do
        expect(policy.public_send(action)).to be false
      end
    end
  end

  describe "#show?" do
    context "when the user is the owner" do
      let(:user) { owner }

      it "allows access" do
        expect(policy.show?).to be true
      end
    end

    context "when the user is a collaborator" do
      let(:user) { collaborator }

      it "allows access" do
        create(:search_permission, search: search, user: collaborator)

        expect(policy.show?).to be true
      end
    end

    context "when the user is a stranger" do
      let(:user) { stranger }

      it "denies access" do
        expect(policy.show?).to be false
      end
    end

    context "when the user is a guest" do
      let(:user) { nil }

      it "denies access" do
        expect(policy.show?).to be false
      end
    end
  end

  describe "#update?" do
    it_behaves_like "owner-only action", :update?
  end

  describe "#destroy?" do
    it_behaves_like "owner-only action", :destroy?
  end

  describe "#share?" do
    it_behaves_like "owner-only action", :share?
  end

  describe "#create?" do
    let(:search) { build(:search) }

    context "when the user is authenticated" do
      let(:user) { create(:user) }

      it "allows creation" do
        expect(policy.create?).to be true
      end
    end

    context "when the user is a guest" do
      let(:user) { nil }

      it "denies creation" do
        expect(policy.create?).to be false
      end
    end
  end

  describe "Scope#resolve" do
    let(:user) { create(:user) }
    let(:owned_search) { create(:search, user: user) }
    let(:other_search) { create(:search) }

    subject(:resolved_scope) do
      described_class::Scope.new(user, Search).resolve
    end

    it "includes searches owned by the user" do
      expect(resolved_scope).to contain_exactly(owned_search)
    end

    it "includes searches shared with the user" do
      create(:search_permission, search: other_search, user: user)

      expect(resolved_scope).to contain_exactly(other_search)
    end

    it "excludes searches not owned or shared with the user" do
      create(:search)

      expect(resolved_scope).to contain_exactly(owned_search)
    end

    it "does not duplicate searches with multiple permissions" do
      create_list(:search_permission, 2, search: owned_search)

      expect(resolved_scope).to contain_exactly(owned_search)
    end

    it "returns an empty scope when the user has no accessible searches" do
      create_list(:search, 3)

      expect(resolved_scope).to be_empty
    end
  end
end
