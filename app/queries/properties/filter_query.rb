module Properties
  class FilterQuery
    class InvalidFilter < StandardError
      def initialize(parameter)
        super("Invalid value for the #{parameter.to_s.tr('_', ' ')} filter.")
      end
    end

    def initialize(scope:, params:)
      @scope = scope
      @params = params
    end

    def call
      properties = @scope

      properties = filter_by_status(properties)
      properties = filter_by_price(properties)
      properties = filter_by_created_at(properties)
      properties = filter_by_last_event_at(properties)

      properties
    end

    private

    def filter_by_status(properties)
      return properties if @params[:status].blank?

      case @params[:status]
      when "open"
        properties.where(open: true)
      when "closed"
        properties.where(open: false)
      else
        properties
      end
    end

    def filter_by_price(properties)
      min_price = integer_filter(:min_price)
      max_price = integer_filter(:max_price)

      properties = properties.where("price_per_month >= ?", min_price) unless min_price.nil?
      properties = properties.where("price_per_month <= ?", max_price) unless max_price.nil?

      properties
    end

    def filter_by_created_at(properties)
      created_from = date_filter(:created_from)
      created_to = date_filter(:created_to)

      properties = properties.where("properties.created_at >= ?", created_from.beginning_of_day) unless created_from.nil?
      properties = properties.where("properties.created_at <= ?", created_to.end_of_day) unless created_to.nil?

      properties
    end

    def filter_by_last_event_at(properties)
      event_from = date_filter(:event_from)
      event_to = date_filter(:event_to)
      return properties if event_from.nil? && event_to.nil?

      latest_event_at = PropertyEvent
        .where(PropertyEvent.arel_table[:property_id].eq(Property.arel_table[:id]))
        .order(created_at: :desc, id: :desc)
        .limit(1)
        .select(:created_at)

      properties = properties.where(
        "(#{latest_event_at.to_sql}) >= ?",
        event_from.beginning_of_day
      ) unless event_from.nil?

      properties = properties.where(
        "(#{latest_event_at.to_sql}) <= ?",
        event_to.end_of_day
      ) unless event_to.nil?

      properties
    end

    def integer_filter(parameter)
      value = @params[parameter]
      return if value.nil? || value == ""

      Integer(value.to_s, 10)
    rescue ArgumentError
      raise InvalidFilter, parameter
    end

    def date_filter(parameter)
      value = @params[parameter]
      return if value.nil? || value == ""

      Date.iso8601(value.to_s)
    rescue Date::Error
      raise InvalidFilter, parameter
    end
  end
end
