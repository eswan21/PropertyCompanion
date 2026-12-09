require "rails_helper"

RSpec.describe SearchInvitations::CreateService do
  include ActiveSupport::Testing::TimeHelpers

  let(:inviter) { create(:user, :confirmed) }
  let(:search) { create(:search, user: inviter) }
  let(:email) { "invited@example.com" }

  subject(:service) do
    described_class.new(
      search: search,
      inviter: inviter,
      email: email
    )
  end

  let(:mail_delivery) do
    instance_double(ActionMailer::MessageDelivery)
  end

  before do
    allow(mail_delivery).to receive(:deliver_later)

    allow(SearchInvitationMailer)
      .to receive(:new_user_invitation)
      .and_return(mail_delivery)

    allow(SearchInvitationMailer)
      .to receive(:existing_user_invitation)
      .and_return(mail_delivery)
  end

  describe "#call" do
    it "creates a new search invitation" do
      search

      expect {
        service.call
      }.to change(SearchInvitation, :count).by(1)
    end

    it "creates an invitation with the correct attributes" do
      result = service.call

      expect(result.invitation.search).to eq(search)
      expect(result.invitation.invited_by).to eq(inviter)
      expect(result.invitation.email).to eq(email)
    end

    it "returns a successful result" do
      result = service.call

      expect(result.success?).to be true
      expect(result.invitation).to be_persisted
    end

    it "sets the invitation expiration to seven days from now" do
      travel_to Time.zone.local(2024, 6, 1, 12, 0, 0) do
        result = service.call
        expect(result.invitation.expires_at).to eq(7.days.from_now)
      end
    end

    context "when the email is blank" do
      let(:email) { "" }

      it "does not create an invitation" do
        expect {
          service.call
        }.not_to change(SearchInvitation, :count)
      end

      it "returns an unsuccessful result" do
        result = service.call
        expect(result.success?).to be false
        expect(result.invitation).not_to be_persisted
        expect(result.invitation.errors[:email]).to include("can't be blank")
      end

      it "does not send an invitation email" do
        service.call

        expect(SearchInvitationMailer)
          .not_to have_received(:new_user_invitation)

        expect(SearchInvitationMailer)
          .not_to have_received(:existing_user_invitation)

        expect(mail_delivery)
          .not_to have_received(:deliver_later)
      end
    end

    context "when the email already has an invitation for the same search" do
      let!(:existing_invitation) do
        create(:search_invitation,
          search: search,
          invited_by: inviter,
          email: email
        )
      end

      it "does not create a new invitation" do
        expect {
          service.call
        }.not_to change(SearchInvitation, :count)
      end

      it "returns an unsuccessful result with the existing invitation" do
        result = service.call

        expect(result.success?).to be false
        expect(result.invitation).to eq(existing_invitation)
        expect(result.invitation).to be_persisted

        expect(result.invitation.errors[:base])
          .to include("A valid invitation has already been sent to this email.")
      end

      it "does not send an invitation email" do
        service.call

        expect(SearchInvitationMailer)
          .not_to have_received(:new_user_invitation)

        expect(SearchInvitationMailer)
          .not_to have_received(:existing_user_invitation)

        expect(mail_delivery)
          .not_to have_received(:deliver_later)
      end
    end

    context "when the invited user does not exist" do
      it "sends a new user invitation email" do
        result = service.call

        expect(SearchInvitationMailer)
          .to have_received(:new_user_invitation)
          .with(result.invitation)
          .once

        expect(mail_delivery)
          .to have_received(:deliver_later)
          .once

        expect(SearchInvitationMailer)
          .not_to have_received(:existing_user_invitation)
      end
    end

    context "when the invited user already exists" do
      let!(:invited_user) { create(:user, email: email) }

      it "sends an existing user invitation email" do
        result = service.call

        expect(SearchInvitationMailer)
          .to have_received(:existing_user_invitation)
          .with(result.invitation, invited_user)
          .once

        expect(SearchInvitationMailer)
          .not_to have_received(:new_user_invitation)

        expect(mail_delivery)
          .to have_received(:deliver_later)
          .once
      end
    end
  end
end
