require "rails_helper"

RSpec.describe SearchInvitationMailer, type: :mailer do
  let(:inviter) do
    create(:user, :confirmed, name: "Alice")
  end

  let(:search) do
    create(:search, user: inviter, name: "Manchester apartment search")
  end

  let(:invitation) do
    create(
      :search_invitation,
      search: search,
      invited_by: inviter
    )
  end

  describe "#new_user_invitation" do
    let(:document) { Nokogiri::HTML(mail.body.decoded) }

    let(:registration_link) do
      document.css("a").find do |link|
        link.text.strip == "Create Account"
      end
    end

    let(:registration_uri) do
      URI.parse(registration_link["href"])
    end

    let(:query_params) do
      URI.decode_www_form(registration_uri.query).to_h
    end

    subject(:mail) do
      described_class.new_user_invitation(invitation)
    end

    it "sets the correct recipient" do
      expect(mail.to).to eq([ invitation.email ])
    end

    it "sets the correct sender" do
      expect(mail.from).to eq([ "from@example.com" ])
    end

    it "sets the correct subject" do
      expect(mail.subject).to eq("Alice invited you to Property Companion")
    end

    it "includes the inviter's name in the email body" do
      expect(mail.body.decoded).to include("Alice")
    end

    it "includes the search name in the email body" do
      expect(mail.body.decoded).to include("Manchester apartment search")
    end

    it "includes an account creation link" do
      expect(registration_link).to be_present
    end

    it "renders an HTML email" do
      expect(mail.mime_type).to eq("text/html")
    end

    it "links to the registration page" do
      expect(registration_uri.path).to eq("/users/sign_up")
    end

    it "includes the invitation token in the registration link" do
      expect(query_params["invitation_token"]).to eq(invitation.token)
    end

    context "when the inviter has no name" do
      let(:inviter) do
        create(:user, :confirmed,
          name: nil,
          email: "alice@example.com"
        )
      end

      it "uses the inviter's email in the subject" do
        expect(mail.subject).to eq("alice@example.com invited you to Property Companion")
      end

      it "uses the inviter's email in the email body" do
        expect(mail.body.decoded).to include("alice@example.com")
      end
    end
  end

  describe "#existing_user_invitation" do
    let(:invited_user) do
      create(:user, :confirmed,
        name: "Bob",
        email: invitation.email
      )
    end

    subject(:mail) do
      described_class.existing_user_invitation(
        invitation,
        invited_user
      )
    end

    let(:document) { Nokogiri::HTML(mail.body.decoded) }

    let(:sign_in_link) do
      document.css("a").find do |link|
        link.text.strip == "Accept Invitation"
      end
    end

    let(:sign_in_uri) do
     URI.parse(sign_in_link["href"])
   end

    let(:query_params) do
      URI.decode_www_form(sign_in_uri.query).to_h
    end

    it "sets the correct recipient" do
      expect(mail.to).to eq([ invitation.email ])
    end

    it "sets the correct sender" do
      expect(mail.from).to eq([ "from@example.com" ])
    end

    it "sets the correct subject" do
      expect(mail.subject).to eq("Alice invited you to collaborate on Manchester apartment search")
    end

    it "includes the inviter's name in the email body" do
      expect(mail.body.decoded).to include("Alice")
    end

    it "includes the recipient's name in the email body" do
      expect(mail.body.decoded).to include("Bob")
    end

    it "includes the name of search in the email body" do
      expect(mail.body.decoded).to include("Manchester apartment search")
    end

    it "includes an link to accept invitation" do
      expect(sign_in_link).to be_present
    end

    it "links to the sign in page" do
      expect(sign_in_uri.path).to eq("/users/sign_in")
    end

    it "includes the invitation token in the sign in link" do
      expect(query_params["invitation_token"]).to eq(invitation.token)
    end

    it "renders an HTML email" do
      expect(mail.mime_type).to eq("text/html")
    end

    context "when the inviter has no name" do
      let(:inviter) do
         create(:user, :confirmed,
           name: nil,
           email: "alice@example.com"
         )
       end

      it "uses the inviter's email in the subject" do
        expect(mail.subject).to eq("alice@example.com invited you to collaborate on Manchester apartment search")
      end

      it "uses the inviter's email in the email body" do
        expect(mail.body.decoded).to include("alice@example.com")
      end
    end

    context "when the invited user has no name" do
      let(:invited_user) do
        create(:user, :confirmed,
          name: nil,
          email: "bob@example.com"
        )
      end

      it "uses the invited user's email in the email body" do
        expect(mail.body.decoded).to include(invited_user.email)
      end
    end
  end
end
