class PropertyEvent < ApplicationRecord
  EVENT_TYPES = %w[
    viewed
    other
    close
    reopen
  ].freeze
  PHOTO_CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_PHOTO_SIZE = 10.megabytes

  belongs_to :property, touch: true
  belongs_to :creator, class_name: "User", foreign_key: :created_by_id

  has_many_attached :photos

  validates :event_type, presence: true, inclusion: { in: EVENT_TYPES }
  validate :photos_must_be_supported_images

  private

  def photos_must_be_supported_images
    photos.blobs.each do |blob|
      errors.add(:photos, "must be JPEG, PNG, or WebP images") unless
        PHOTO_CONTENT_TYPES.include?(blob.content_type)

      errors.add(:photos, "must be 10 MiB or smaller") if blob.byte_size > MAX_PHOTO_SIZE
    end
  end
end
