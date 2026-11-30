require "rails_helper"

RSpec.describe Property, type: :model do
  let(:user) do
    User.new(
      email: "test@example.com",
      password: "password123"
    )
  end

  let(:search) do
    Search.new(
      name: "Apartment search",
      user: user
    )
  end

  subject(:property) do
    Property.new(
      title: "Apartment in Manchester",
      search: search
    )
  end

  describe "validations" do
    it "is valid with valid attributes" do
      expect(property).to be_valid
    end

    context "when the title is missing" do
      it "is not valid when a title is an empty string" do
        property.title = ""

        expect(property).not_to be_valid
        expect(property.errors.of_kind?(:title, :blank)).to be true
      end

      it "is not valid when a title is nil" do
        property.title = nil

        expect(property).not_to be_valid
        expect(property.errors.of_kind?(:title, :blank)).to be true
      end
    end

    it "is not valid without a search" do
      property.search = nil

      expect(property).not_to be_valid
      expect(property.errors.of_kind?(:search, :blank)).to be true
    end

    describe "council_tax_band" do
      context "when the band is valid" do
        it "accepts band A" do
          property.council_tax_band = "A"

          expect(property).to be_valid
        end

        it "accepts band H" do
          property.council_tax_band = "H"

          expect(property).to be_valid
        end
      end

      context "when the band is blank" do
        it "accepts nil" do
          property.council_tax_band = nil

          expect(property).to be_valid
        end

        it "accepts an empty string" do
          property.council_tax_band = ""

          expect(property).to be_valid
        end
      end

      context "when the band is invalid" do
        it "rejects band I" do
          property.council_tax_band = "I"

          expect(property).not_to be_valid
          expect(property.errors.of_kind?(:council_tax_band, :inclusion)).to be true
        end
      end
    end

    describe "epc_rating" do
      context "when the rating is valid" do
        it "accepts rating A" do
          property.epc_rating = "A"

          expect(property).to be_valid
        end

        it "accepts rating G" do
          property.epc_rating = "G"

          expect(property).to be_valid
        end
      end

      context "when the rating is blank" do
        it "accepts nil" do
          property.epc_rating = nil

          expect(property).to be_valid
        end

        it "accepts an empty string" do
          property.epc_rating = ""

          expect(property).to be_valid
        end
      end

      context "when the rating is invalid" do
        it "rejects rating H" do
          property.epc_rating = "H"

          expect(property).not_to be_valid
          expect(property.errors.of_kind?(:epc_rating, :inclusion)).to be true
        end
      end
    end
  end

  describe "#viewed?" do
    let(:user) do
      User.create!(
        email: "test@example.com",
        password: "password123"
      )
    end

    let(:search) do
      Search.create!(
        name: "Apartment search",
        user: user
      )
    end

    subject(:property) do
      Property.create!(
        title: "Apartment in Manchester",
        search: search
      )
    end

    context "when a 'viewed' event exists" do
      it "returns true" do
        PropertyEvent.create!(
          event_type: "viewed",
          property: property,
          creator: user
        )

        expect(property.viewed?).to be true
      end
    end

    context "when no 'viewed' event exists" do
      it "returns false when no events exist" do
        expect(property.viewed?).to be false
      end

      it "returns false when event_type is not 'viewed'" do
        PropertyEvent.create!(
          event_type: "other",
          property: property,
          creator: user
        )
        expect(property.viewed?).to be false
      end

      it "returns false when only another property has a viewed event" do
        other_property = Property.create!(
          title: "Other property",
          search: search
        )

        PropertyEvent.create!(
          event_type: "viewed",
          property: other_property,
          creator: user
        )

        expect(property.viewed?).to be false
      end
    end
  end

  describe ".by_priority" do
    let(:user) do
      User.create!(
        email: "test@example.com",
        password: "password123"
      )
    end

    let(:search) do
      Search.create!(
        name: "Apartment search",
        user: user
      )
    end

    context "when properties have different statuses" do
      let!(:closed_property) do
        Property.create!(
          title: "Closed apartment",
          search: search,
          open: false,
          personal_priority: 1
        )
      end

      let!(:open_property) do
        Property.create!(
          title: "Open apartment",
          search: search,
          open: true,
          personal_priority: 3
        )
      end

      it "places open properties before closed properties" do
        expect(Property.by_priority.to_a).to eq(
          [ open_property, closed_property ]
        )
      end
    end

    it "sorts properties by personal priority in ascending order" do
      property_3 = Property.create!(
        title: "Property 3",
        search: search,
        open: true,
        personal_priority: 3
      )

      property_1 = Property.create!(
        title: "Property 1",
        search: search,
        open: true,
        personal_priority: 1
      )

      property_2 = Property.create!(
        title: "Property 2",
        search: search,
        open: true,
        personal_priority: 2
      )

      expect(Property.by_priority.to_a).to eq(
        [ property_1, property_2, property_3 ]
      )
    end

    it "places properties without a priority last within the same status" do
      property_without_priority = Property.create!(
        title: "Property A",
        search: search,
        open: true,
        personal_priority: nil
      )

      property_with_priority_2 = Property.create!(
        title: "Property B",
        search: search,
        open: true,
        personal_priority: 2
      )

      property_with_priority_1 = Property.create!(
        title: "Property C",
        search: search,
        open: true,
        personal_priority: 1
      )

      expect(Property.by_priority.to_a).to eq(
        [
          property_with_priority_1,
          property_with_priority_2,
          property_without_priority
        ]
      )
    end
  end

  describe "associations" do
    include ActiveSupport::Testing::TimeHelpers
    let(:user) do
      User.create!(
        email: "test@example.com",
        password: "password123"
      )
    end

    let(:search) do
      Search.create!(
        name: "Apartment search",
        user: user
      )
    end

    subject(:property) do
      Property.create!(
        title: "Property",
        search: search
      )
    end

    describe "property_events" do
      let!(:property_event_1) do
        PropertyEvent.create!(
          event_type: "viewed",
          property: property,
          creator: user
        )
      end

      let!(:property_event_2) do
        PropertyEvent.create!(
          event_type: "other",
          property: property,
          creator: user
        )
      end

      it "destroys associated events when the property is destroyed" do
        expect { property.destroy! }.to change(PropertyEvent, :count).by(-2)
      end
    end

    it "updates the search's updated_at timestamp when the property is updated" do
      property
      before_update_timestamp = search.updated_at
      travel 1.minute do
        property.update!(title: "New Title")
      end

      expect(search.reload.updated_at).to be > before_update_timestamp
    end
  end
end
