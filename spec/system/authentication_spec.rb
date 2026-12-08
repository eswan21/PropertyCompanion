require "rails_helper"

RSpec.describe "Authentication", type: :system do
  let(:user) do
    create(:user, :confirmed, password: "password123")
  end

  before do
    driven_by(:selenium_chrome_headless)
  end

  it "allows a user to sign in with valid credentials" do
    visit new_user_session_path

    fill_in "Email", with: user.email
    fill_in "Password", with: "password123"

    click_button "Sign In"

    expect(page).to have_current_path(searches_path)
  end
end
