# frozen_string_literal: true

RSpec.describe "locales" do
  Dir[Spree::Auth::Engine.root.join("config/locales/*.yml")].each do |file|
    locale = File.basename(file, ".yml")

    it "translates the paranoid password reset notice in #{locale}" do
      expect(
        I18n.exists?("devise.user_passwords.spree_user.send_paranoid_instructions", locale, fallback: false)
      ).to be(true)
    end
  end
end
