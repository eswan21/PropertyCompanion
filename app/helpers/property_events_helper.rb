module PropertyEventsHelper
  def property_event_photo_path(event, photo)
    property = event.property
    search_property_property_event_photo_path(property.search_id, property.id, event.id, photo.id)
  end
end
