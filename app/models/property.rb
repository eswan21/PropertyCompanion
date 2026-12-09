require "uri"

class Property < ApplicationRecord
  belongs_to :search, touch: true
  has_many :property_events, dependent: :destroy

  def viewed?
    property_events.exists?(event_type: "viewed")
  end

  validates :title, presence: true
  validate :listing_url_must_be_http, if: :will_save_change_to_url?

  validates :council_tax_band,
            inclusion: {
              in: %w[A B C D E F G H]
            },
            allow_blank: true

  validates :epc_rating,
            inclusion: {
              in: %w[A B C D E F G]
            },
            allow_blank: true

  scope :by_priority, -> {
    order(open: :desc)
      .order(Arel.sql("personal_priority ASC NULLS LAST"))
  }

  def safe_listing_url?
    uri = URI.parse(url.to_s)
    uri.is_a?(URI::HTTP) && uri.host.present?
  rescue URI::InvalidURIError
    false
  end

  private

  def listing_url_must_be_http
    return if url.blank? || safe_listing_url?

    errors.add(:url, "must be an absolute HTTP or HTTPS URL")
  end
end
