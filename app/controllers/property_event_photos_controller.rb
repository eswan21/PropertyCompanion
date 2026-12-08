class PropertyEventPhotosController < ApplicationController
  include ActiveStorage::Streaming

  before_action :authenticate_user!

  def show
    search = policy_scope(Search).find(params[:search_id])
    property = search.properties.find(params[:property_id])
    authorize property, :show?

    event = property.property_events.find(params[:property_event_id])
    photo = event.photos.attachments.find(params[:id])

    no_store
    send_blob_stream photo.blob
  end
end
