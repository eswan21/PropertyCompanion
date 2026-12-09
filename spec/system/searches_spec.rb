require "rails_helper"

RSpec.describe "Search management", type: :system do
  let(:user) { create(:user, :confirmed) }

  before do
    sign_in user
  end

  it "allows a user to create a new search" do
    visit searches_path

    modal = find(
      '[data-controller="modal"][data-modal-ready="true"]',
      text: "New Search"
    )

    within(modal) do
      click_button "New Search"

      expect(page).to have_css(
        '[data-modal-target="window"]',
        visible: true
      )

      within('[data-modal-target="window"]') do
        fill_in "Search Name", with: "London apartment search"

        expect(page).to have_field(
          "Search Name",
          with: "London apartment search"
        )

        click_button "Create Search"
      end
    end

    expect(page).to have_content("London apartment search")

    expect(user.searches.find_by(name: "London apartment search"))
      .to be_present
  end
end
