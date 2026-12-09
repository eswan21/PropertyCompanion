require "rails_helper"

RSpec.describe SearchInvitations::CreateService do
  include ActiveJob::TestHelper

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

  before do
    clear_enqueued_jobs
    clear_performed_jobs
    ActionMailer::Base.deliveries.clear
  end

  describe "#call" do
    context "when the invited user does not exist" do
      it "enqueues a new user invitation email" do
        search

        expect {
          service.call
        }.to have_enqueued_mail(
          SearchInvitationMailer,
          :new_user_invitation
        ).once
      end

      it "delivers the invitation email when the enqueued job is performed" do
        search

        expect {
          perform_enqueued_jobs do
            service.call
          end
        }.to change { ActionMailer::Base.deliveries.count }.by(1)

        mail = ActionMailer::Base.deliveries.last

        expect(mail.to).to eq([ email ])
        expect(mail.subject).to include("invited you to Property Companion")
      end
    end

    context "when the invited user already exists" do
      let!(:invited_user) { create(:user, :confirmed, email: email) }

      it "enqueues an existing user invitation email" do
        search

        expect {
          service.call
        }.to have_enqueued_mail(
          SearchInvitationMailer,
          :existing_user_invitation
        ).once
      end
    end

    context "when the email is blank" do
      let(:email) { "" }

      it "does not enqueue any invitation emails" do
        search

        expect {
          service.call
        }.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
      end
    end
  end
end
