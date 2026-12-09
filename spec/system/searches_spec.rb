require "rails_helper"

RSpec.describe "Search management", type: :system do
  let(:user) { create(:user, :confirmed) }

  before do
    sign_in user
  end

  it "allows a user to create a new search" do
    visit searches_path

    click_button "New Search"

    expect(page).to have_content("Create New Search")

    fill_in "Search Name", with: "London apartment search"

    click_button "Create Search"

    expect(page).to have_content("London apartment search")

    expect(user.searches.find_by(name: "London apartment search"))
      .to be_present
  end
end
