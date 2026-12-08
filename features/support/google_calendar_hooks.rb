require "rspec/mocks"
require "net/http"
require "json"
require "uri"
require "google/apis/calendar_v3"
require "googleauth"

World(RSpec::Mocks::ExampleMethods)

Around("@google_calendar_sync") do |scenario, block|
  RSpec::Mocks.with_temporary_scope do
    @fake_google_calendar = FakeGoogleCalendarClient.new
    allow(Google::Apis::CalendarV3::CalendarService).to receive(:new).and_return(@fake_google_calendar)

    allow(Net::HTTP).to receive(:post_form).with(URI("https://oauth2.googleapis.com/token"), anything)
      .and_return(instance_double(Net::HTTPOK, code: "200",
        body: { access_token: "fake_access_token", refresh_token: "fake_refresh_token", expires_in: 3600, scope:
            "#{GoogleCalendarOauthService::CALENDAR_SCOPE} openid https://www.googleapis.com/auth/userinfo.email" }.to_json))

    allow(Net::HTTP).to receive(:get_response).with(URI("https://openidconnect.googleapis.com/v1/userinfo"), anything)
      .and_return(instance_double(Net::HTTPOK, code: "200",
          body: { email: "student@gmail.com", email_verified: true }.to_json))

    follow_redirects = page.driver.options[:follow_redirects]

    begin
      block.call
    ensure
      page.driver.options[:follow_redirects] = follow_redirects
    end
  end
end
