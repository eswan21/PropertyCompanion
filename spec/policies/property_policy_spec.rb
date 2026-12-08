require "rails_helper"

RSpec.describe PropertyPolicy, type: :policy do
  let(:owner) { create(:user) }
  let(:collaborator) { create(:user) }
  let(:stranger) { create(:user) }

  let(:search) { create(:search, user: owner) }
  let(:property) { create(:property, search: search) }

  subject(:policy) { described_class.new(user, property) }

  shared_examples "owner or collaborator action" do |action|
    context "when the user is the owner" do
      let(:user) { owner }

      it "allows access" do
        expect(policy.public_send(action)).to be true
      end
    end

    context "when the user is a collaborator" do
      let(:user) { collaborator }

      it "allows access" do
        create(:search_permission, search: search, user: collaborator)

        expect(policy.public_send(action)).to be true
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
    it_behaves_like "owner or collaborator action", :show?
  end

  describe "#create?" do
    let(:property) { build(:property, search: search) }

    it_behaves_like "owner or collaborator action", :create?
  end

  describe "#update?" do
    it_behaves_like "owner or collaborator action", :update?
  end

  describe "#destroy?" do
    context "when the user is the owner" do
      let(:user) { owner }

      it "allows access" do
        expect(policy.destroy?).to be true
      end
    end

    context "when the user is a collaborator" do
      let(:user) { collaborator }

      it "denies access" do
        create(:search_permission, search: search, user: collaborator)

        expect(policy.destroy?).to be false
      end
    end

    context "when the user is a stranger" do
      let(:user) { stranger }

      it "denies access" do
        expect(policy.destroy?).to be false
      end
    end

    context "when the user is a guest" do
      let(:user) { nil }

      it "denies access" do
        expect(policy.destroy?).to be false
      end
    end
  end
end
