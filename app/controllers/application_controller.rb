class ApplicationController < ActionController::Base
  include Pundit::Authorization

  before_action :configure_permitted_parameters, if: :devise_controller?
  before_action :redirect_admin_from_app
  before_action :store_invitation_token

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  protected

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(
      :sign_up,
      keys: [ :name ]
    )

    devise_parameter_sanitizer.permit(
      :account_update,
      keys: [ :name ]
    )
  end

  def after_sign_in_path_for(resource)
    invitation = accept_pending_invitation_for(resource)

    return search_path(invitation.search) if invitation

    resource.admin? ? Avo.configuration.root_path : searches_path
  end

  def after_sign_out_path_for(_resource_or_scope)
    new_user_session_path
  end

  private

  def user_not_authorized
    redirect_to root_path, alert: "You are not authorized to perform this action."
  end

  def redirect_admin_from_app
    return unless user_signed_in?
    return unless current_user.admin?
    return if request.path.start_with?(Avo.configuration.root_path)
    return if devise_controller?

    redirect_to Avo.configuration.root_path
  end

  def store_invitation_token
    return unless params[:invitation_token].present?

    session[:invitation_token] = params[:invitation_token]

    invitation = accept_pending_invitation_for(current_user) if user_signed_in?
    redirect_to search_path(invitation.search) if invitation
  end

  def accept_pending_invitation_for(user)
    token = session[:invitation_token]
    return unless token.present?

    invitation = SearchInvitation.find_by(token: token)
    unless invitation
      session.delete(:invitation_token)
      flash[:alert] = "This invitation is no longer available. Ask the owner to send a new one."
      return
    end

    if invitation.expired?
      session.delete(:invitation_token)
      flash[:alert] = "This invitation has expired. Ask the owner to send a new one."
      return
    end

    if invitation.accepted?
      session.delete(:invitation_token)
      flash[:notice] = "Invitation has already been accepted."
      return
    end

    unless invitation.email.casecmp?(user.email)
      flash[:alert] = "This invitation was sent to #{invitation.email}. Sign in with that email address."
      return
    end

    SearchPermission.find_or_create_by!(
      search: invitation.search,
      user: user
    )

    invitation.update!(accepted_at: Time.current)
    session.delete(:invitation_token)

    invitation
  end
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes
end
