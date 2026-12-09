require "rails_helper"

RSpec.describe "Property management", type: :system do
  include Warden::Test::Helpers

  let(:user) { create(:user, :confirmed) }
  let(:search) { create(:search, user: user) }

  before do
    driven_by(:selenium_chrome_headless)
    login_as(user, scope: :user)
  end

  after do
    Warden.test_reset!
  end

  it "allows a user to add a property to a search" do
    visit search_path(search)

    modal = find(
      '#search-actions [data-controller="modal"][data-modal-ready="true"]',
      text: "Add Property"
    )

    within(modal) do
      click_button "Add Property"

      expect(page).to have_css('[data-modal-target="window"]', visible: true)

      within('[data-modal-target="window"]') do
        fill_in "property_title", with: "Manchester city apartment"
        fill_in "Price / Month (£)", with: 1200
        fill_in "Location / Area", with: "Manchester City Centre"
        select "B", from: "Council Tax Band"

        save_button = find_button("Save Property")
        save_button.scroll_to(:center)
        save_button.click
      end
    end

    expect(page).to have_content("Manchester city apartment")

    property = search.properties.find_by(
      title: "Manchester city apartment"
    )

    expect(property).to be_present

    expect(property).to have_attributes(
      price_per_month: 1200,
      location: "Manchester City Centre",
      council_tax_band: "B"
    )
  end
end
