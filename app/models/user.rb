class User < ApplicationRecord
  class GoogleSignInError < StandardError; end

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable,
         :omniauthable, omniauth_providers: [ :google_oauth2 ]

  has_many :searches, dependent: :destroy

  has_many :search_permissions, dependent: :destroy
  has_many :shared_searches, through: :search_permissions, source: :search
  has_many :sent_search_invitations,
         class_name: "SearchInvitation",
         foreign_key: :invited_by_id,
         dependent: :nullify

  def self.from_google(auth)
    provider = auth&.provider
    uid = auth&.uid
    unless provider == "google_oauth2" && uid.present?
      raise GoogleSignInError, "Could not sign in with Google."
    end

    identity = { provider: provider, uid: uid }
    user = find_by(identity)
    return user if user

    email = auth.info&.email.to_s.strip.downcase
    unless auth.info&.email_verified == true && email.present?
      raise GoogleSignInError, "Google could not verify your email address."
    end

    transaction do
      user = lock.find_by(email: email)

      if user
        if user.provider == provider && user.uid == uid
          user
        elsif user.confirmed? && email.end_with?("@gmail.com") && user.provider.blank? && user.uid.blank?
          user.update!(identity)
          user
        else
          raise GoogleSignInError, "Sign in with your email and password. If needed, confirm your email or reset your password."
        end
      else
        user = new(**identity, email: email, name: auth.info.name, password: Devise.friendly_token.first(20))
        user.skip_confirmation!
        user.save!
        user
      end
    end
  rescue ActiveRecord::RecordNotUnique
    find_by(identity) || raise
  end
end
