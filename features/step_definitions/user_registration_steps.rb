Given('I am not a signed-in user') do
  # Tests begin with no authenticated user session.
end

Given('I am on the registration page') do
  visit new_user_registration_path
end

When('I fill in {string} with {string}') do |string, string2|
  fill_in string, with: string2
end

When('I press {string}') do |string|
  if [ 'Sign up with Google', 'Sign up with GitHub' ].include?(string)
    @oauth_button = string
  else
    click_button string
  end
end

Then("I should be on the application's homepage") do
  expect(page).to have_current_path(root_path)
end

Then('I should see the message {string}') do |string|
  expect(page).to have_content(string)
end

Given('an account with the email {string} already exists') do |string|
  @user = User.create!(email: string, password: "password123")
end

Then('I should see the error message {string}') do |string|
  expect(page).to have_content(string)
end


When('I successfully authenticate and authorize access with Google') do
  @original_user_count = User.count
  OmniAuth.config.test_mode = true

  OmniAuth.config.mock_auth[:google_oauth2] =
    OmniAuth::AuthHash.new(
      provider: 'google_oauth2',
      uid: 'google-test',
      info: {
        email: 'e.lopez@nyu.edu',
        unverified_email: 'e.lopez@nyu.edu',
        email_verified: true,
        name: 'student_test'
      }
    )

  click_button @oauth_button
end


Then('a new account should be created') do
  expect(User.count).to eq(@original_user_count + 1)
  expect(User.exists?(email: 'e.lopez@nyu.edu')).to be true
end

When('I cancel authorization with GitHub') do
  OmniAuth.config.test_mode = true
  OmniAuth.config.mock_auth[:github] = :access_denied
  click_button @oauth_button
end

Then('I should be redirected back to the registration page') do
  expect(page).to have_current_path(new_user_registration_path)
end

Given('an account linked to GitHub already exists') do
  @existing_user = User.create!(email: 'student@nyu.edu', password: 'password123',
    provider: 'github', uid: 'github-test')
  @original_user_count = User.count
end

When('I successfully authenticate with the linked GitHub account') do
  OmniAuth.config.test_mode = true

  OmniAuth.config.mock_auth[:github] = OmniAuth::AuthHash.new(provider: 'github',
    uid: 'github-test', info: { email: 'student@nyu.edu', name: 'github test student' })
  click_button @oauth_button
end

Then('I should be signed into my existing account') do
  expect(page).to have_current_path(root_path)

  authenticated_user = page.driver.request.env['warden'].user(:user)

  expect(authenticated_user).to eq(@existing_user)
end

Then('a duplicate account should not be created') do
  expect(User.count).to eq(@original_user_count)
end

Then('I should not see any validation errors') do
  expect(page).not_to have_content("can't be blank")
  expect(page).not_to have_content("is too short")
end

When('I leave {string} blank') do |string|
  fill_in string, with: ''
end

Then('I should see an error message indicating that the password is too short') do
  expect(page).to have_content("Password is too short.")
end

Then('the {string} field should still contain {string}') do |string, string2|
  expect(page).to have_field(string, with: string2)
end

When('the OAuth authentication response identifies a different provider') do
    @original_user_count = User.count

    OmniAuth.config.test_mode = true

    OmniAuth.config.mock_auth[:google_oauth2] =
        OmniAuth::AuthHash.new(
            provider: 'github',
            uid: 'mismatched-provider-test',
            info: {
                email: 'mismatched.student@nyu.edu',
                name: 'Test Student'
            }
        )

    click_button @oauth_button
end

Then('no new user account should be created') do
    expect(User.count).to eq(@original_user_count)
end

Then('I should remain unauthenticated') do
    authenticated_user = page.driver.request.env['warden'].user(:user)

    expect(authenticated_user).to be_nil
end

When('the {word} authentication response contains an unverified email address') do |provider|
    @original_user_count = User.count
    OmniAuth.config.test_mode = true

    email = 'unverified.student@nyu.edu'

    case provider
    when 'Google'
        OmniAuth.config.mock_auth[:google_oauth2] =
            OmniAuth::AuthHash.new(
                provider: 'google_oauth2',
                uid: 'unverified-google-test',
                info: {
                    email: email,
                    unverified_email: email,
                    email_verified: false,
                    name: 'Test Student'
                }
            )
    when 'GitHub'
        OmniAuth.config.mock_auth[:github] =
            OmniAuth::AuthHash.new(
                provider: 'github',
                uid: 'unverified-github-test',
                info: {
                    email: email,
                    name: 'Test Student'
                },
                extra: {
                    all_emails: [
                        {
                            email: email,
                            primary: true,
                            verified: false
                        }
                    ]
                }
            )
    else
        raise ArgumentError, "Unsupported OAuth provider"
    end
    click_button @oauth_button
end
