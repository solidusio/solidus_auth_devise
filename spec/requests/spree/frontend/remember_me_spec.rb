# frozen_string_literal: true

RSpec.describe "Remember me", type: :request do
  let!(:store) { create(:store) }
  let(:user) { create(:user, email: "victim@example.com", password: "secret", password_confirmation: "secret") }

  def sign_in_with_remember_me(session, password:)
    session.post "/login", params: {spree_user: {email: user.email, password: password, remember_me: "1"}}
    session.response.cookies.fetch("remember_spree_user_token")
  end

  def visit_account_with_only(remember_cookie)
    attacker = open_session
    attacker.cookies["remember_spree_user_token"] = remember_cookie
    attacker.get "/account"
    attacker.response
  end

  def expect_login_redirect(response)
    expect(response).to have_http_status(:found)
    expect(response.location).to end_with("/login")
  end

  it "stops honouring remember cookies after the password is reset" do
    remember_cookie = sign_in_with_remember_me(open_session, password: "secret")

    expect(visit_account_with_only(remember_cookie)).to have_http_status(:ok)

    reset_token = user.send_reset_password_instructions
    victim = open_session
    victim.put "/password/change", params: {
      spree_user: {reset_password_token: reset_token, password: "new-secret", password_confirmation: "new-secret"}
    }
    expect(victim.response).to have_http_status(:found)
    expect(user.reload.valid_password?("new-secret")).to be true

    expect_login_redirect(visit_account_with_only(remember_cookie))
  end

  it "stops honouring remember cookies after the password is changed from the account page" do
    victim = open_session
    remember_cookie = sign_in_with_remember_me(victim, password: "secret")

    expect(visit_account_with_only(remember_cookie)).to have_http_status(:ok)

    victim.put "/account", params: {user: {password: "new-secret", password_confirmation: "new-secret"}}
    expect(user.reload.valid_password?("new-secret")).to be true

    expect_login_redirect(visit_account_with_only(remember_cookie))
  end

  it "still remembers a user who signs in again after resetting the password" do
    user.reset_password("new-secret", "new-secret")

    remember_cookie = sign_in_with_remember_me(open_session, password: "new-secret")

    expect(visit_account_with_only(remember_cookie)).to have_http_status(:ok)
  end
end
